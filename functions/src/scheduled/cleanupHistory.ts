import { onSchedule } from "firebase-functions/v2/scheduler";
import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";

const HISTORY_RETENTION_DAYS = 90;
/** Maximum documents deleted per run (stays within Cloud Functions timeout). */
const BATCH_LIMIT = 400;

/**
 * Runs once every 24 hours.
 *
 * Deletes sos_history documents whose `requestedAt` timestamp is older than
 * HISTORY_RETENTION_DAYS (90 days).
 *
 * ── Design notes ─────────────────────────────────────────────────────────────
 *   • LIMIT 400 per run to stay well inside the 60-second Cloud Functions
 *     timeout. If more than 400 records expire on a given day the remainder
 *     are cleaned up on the next scheduled run.
 *   • Using `requestedAt` (= SOS creation time) as the retention anchor is
 *     consistent with what the UI shows users in their history screen.
 *
 * Required Firestore index:
 *   Collection: sos_history | Field: requestedAt ASC
 */
export const cleanupHistory = onSchedule("every 24 hours", async () => {
  const db = admin.firestore();

  const cutoff = admin.firestore.Timestamp.fromDate(
    new Date(Date.now() - HISTORY_RETENTION_DAYS * 24 * 60 * 60 * 1000)
  );

  logger.info(
    `[cleanupHistory] Deleting sos_history older than ${HISTORY_RETENTION_DAYS} days ` +
    `(before ${cutoff.toDate().toISOString()})`
  );

  try {
    const snapshot = await db
      .collection("sos_history")
      .where("requestedAt", "<", cutoff)
      .limit(BATCH_LIMIT)
      .get();

    if (snapshot.empty) {
      logger.info("[cleanupHistory] No old history entries to delete.");
      return;
    }

    const batch = db.batch();
    snapshot.docs.forEach((doc) => batch.delete(doc.ref));
    await batch.commit();

    logger.info(
      `[cleanupHistory] ✅ Deleted ${snapshot.size} history entry/entries ` +
      `(limit=${BATCH_LIMIT}).`
    );

  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : String(err);
    logger.error(`[cleanupHistory] ❌ Error: ${msg}`, err);
  }
});
