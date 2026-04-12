import { onDocumentCreated } from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";
import { sendFCM } from "../utils/fcm";
import {
  performSequentialAdvance,
  notifyNextOrFail,
} from "../utils/sequentialAdvancer";

// ─── Types ────────────────────────────────────────────────────────────────────

type ResponseType = "ACCEPTED" | "DECLINED";

interface SOSResponseDoc {
  sosId: string;
  userId: string;
  response: ResponseType;
}

/**
 * Trigger: fires when a new document is created at sos_responses/{responseId}.
 *
 * The client writes here when a candidate taps ACCEPT or DECLINE.
 *
 * ── ACCEPTED ─────────────────────────────────────────────────────────────────
 *   Atomic Firestore transaction:
 *     • Guard: SOS must be SEARCHING
 *     • Guard: notification for this user must be NOTIFIED (prevents double-accept)
 *     • Update notification → ACCEPTED
 *     • Update sos_requests → status=ACTIVE, primaryHelperId, acceptedAt
 *     • Create sos_groups   → members=[sender,helper], chatEnabled, expiresAt=6h
 *     • Update users/sender → activeSOSId=sosId
 *     • Update users/helper → activeSOS=true, isAvailable=false
 *   Post-transaction FCM:
 *     • Sender → SOS_ACCEPTED  (with deeplink to group screen)
 *     • Helper → SOS_GROUP_CREATED (with deeplink to chat screen)
 *
 * ── DECLINED ─────────────────────────────────────────────────────────────────
 *   Delegates to performSequentialAdvance (in sequentialAdvancer.ts):
 *     • Same guards (SEARCHING + NOTIFIED + stale-guard on currentIndex)
 *     • Marks notification → DECLINED
 *     • Advances currentIndex (or marks FAILED if queue exhausted)
 *   Post-advance:
 *     • notifyNextOrFail → send FCM to next candidate OR SOS_EXPIRED to sender
 *
 * ── Race-condition safety ─────────────────────────────────────────────────────
 *   • Two concurrent ACCEPT calls: transaction's NOTIFIED guard ensures only
 *     one succeeds; the second sees status=ACTIVE and exits.
 *   • DECLINE + Cloud Task timeout firing simultaneously: currentIndex stale-
 *     guard in performSequentialAdvance ensures only one advances the pointer.
 *   • Late response after ACTIVE/FAILED: SEARCHING guard exits silently.
 */
export const onSOSResponse = onDocumentCreated(
  "sos_responses/{responseId}",
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;

    const { sosId, userId, response } = snapshot.data() as SOSResponseDoc;

    logger.info(
      `[onSOSResponse] response=${response} userId=${userId} sosId=${sosId}`
    );

    if (response === "ACCEPTED") {
      await handleAccept(sosId, userId);
    } else if (response === "DECLINED") {
      await handleDecline(sosId, userId);
    } else {
      logger.warn(`[onSOSResponse] Unknown response type: "${response}". Ignoring.`);
    }
  }
);

// ─── ACCEPT ───────────────────────────────────────────────────────────────────

async function handleAccept(sosId: string, userId: string): Promise<void> {
  const db       = admin.firestore();
  const sosRef   = db.collection("sos_requests").doc(sosId);
  const notifRef = sosRef.collection("notifications").doc(userId);

  let txSucceeded = false;
  let capturedSosData: admin.firestore.DocumentData | null = null;

  try {
    await db.runTransaction(async (tx) => {
      const [sosDoc, notifDoc] = await Promise.all([
        tx.get(sosRef),
        tx.get(notifRef),
      ]);

      // ── Guard: SOS must exist ─────────────────────────────────────────────
      if (!sosDoc.exists) {
        logger.warn(`[onSOSResponse] SOS ${sosId} not found. Ignoring ACCEPT.`);
        return;
      }

      const sosData = sosDoc.data()!;

      // ── Guard: must still be searching ───────────────────────────────────
      if (sosData.status !== "SEARCHING") {
        logger.info(
          `[onSOSResponse] SOS ${sosId} is "${sosData.status}". ` +
          `Ignoring late ACCEPT from ${userId}.`
        );
        return;
      }

      // ── Guard: prevent double-accept ─────────────────────────────────────
      const notifData = notifDoc.data();
      if (!notifDoc.exists || notifData?.status !== "NOTIFIED") {
        logger.warn(
          `[onSOSResponse] Notification for ${userId} is ` +
          `"${notifData?.status ?? "missing"}". Duplicate or stale ACCEPT — ignoring.`
        );
        return;
      }

      // ── Determine group details ───────────────────────────────────────────
      const groupId   = `group_${sosId}`;
      const groupRef  = db.collection("sos_groups").doc(groupId);
      const expiresAt = new Date(Date.now() + 6 * 60 * 60 * 1000); // 6 hours

      // ── All writes (Firestore transaction rule: reads before writes) ──────
      tx.update(notifRef, {
        status:      "ACCEPTED",
        respondedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      tx.update(sosRef, {
        status:          "ACTIVE",
        primaryHelperId: userId,
        acceptedAt:      admin.firestore.FieldValue.serverTimestamp(),
      });

      // Matches sos_firestore_schema.md: senderId, helperId, members, lockedAt
      tx.set(groupRef, {
        sosId,
        senderId:    sosData.senderId,
        helperId:    userId,
        members:     [sosData.senderId, userId],
        chatEnabled: true,
        lockedAt:    null,
        createdAt:   admin.firestore.FieldValue.serverTimestamp(),
        expiresAt:   admin.firestore.Timestamp.fromDate(expiresAt),
      });

      // Idempotent — onSOSCreated already sets this, but re-confirm here
      tx.update(db.collection("users").doc(sosData.senderId as string), {
        activeSOSId: sosId,
      });

      tx.update(db.collection("users").doc(userId), {
        activeSOS:   true,
        isAvailable: false,
      });

      capturedSosData = sosData;
      txSucceeded     = true;

      logger.info(
        `[onSOSResponse] ✅ ACCEPT committed — helper=${userId} group=${groupId}`
      );
    });

  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : String(err);
    logger.error(
      `[onSOSResponse] ❌ ACCEPT transaction failed for sosId=${sosId}: ${msg}`,
      err
    );
    return;
  }

  if (!txSucceeded || !capturedSosData) return;

  const sosData = capturedSosData as admin.firestore.DocumentData;
  const groupId = `group_${sosId}`;

  // Post-transaction FCM (outside transaction — non-atomic but non-critical)
  await Promise.all([
    sendFCM(sosData.senderId as string, {
      type:     "SOS_ACCEPTED",
      sosId,
      helperId: userId,
      deeplink: `app://sos/group?sosId=${sosId}`,
    }),
    sendFCM(userId, {
      type:     "SOS_GROUP_CREATED",
      groupId,
      sosId,
      deeplink: `app://group/chat?groupId=${groupId}`,
    }),
  ]);

  logger.info(
    `[onSOSResponse] ✅ FCM sent to sender and helper for sosId=${sosId}`
  );
}

// ─── DECLINE ──────────────────────────────────────────────────────────────────

async function handleDecline(sosId: string, userId: string): Promise<void> {
  const db     = admin.firestore();
  const sosRef = db.collection("sos_requests").doc(sosId);

  // Read the current queue index so we can pass expectedIndex to the
  // advance function. The SEARCHING guard + stale-guard inside
  // performSequentialAdvance handle any TOCTOU races.
  const sosDoc = await sosRef.get();
  if (!sosDoc.exists) {
    logger.warn(`[onSOSResponse] SOS ${sosId} not found. Ignoring DECLINE.`);
    return;
  }

  const sosData = sosDoc.data()!;

  if (sosData.status !== "SEARCHING") {
    logger.info(
      `[onSOSResponse] SOS ${sosId} is "${sosData.status}". ` +
      `Ignoring DECLINE from ${userId}.`
    );
    return;
  }

  const currentIndex = (sosData.currentIndex as number) ?? 0;

  logger.info(
    `[onSOSResponse] DECLINED — userId=${userId} at index=${currentIndex} for sosId=${sosId}`
  );

  // performSequentialAdvance handles:
  //   • NOTIFIED guard (if user wasn't the active candidate → no-op)
  //   • stale-guard   (if Cloud Task already advanced → no-op)
  //   • marks notification DECLINED
  //   • advances currentIndex (or sets FAILED)
  const result = await performSequentialAdvance(
    sosId,
    userId,
    "DECLINED",
    currentIndex
  );

  // Notify next candidate (or inform sender the SOS failed)
  await notifyNextOrFail(sosId, result);
}
