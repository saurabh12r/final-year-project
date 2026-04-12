import { onDocumentCreated } from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";

/**
 * Trigger: fires when a new message is created in group_messages/{messageId}.
 *
 * Acts as a server-side safeguard: if a message is written (via Admin SDK or
 * a security-rules bypass) while the group chat is locked, this function
 * immediately deletes it.
 *
 * Firestore Security Rules are the primary enforcement layer; this is the
 * backend redundancy layer.
 *
 * Note: the message document must contain a `groupId` field pointing to the
 * parent sos_groups/{groupId} document.
 */
export const onGroupMessageCreated = onDocumentCreated(
  "group_messages/{messageId}",
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;

    const messageData = snapshot.data();
    const groupId: string | undefined = messageData.groupId;
    const messageId = event.params.messageId;

    if (!groupId) {
      logger.warn(
        `[onGroupMessageCreated] Message ${messageId} has no groupId. Ignoring.`
      );
      return;
    }

    const db = admin.firestore();

    try {
      const groupDoc = await db.collection("sos_groups").doc(groupId).get();

      if (!groupDoc.exists) {
        logger.error(
          `[onGroupMessageCreated] Group ${groupId} does not exist. ` +
          `Deleting rogue message ${messageId}.`
        );
        await snapshot.ref.delete();
        return;
      }

      const groupData = groupDoc.data()!;
      const chatEnabled: boolean = groupData.chatEnabled ?? true;
      const lockedAt: admin.firestore.Timestamp | undefined =
        groupData.lockedAt;

      const isLocked = !chatEnabled || lockedAt != null;

      if (isLocked) {
        logger.warn(
          `[SECURITY] Message written to LOCKED group. ` +
          `groupId=${groupId} sender=${messageData.senderId} ` +
          `messageId=${messageId}. Deleting.`
        );
        await snapshot.ref.delete();
      }

    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : String(err);
      logger.error(
        `[onGroupMessageCreated] Error processing message ${messageId}: ${msg}`,
        err
      );
    }
  }
);
