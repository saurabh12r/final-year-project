import { onSchedule } from "firebase-functions/v2/scheduler";
import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";
import { sendFCM } from "../utils/fcm";

/**
 * Runs every 5 minutes.
 *
 * Finds sos_groups whose `expiresAt` has passed and `chatEnabled` is still
 * true, then disables the chat and notifies all members.
 *
 * Required Firestore composite index:
 *   Collection: sos_groups | Fields: chatEnabled ASC, expiresAt ASC
 */
export const lockGroupChat = onSchedule("every 5 minutes", async () => {
  const db = admin.firestore();
  const now = admin.firestore.Timestamp.now();

  try {
    const expiredSnap = await db
      .collection("sos_groups")
      .where("chatEnabled", "==", true)
      .where("expiresAt", "<", now)
      .get();

    if (expiredSnap.empty) {
      logger.info("[lockGroupChat] No expired chats to lock.");
      return;
    }

    logger.info(`[lockGroupChat] Locking ${expiredSnap.size} group chat(s).`);

    const batch = db.batch();
    const notifications: Promise<void>[] = [];

    for (const doc of expiredSnap.docs) {
      const groupData = doc.data();
      const groupId = doc.id;

      batch.update(doc.ref, {
        chatEnabled: false,
        lockedAt: now,
      });

      const members: string[] = (groupData.members as string[]) ?? [];
      for (const memberId of members) {
        notifications.push(
          sendFCM(memberId, {
            type: "CHAT_LOCKED",
            groupId,
            message: "The emergency chat has expired and is now read-only.",
            deeplink: `app://group/chat?groupId=${groupId}`,
          })
        );
      }
    }

    await batch.commit();
    await Promise.all(notifications);

    logger.info(
      `[lockGroupChat] ✅ Locked ${expiredSnap.size} group chat(s).`
    );

  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : String(err);
    logger.error(`[lockGroupChat] ❌ Error: ${msg}`, err);
  }
});
