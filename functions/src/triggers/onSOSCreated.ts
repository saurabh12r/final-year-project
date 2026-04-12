import { onDocumentCreated } from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";
import { MAX_CANDIDATES, SEARCH_RADIUS_KM } from "../utils/queue";
import { getDistance } from "../utils/distance";
import { sendSOSNotification } from "../utils/notification";
import { enqueueUserTimeout } from "../utils/sequentialAdvancer";

// ─── Types ────────────────────────────────────────────────────────────────────

interface UserCandidate {
  userId: string;
  distanceKm: number;
}

// ─── Helper: scan users collection and rank by distance ──────────────────────

/**
 * Reads every document in `users`, filters to valid helpers, and returns
 * the nearest `limit` user IDs sorted by Haversine distance.
 *
 * Filter criteria:
 *   ✅ isAvailable  == true
 *   ✅ activeSOSId  == null   (not already in an active SOS)
 *   ✅ userId       != senderId
 *   ✅ location.lat & location.lng exist (numbers)
 *   ✅ fcmToken exists (can receive push notifications)
 *   ✅ within SEARCH_RADIUS_KM (50 km)
 *
 * Location is read exclusively from:
 *   users/{userId}.location.lat
 *   users/{userId}.location.lng
 */
async function findNearbyHelpers(
  sosLat: number,
  sosLng: number,
  senderId: string,
  limit: number
): Promise<string[]> {
  const db = admin.firestore();

  logger.info(
    `[onSOSCreated] Scanning users collection for helpers near (${sosLat}, ${sosLng})`
  );

  const usersSnap = await db.collection("users").get();
  logger.info(`[onSOSCreated] Total users in collection: ${usersSnap.size}`);

  const candidates: UserCandidate[] = [];

  for (const doc of usersSnap.docs) {
    const userId = doc.id;
    const user   = doc.data();

    if (userId === senderId)      continue;
    if (user.isAvailable !== true) continue;
    if (user.activeSOSId != null)  continue;

    if (
      !user.fcmToken ||
      typeof user.fcmToken !== "string" ||
      user.fcmToken.trim() === ""
    ) continue;

    const loc    = user.location as { lat?: unknown; lng?: unknown } | undefined;
    const userLat = loc?.lat;
    const userLng = loc?.lng;

    if (
      typeof userLat !== "number" ||
      typeof userLng !== "number" ||
      isNaN(userLat) ||
      isNaN(userLng)
    ) continue;

    const distanceKm = getDistance(
      { latitude: sosLat,  longitude: sosLng  },
      { latitude: userLat, longitude: userLng }
    );

    if (distanceKm > SEARCH_RADIUS_KM) continue;

    candidates.push({ userId, distanceKm });
    logger.info(`[onSOSCreated] ✅ Candidate ${userId} at ${distanceKm.toFixed(2)} km`);
  }

  candidates.sort((a, b) => a.distanceKm - b.distanceKm);
  const result = candidates.slice(0, limit).map((c) => c.userId);

  logger.info(
    `[onSOSCreated] ${candidates.length} valid candidate(s) found, ` +
    `returning top ${result.length}: [${result.join(", ")}]`
  );

  return result;
}

// ─── Trigger ──────────────────────────────────────────────────────────────────

/**
 * Trigger: fires when a new document is created at sos_requests/{sosId}.
 *
 * Responsibilities:
 *  1. Read senderId and SOS location (lat, lng).
 *  2. Scan users → filter → sort by distance → top MAX_CANDIDATES (10).
 *  3. Persist candidateQueue and sequential-matching fields in the SOS doc.
 *  4. Set status = "SEARCHING" (or "FAILED" if no candidates found).
 *  5. Send FCM to candidateQueue[0] ONLY — NOT all 10 at once.
 *  6. Enqueue a 60-second Cloud Task (advanceToNext) for user[0].
 *  7. Set users/{senderId}.activeSOSId = sosId.
 *
 * ── Sequential flow ───────────────────────────────────────────────────────────
 *   User[0] notified → 60 s
 *     ACCEPT  → stop   (onSOSResponse handles)
 *     DECLINE → advance (onSOSResponse → advanceToNextUser)
 *     TIMEOUT → advance (advanceToNext Cloud Task)
 *   Repeat until accepted or all 10 exhausted.
 *
 * ── Firestore writes ──────────────────────────────────────────────────────────
 *   sos_requests/{sosId}:
 *     status          : "SEARCHING" | "FAILED"
 *     candidateQueue  : string[]   ← up to 10 user IDs, nearest-first
 *     currentIndex    : 0          ← pointer into candidateQueue
 *     primaryHelperId : null
 *     resolvedAt      : null
 *     acceptedAt      : null
 *
 *   sos_requests/{sosId}/notifications/{userId}:
 *     status     : "NOTIFIED"
 *     notifiedAt : serverTimestamp
 *     queueIndex : 0
 *
 *   users/{senderId}:
 *     activeSOSId : sosId
 */
export const onSOSCreated = onDocumentCreated(
  "sos_requests/{sosId}",
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) {
      logger.error("[onSOSCreated] No snapshot data in event.");
      return;
    }

    const sosId   = event.params.sosId;
    const sosData = snapshot.data();
    const senderId: string = sosData.senderId;

    const lat: number = sosData.lat ?? sosData.latitude;
    const lng: number = sosData.lng ?? sosData.longitude;

    logger.info(`[onSOSCreated] ✅ Triggered sosId=${sosId}`, { senderId, lat, lng });

    if (lat == null || lng == null || isNaN(lat) || isNaN(lng)) {
      logger.error(
        `[onSOSCreated] ❌ Invalid SOS location for sosId=${sosId}. Aborting.`
      );
      return;
    }

    const db     = admin.firestore();
    const sosRef = db.collection("sos_requests").doc(sosId);

    try {
      // ── Step 1: Find nearby helpers ──────────────────────────────────────
      const candidateQueue = await findNearbyHelpers(lat, lng, senderId, MAX_CANDIDATES);

      logger.info(
        `[onSOSCreated] candidateQueue (${candidateQueue.length}): ` +
        `[${candidateQueue.join(", ")}]`
      );

      // ── Step 2: No helpers found → mark FAILED immediately ───────────────
      if (candidateQueue.length === 0) {
        await sosRef.update({
          status:          "FAILED",
          candidateQueue:  [],
          currentIndex:    0,
          primaryHelperId: null,
          resolvedAt:      admin.firestore.FieldValue.serverTimestamp(),
          acceptedAt:      null,
        });
        logger.warn(
          `[onSOSCreated] ❌ No valid helpers for sosId=${sosId}. Marked FAILED.`
        );
        return;
      }

      // ── Step 3: Persist queue state into SOS document ────────────────────
      await sosRef.update({
        status:          "SEARCHING",
        candidateQueue,
        currentIndex:    0,
        primaryHelperId: null,
        resolvedAt:      null,
        acceptedAt:      null,
        ...(sosData.createdAt
          ? {}
          : { createdAt: admin.firestore.FieldValue.serverTimestamp() }),
      });

      logger.info(
        `[onSOSCreated] Persisted queue (${candidateQueue.length} users), ` +
        `currentIndex=0 for sosId=${sosId}`
      );

      // ── Step 4: Track sender's active SOS (non-fatal) ────────────────────
      try {
        await db.collection("users").doc(senderId).update({ activeSOSId: sosId });
        logger.info(`[onSOSCreated] Set users/${senderId}.activeSOSId = ${sosId}`);
      } catch (err: unknown) {
        const msg = err instanceof Error ? err.message : String(err);
        logger.warn(
          `[onSOSCreated] Could not set activeSOSId on sender ${senderId}: ${msg}`
        );
      }

      // ── Step 5: Notify FIRST user ONLY ───────────────────────────────────
      const firstUserId = candidateQueue[0];
      await sendSOSNotification(sosId, firstUserId, senderId, lat, lng, 0);

      // ── Step 6: Schedule 60-second timeout for first user ────────────────
      await enqueueUserTimeout(sosId, firstUserId, 0);

      logger.info(
        `[onSOSCreated] ✅ SOS ${sosId} started. ` +
        `pool=${candidateQueue.length}, first notified=${firstUserId}`
      );

    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : String(err);
      logger.error(
        `[onSOSCreated] ❌ Unhandled error for sosId=${sosId}: ${msg}`,
        err
      );
    }
  }
);
