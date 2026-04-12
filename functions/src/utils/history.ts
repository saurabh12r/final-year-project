import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";

/**
 * Creates (or merges) an entry in sos_history/{sosId}.
 *
 * Using `sosId` as the document ID guarantees exactly one history record per
 * SOS event — no duplicates even if the function is retried.
 *
 * Called by `onSOSStatusChanged` whenever a sos_request transitions to
 * COMPLETED or FAILED.
 *
 * ── Schema: sos_history/{sosId} ─────────────────────────────────────────────
 *   sosId          : string
 *   senderId       : string
 *   helperId       : string | null   (null when SOS FAILED without helper)
 *   status         : "COMPLETED" | "FAILED"
 *   senderLocation : { lat, lng }
 *   requestedAt    : Timestamp
 *   acceptedAt     : Timestamp | null
 *   resolvedAt     : Timestamp
 */
export async function createSOSHistory(
  sosId: string,
  sosData: admin.firestore.DocumentData
): Promise<void> {
  const db = admin.firestore();

  const status = sosData.status as "COMPLETED" | "FAILED";
  const senderId = (sosData.senderId as string | undefined) ?? null;
  const helperId = (sosData.primaryHelperId as string | null | undefined) ?? null;

  const lat = (sosData.lat ?? sosData.latitude) as number | undefined;
  const lng = (sosData.lng ?? sosData.longitude) as number | undefined;

  const entry: Record<string, unknown> = {
    sosId,
    senderId,
    helperId,
    status,
    senderLocation: {
      lat: lat ?? null,
      lng: lng ?? null,
    },
    requestedAt: sosData.createdAt ?? null,
    acceptedAt: sosData.acceptedAt ?? null,
    // resolvedAt is already on the doc (set by expiry or batchAdvancer),
    // or we fall back to server time on first write
    resolvedAt:
      sosData.resolvedAt ??
      admin.firestore.FieldValue.serverTimestamp(),
  };

  try {
    // merge: true — idempotent; safe on retries
    await db
      .collection("sos_history")
      .doc(sosId)
      .set(entry, { merge: true });

    logger.info(
      `[history] ✅ History written for sosId=${sosId} status=${status} ` +
      `helper=${helperId ?? "none"}`
    );
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : String(err);
    logger.error(`[history] ❌ Failed to write history for sosId=${sosId}: ${msg}`, err);
    // Non-fatal: history failure must NOT block the cleanup path
  }
}
