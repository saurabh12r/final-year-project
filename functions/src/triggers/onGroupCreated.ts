import { onDocumentCreated } from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";

/**
 * Trigger: fires when a new sos_group document is created.
 *
 * The expiresAt field is normally written by the onSOSResponse transaction.
 * This trigger acts as a safety net: if expiresAt was somehow omitted, it
 * sets a default 6-hour expiry so lockGroupChat can always find and close it.
 */
export const onGroupCreated = onDocumentCreated(
  "sos_groups/{groupId}",
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;

    const groupId = event.params.groupId;
    const data = snapshot.data();

    if (!data.expiresAt) {
      const EXPIRE_HOURS = 6;
      const expiresAt = new Date();
      expiresAt.setHours(expiresAt.getHours() + EXPIRE_HOURS);

      await snapshot.ref.update({
        expiresAt: admin.firestore.Timestamp.fromDate(expiresAt),
      });

      logger.info(
        `[onGroupCreated] Set default expiresAt for group ${groupId}: ${expiresAt.toISOString()}`
      );
    }
  }
);
