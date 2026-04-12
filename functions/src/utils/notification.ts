import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";
import { sendFCM } from "./fcm";

/**
 * Sends an SOS alert to a single candidate user and creates the tracking
 * entry in the notifications subcollection.
 *
 * Firestore write:
 *   sos_requests/{sosId}/notifications/{userId}
 *     status     : "NOTIFIED"
 *     notifiedAt : serverTimestamp
 *     respondedAt: null
 *     queueIndex : position in candidateQueue (for debugging / analytics)
 *
 * The Firestore write happens BEFORE the FCM call so that the
 * `advanceToNext` Cloud Task can always find the notification document
 * even if FCM is slow or fails.
 *
 * @param sosId      SOS request document ID
 * @param userId     Candidate helper to notify
 * @param senderId   User who triggered the SOS (included in FCM payload)
 * @param lat        SOS origin latitude
 * @param lng        SOS origin longitude
 * @param queueIndex candidateQueue index of `userId` (default 0)
 */
export async function sendSOSNotification(
  sosId: string,
  userId: string,
  senderId: string,
  lat: number,
  lng: number,
  queueIndex = 0
): Promise<void> {
  const db = admin.firestore();
  const notifRef = db
    .collection("sos_requests")
    .doc(sosId)
    .collection("notifications")
    .doc(userId);

  logger.info(
    `[Notification] Notifying userId=${userId} sosId=${sosId} queueIndex=${queueIndex}`
  );

  await notifRef.set({
    status:      "NOTIFIED",
    notifiedAt:  admin.firestore.FieldValue.serverTimestamp(),
    respondedAt: null,
    queueIndex,
  });

  await sendFCM(userId, {
    type:     "SOS_REQUEST",
    sosId,
    senderId,
    lat,
    lng,
    actions:  ["ACCEPT", "DECLINE"],
    deeplink: `app://sos/request?sosId=${sosId}`,
  });

  logger.info(`[Notification] ✅ FCM sent to userId=${userId}`);
}
