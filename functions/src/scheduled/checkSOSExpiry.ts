import { onSchedule } from "firebase-functions/v2/scheduler";
import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";
import { sendFCM } from "../utils/fcm";

/**
 * Runs every minute.
 *
 * Marks SOS requests that have been stuck in SEARCHING or ACTIVE state for
 * longer than EXPIRY_MINUTES as FAILED and notifies the sender.
 *
 * A SEARCHING SOS stays open while candidates are being cycled; if none
 * accepts within the window the sender gets a failure notification.
 *
 * Required Firestore composite indexes:
 *   Collection: sos_requests | Fields: status ASC, createdAt ASC
 *   (The same index covers both status values below.)
 */
export const checkSOSExpiry = onSchedule("every 1 minutes", async () => {
  const db = admin.firestore();
  const EXPIRY_MINUTES = 30;

  const cutoff = admin.firestore.Timestamp.fromDate(
    new Date(Date.now() - EXPIRY_MINUTES * 60 * 1000)
  );

  logger.info(
    `[checkSOSExpiry] Checking for SOS requests older than ${EXPIRY_MINUTES} min`
  );

  try {
    // Query both SEARCHING and ACTIVE statuses in parallel
    const [searchingSnap, activeSnap] = await Promise.all([
      db
        .collection("sos_requests")
        .where("status", "==", "SEARCHING")
        .where("createdAt", "<", cutoff)
        .get(),
      db
        .collection("sos_requests")
        .where("status", "==", "ACTIVE")
        .where("createdAt", "<", cutoff)
        .get(),
    ]);

    const allDocs = [...searchingSnap.docs, ...activeSnap.docs];

    if (allDocs.length === 0) {
      logger.info("[checkSOSExpiry] No expired SOS requests found.");
      return;
    }

    logger.info(`[checkSOSExpiry] Expiring ${allDocs.length} SOS request(s).`);

    const batch = db.batch();
    const notifications: Promise<void>[] = [];
    const now = admin.firestore.Timestamp.now();

    for (const doc of allDocs) {
      const sosData = doc.data();

      batch.update(doc.ref, {
        status: "FAILED",
        resolvedAt: now,
      });

      notifications.push(
        sendFCM(sosData.senderId, {
          type: "SOS_EXPIRED",
          sosId: doc.id,
          message: "Your SOS request has expired. Please call emergency services.",
          deeplink: "app://sos/history",
        })
      );
    }

    await batch.commit();
    await Promise.all(notifications);

    logger.info(
      `[checkSOSExpiry] ✅ Expired ${allDocs.length} SOS request(s).`
    );

  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : String(err);
    logger.error(`[checkSOSExpiry] ❌ Error: ${msg}`, err);
  }
});
