import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";
import { getFunctions } from "firebase-admin/functions";
import { sendSOSNotification } from "./notification";
import { sendFCM } from "./fcm";
import { NOTIFICATION_TIMEOUT_SECONDS } from "./queue";

// ─── Types ────────────────────────────────────────────────────────────────────

export interface AdvanceResult {
  /** true if the transaction succeeded (guards all passed). */
  succeeded: boolean;
  /** true if the queue was exhausted → SOS status = FAILED. */
  failed: boolean;
  /** The next user to notify, or null when failed. */
  nextUserId: string | null;
  /** The index in candidateQueue that nextUserId occupies. */
  nextIndex: number;
  senderId: string;
  lat: number;
  lng: number;
}

// ─── enqueueUserTimeout ───────────────────────────────────────────────────────

/**
 * Schedules a Cloud Task that fires after NOTIFICATION_TIMEOUT_SECONDS (60 s).
 *
 * If the user has not responded by then, `advanceToNext` will mark their
 * notification as TIMEOUT and move to the next candidate.
 *
 * Non-fatal: if the enqueue fails, `checkSOSExpiry` will clean up after 30 min.
 *
 * @param sosId         The SOS request ID
 * @param userId        The user who was just notified
 * @param expectedIndex The currentIndex value when this notification was sent.
 *                      Acts as an optimistic lock inside advanceToNext.
 */
export async function enqueueUserTimeout(
  sosId: string,
  userId: string,
  expectedIndex: number
): Promise<void> {
  try {
    const projectId = process.env.GCLOUD_PROJECT ?? "";
    const region    = "asia-south1";

    const queue = getFunctions().taskQueue(
      `projects/${projectId}/locations/${region}/functions/advanceToNext`
    );

    await queue.enqueue(
      { sosId, userId, expectedIndex },
      { scheduleDelaySeconds: NOTIFICATION_TIMEOUT_SECONDS }
    );

    logger.info(
      `[sequentialAdvancer] ⏱️  Timeout enqueued: userId=${userId} ` +
      `index=${expectedIndex} delay=${NOTIFICATION_TIMEOUT_SECONDS}s`
    );
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : String(err);
    logger.error(
      `[sequentialAdvancer] ⚠️  Failed to enqueue timeout for sosId=${sosId}: ${msg}`
    );
  }
}

// ─── performSequentialAdvance ─────────────────────────────────────────────────

/**
 * The core of the sequential matching engine.
 *
 * Atomically (inside a Firestore transaction):
 *   1. Guards — exits silently if any guard fails:
 *      • SOS must exist
 *      • status must be "SEARCHING"
 *      • currentIndex must equal expectedIndex  (stale-guard)
 *      • notification for respondingUserId must be "NOTIFIED" (prevents double-fire)
 *   2. Marks notification → terminalStatus ("DECLINED" or "TIMEOUT")
 *   3a. nextIndex < queue.length → updates currentIndex = nextIndex
 *   3b. nextIndex ≥ queue.length → updates status = "FAILED"
 *
 * Post-transaction (side-effects — NOT inside transaction):
 *   • FAILED  → sendFCM(sender, SOS_EXPIRED)         [called by the caller]
 *   • Success → sendSOSNotification + enqueueUserTimeout [called by the caller]
 *
 * Used by:
 *   - advanceToNext Cloud Task  (terminalStatus = "TIMEOUT")
 *   - onSOSResponse DECLINE     (terminalStatus = "DECLINED")
 *
 * @param sosId             SOS request document ID
 * @param respondingUserId  The user whose notification is being finalised
 * @param terminalStatus    How to mark their notification
 * @param expectedIndex     The candidateQueue index we expect to be current
 */
export async function performSequentialAdvance(
  sosId: string,
  respondingUserId: string,
  terminalStatus: "DECLINED" | "TIMEOUT",
  expectedIndex: number
): Promise<AdvanceResult> {
  const db = admin.firestore();
  const sosRef   = db.collection("sos_requests").doc(sosId);
  const notifRef = sosRef.collection("notifications").doc(respondingUserId);

  let succeeded  = false;
  let failed     = false;
  let nextUserId: string | null = null;
  let nextIndex  = 0;
  let senderId   = "";
  let lat        = 0;
  let lng        = 0;

  try {
    await db.runTransaction(async (tx) => {
      // All reads before any writes (Firestore transaction requirement)
      const [sosDoc, notifDoc] = await Promise.all([
        tx.get(sosRef),
        tx.get(notifRef),
      ]);

      // ── Guard: SOS must exist ───────────────────────────────────────────
      if (!sosDoc.exists) {
        logger.warn(`[sequentialAdvancer] SOS ${sosId} not found. Ignoring.`);
        return;
      }

      const sosData = sosDoc.data()!;

      // ── Guard: SOS must still be searching ─────────────────────────────
      if (sosData.status !== "SEARCHING") {
        logger.info(
          `[sequentialAdvancer] SOS ${sosId} is "${sosData.status}". Ignoring.`
        );
        return;
      }

      // ── Guard: stale task or double-fire protection ─────────────────────
      // If another response/task already advanced currentIndex, this is a no-op.
      if ((sosData.currentIndex as number) !== expectedIndex) {
        logger.info(
          `[sequentialAdvancer] Stale: currentIndex=${sosData.currentIndex}, ` +
          `expected=${expectedIndex}. Ignoring.`
        );
        return;
      }

      // ── Guard: notification must still be NOTIFIED ──────────────────────
      // If the user already responded (ACCEPTED/DECLINED by the time a TIMEOUT
      // fires), we don't overwrite their explicit response.
      const notifData = notifDoc.data();
      if (!notifDoc.exists || notifData?.status !== "NOTIFIED") {
        logger.warn(
          `[sequentialAdvancer] Notification for ${respondingUserId} is ` +
          `"${notifData?.status ?? "missing"}". Ignoring.`
        );
        return;
      }

      // ── Mark notification terminal ──────────────────────────────────────
      tx.update(notifRef, {
        status: terminalStatus,
        respondedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      // ── Advance queue index ─────────────────────────────────────────────
      const queue = (sosData.candidateQueue as string[]) ?? [];
      nextIndex  = expectedIndex + 1;
      senderId   = sosData.senderId as string;
      lat        = (sosData.lat  ?? sosData.latitude)  as number;
      lng        = (sosData.lng  ?? sosData.longitude) as number;

      if (nextIndex >= queue.length) {
        // ── Queue exhausted → FAILED ──────────────────────────────────────
        tx.update(sosRef, {
          status:     "FAILED",
          resolvedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        failed = true;
        logger.warn(
          `[sequentialAdvancer] SOS ${sosId}: all ${queue.length} candidates ` +
          `exhausted at index ${nextIndex}. Marking FAILED.`
        );
      } else {
        // ── Advance to next candidate ─────────────────────────────────────
        nextUserId = queue[nextIndex];
        tx.update(sosRef, { currentIndex: nextIndex });
        logger.info(
          `[sequentialAdvancer] SOS ${sosId}: ` +
          `${terminalStatus} → advancing ${expectedIndex} → ${nextIndex} ` +
          `(next: ${nextUserId})`
        );
      }

      succeeded = true;
    });
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : String(err);
    logger.error(
      `[sequentialAdvancer] ❌ Transaction failed for sosId=${sosId}: ${msg}`,
      err
    );
  }

  return { succeeded, failed, nextUserId, nextIndex, senderId, lat, lng };
}

// ─── notifyNextOrFail ─────────────────────────────────────────────────────────

/**
 * Convenience wrapper called after a successful `performSequentialAdvance`.
 *
 * • If the queue was exhausted → sends SOS_EXPIRED FCM to sender.
 * • Otherwise           → sends SOS notification to nextUserId + enqueues timeout.
 */
export async function notifyNextOrFail(
  sosId: string,
  result: AdvanceResult
): Promise<void> {
  if (!result.succeeded) return;

  if (result.failed) {
    await sendFCM(result.senderId, {
      type:     "SOS_EXPIRED",
      sosId,
      message:  "No helpers were found nearby. Please call emergency services.",
      deeplink: "app://sos/history",
    });
    return;
  }

  if (result.nextUserId) {
    await sendSOSNotification(
      sosId,
      result.nextUserId,
      result.senderId,
      result.lat,
      result.lng,
      result.nextIndex
    );
    await enqueueUserTimeout(sosId, result.nextUserId, result.nextIndex);
  }
}
