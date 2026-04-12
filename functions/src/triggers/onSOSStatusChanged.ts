import { onDocumentUpdated } from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";
import { createSOSHistory } from "../utils/history";

/**
 * Trigger: fires whenever a sos_requests/{sosId} document is updated.
 *
 * Reacts ONLY when `status` transitions to "COMPLETED" or "FAILED".
 * All other updates (e.g. batchDeclinedCount increment) are ignored.
 *
 * ── Responsibilities ─────────────────────────────────────────────────────────
 *
 *  1. Write sos_history/{sosId}
 *     • Uses sosId as document key → idempotent, no duplicates
 *
 *  2. Clear sender's activeSOSId
 *     • users/{senderId}.activeSOSId = null
 *     • Prevents the sender from being stuck in an "active SOS" state
 *
 *  3. Reset helper's availability flags (if a helper was assigned)
 *     • users/{primaryHelperId}.activeSOS   = false
 *     • users/{primaryHelperId}.isAvailable = true
 *     • Allows the helper to accept future SOS requests
 *
 * ── Why a separate trigger instead of inline code? ───────────────────────────
 *   Multiple code paths can cause a terminal status transition:
 *     - batchAdvancer → FAILED (queue exhausted)
 *     - checkSOSExpiry → FAILED (30-min overall timeout)
 *     - Client app     → COMPLETED (sender resolves the SOS)
 *   Centralising the cleanup here ensures it always runs regardless of which
 *   path caused the transition, with no duplication.
 *
 * ── Trigger-loop safety ───────────────────────────────────────────────────────
 *   This function updates `users/{userId}`, NOT `sos_requests/{sosId}`.
 *   There are no other triggers on the `users` collection, so no loops.
 *   The status guard (`before.status === after.status`) also prevents re-firing
 *   when unrelated fields on the SOS document are updated.
 */
export const onSOSStatusChanged = onDocumentUpdated(
  "sos_requests/{sosId}",
  async (event) => {
    const before = event.data?.before.data();
    const after  = event.data?.after.data();

    if (!before || !after) return;

    const sosId     = event.params.sosId;
    const oldStatus = before.status as string;
    const newStatus = after.status  as string;

    // Fast-exit: only care about terminal status transitions
    if (oldStatus === newStatus) return;
    if (newStatus !== "COMPLETED" && newStatus !== "FAILED") return;

    logger.info(
      `[onSOSStatusChanged] sosId=${sosId}: ${oldStatus} → ${newStatus}`
    );

    const db = admin.firestore();

    // ── 1. Write history (non-fatal — must not block cleanup) ───────────
    await createSOSHistory(sosId, after);

    // ── 2. Clear sender's activeSOSId ────────────────────────────────────
    const senderId = after.senderId as string | undefined;
    if (senderId) {
      try {
        await db.collection("users").doc(senderId).update({
          activeSOSId: null,
        });
        logger.info(
          `[onSOSStatusChanged] Cleared activeSOSId for sender ${senderId}`
        );
      } catch (err: unknown) {
        const msg = err instanceof Error ? err.message : String(err);
        logger.error(
          `[onSOSStatusChanged] Failed to clear sender state (${senderId}): ${msg}`
        );
      }
    }

    // ── 3. Reset helper availability ─────────────────────────────────────
    const helperId = after.primaryHelperId as string | null | undefined;
    if (helperId) {
      try {
        await db.collection("users").doc(helperId).update({
          activeSOS:   false,
          isAvailable: true,
        });
        logger.info(
          `[onSOSStatusChanged] Reset helper availability for ${helperId}`
        );
      } catch (err: unknown) {
        const msg = err instanceof Error ? err.message : String(err);
        logger.error(
          `[onSOSStatusChanged] Failed to reset helper state (${helperId}): ${msg}`
        );
      }
    } else {
      logger.info(
        `[onSOSStatusChanged] No helper assigned for sosId=${sosId} (${newStatus}).`
      );
    }

    logger.info(
      `[onSOSStatusChanged] ✅ Cleanup complete for sosId=${sosId} (${newStatus})`
    );
  }
);
