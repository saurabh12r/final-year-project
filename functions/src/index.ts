import { setGlobalOptions } from "firebase-functions/v2";
import { onRequest } from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import * as admin from "firebase-admin";

// ── Firebase Admin — initialise once before all other imports ─────────────────
admin.initializeApp();

// ── Global Cloud Functions options ────────────────────────────────────────────
setGlobalOptions({
  region: "asia-south1",
  maxInstances: 10,
});

// ── Health-check HTTP function ────────────────────────────────────────────────
export const helloWorld = onRequest((_req, res) => {
  logger.info("Health check ping", { structuredData: true });
  res.json({ status: "ok", service: "women-safety-sos" });
});

// ── SOS Triggers ──────────────────────────────────────────────────────────────
/** Creates candidateQueue, sets currentIndex=0, notifies candidateQueue[0]. */
export { onSOSCreated }        from "./triggers/onSOSCreated";

/** Handles ACCEPT → stops matching; DECLINE → advances to next candidate. */
export { onSOSResponse }       from "./triggers/onSOSResponse";

/**
 * Reacts to every sos_request status change.
 * On COMPLETED / FAILED:
 *   - writes sos_history/{sosId}
 *   - clears users/{senderId}.activeSOSId
 *   - resets users/{helperId}.activeSOS + isAvailable
 */
export { onSOSStatusChanged }  from "./triggers/onSOSStatusChanged";

// ── Cloud Tasks Handler ───────────────────────────────────────────────────────
/**
 * Fires NOTIFICATION_TIMEOUT_SECONDS (60 s) after a user is notified.
 * If they haven't responded, marks their notification TIMEOUT and advances
 * the sequential queue to the next candidate.
 */
export { advanceToNext }       from "./tasks/advanceToNext";

// ── Group Triggers ────────────────────────────────────────────────────────────
export { onGroupCreated }        from "./triggers/onGroupCreated";
export { onGroupMessageCreated } from "./triggers/onGroupMessageCreated";

// ── Scheduled Functions ───────────────────────────────────────────────────────
/** Marks SEARCHING/ACTIVE SOS requests older than 30 min as FAILED. */
export { checkSOSExpiry }  from "./scheduled/checkSOSExpiry";

/** Locks expired group chats and notifies members. */
export { lockGroupChat }   from "./scheduled/lockGroupChat";

/** Deletes sos_history entries older than 90 days. */
export { cleanupHistory }  from "./scheduled/cleanupHistory";
