import * as admin from "firebase-admin";
import * as logger from "firebase-functions/logger";

// ─── Payload type ─────────────────────────────────────────────────────────────

/**
 * Typed payload for all FCM messages sent by this backend.
 *
 * Rule: ALL fields must be serialisable to strings — FCM data payloads allow
 * only string key-value pairs. Conversion happens inside `sendFCM`.
 */
export interface FCMPayload {
  type: string;
  sosId?: string;
  senderId?: string;
  /** Human-readable name of the SOS sender (shown in the alert card). */
  senderName?: string;
  helperId?: string;
  groupId?: string;
  /** SOS origin latitude */
  lat?: number;
  /** SOS origin longitude */
  lng?: number;
  deeplink?: string;
  message?: string;
  actions?: string[];
}

// ─── sendFCM ──────────────────────────────────────────────────────────────────

/**
 * Sends a high-priority, **data-only** FCM message to a single user.
 *
 * Design rules:
 *  • No `notification` block on any platform — the Flutter app is responsible
 *    for rendering every notification via flutter_local_notifications.
 *  • `android.priority = "high"` wakes the device even when the screen is off.
 *  • APNS `content-available: 1` wakes the iOS app in the background.
 *  • The FCM token is fetched fresh from Firestore on every call so token
 *    rotation is handled automatically.
 *
 * Data keys the Flutter client expects:
 *   type        – message category ("sos_request", "sos_accepted", …)
 *   sos_id      – SOS document ID
 *   sender_id   – UID of the person who triggered the SOS
 *   sender_name – display name of the sender
 *   latitude    – SOS origin latitude  (string)
 *   longitude   – SOS origin longitude (string)
 *   helper_id   – UID of the assigned helper (ACCEPT messages)
 *   group_id    – sos_groups document ID
 *   deeplink    – in-app route
 *   message     – optional human-readable text
 *   actions     – JSON array, e.g. ["ACCEPT","DECLINE"]
 *   title       – localised notification title  (rendered by flutter_local_notifications)
 *   body        – localised notification body
 *   timestamp   – Unix ms (string)
 */
export async function sendFCM(userId: string, payload: FCMPayload): Promise<void> {
  logger.info(`[FCM] sendFCM userId=${userId} type=${payload.type}`);

  try {
    const userDoc = await admin
      .firestore()
      .collection("users")
      .doc(userId)
      .get();

    if (!userDoc.exists) {
      logger.warn(`[FCM] ❌ No user document for userId=${userId}`);
      return;
    }

    const userData  = userDoc.data()!;
    const fcmToken: unknown = userData.fcmToken;

    if (!fcmToken || typeof fcmToken !== "string" || fcmToken.trim() === "") {
      logger.warn(`[FCM] ❌ No valid FCM token for userId=${userId}`);
      return;
    }

    // Resolve sender display name (best-effort, fallback to "Anonymous User")
    const resolvedSenderName = await resolveSenderName(payload.senderId, payload.senderName);

    const { title, body } = buildNotificationText(payload);

    // All FCM data values MUST be strings
    const dataPayload: Record<string, string> = {
      type:        payload.type.toLowerCase(),   // "sos_request", "sos_accepted", …
      sos_id:      payload.sosId      ?? "",
      sender_id:   payload.senderId   ?? "",
      sender_name: resolvedSenderName,
      helper_id:   payload.helperId   ?? "",
      group_id:    payload.groupId    ?? "",
      latitude:    payload.lat  != null ? String(payload.lat)  : "",
      longitude:   payload.lng  != null ? String(payload.lng)  : "",
      deeplink:    payload.deeplink   ?? "",
      message:     payload.message    ?? "",
      actions:     payload.actions ? JSON.stringify(payload.actions) : "",
      // title/body let the Flutter app show the correct text without extra logic
      title,
      body,
      timestamp:   String(Date.now()),
    };

    // Send pure-data to Android so the Flutter background isolate can wake up
    // and render the custom flutter_local_notifications with ACCEPT/DECLINE buttons.
    // For iOS, send a native APNS alert with `category` to trigger native action buttons.
    const message: admin.messaging.Message = {
      token: fcmToken.trim(),
      data:  dataPayload,
      android: {
        priority: "high",
      },
      apns: {
        payload: {
          aps: {
            alert: {
              title: title,
              body: body,
            },
            sound: "default",
            category: "sos_incoming_actions", // Triggers iOS native ACCEPT/DECLINE
            contentAvailable: true,
          },
        },
        headers: {
          "apns-priority": "10",
        },
      },
    };

    const messageId = await admin.messaging().send(message);
    logger.info(`[FCM] ✅ Sent to userId=${userId} messageId=${messageId}`);

  } catch (err: unknown) {
    const code = (err as { errorInfo?: { code?: string } })?.errorInfo?.code ?? "unknown";
    const msg  = err instanceof Error ? err.message : String(err);
    logger.error(
      `[FCM] ❌ Error sending to userId=${userId}: code=${code} msg=${msg}`
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

/**
 * Fetches the sender's display name from Firestore.
 * Falls back to a provided override or "Anonymous User".
 */
async function resolveSenderName(
  senderId?: string,
  override?: string
): Promise<string> {
  if (override && override.trim()) return override.trim();
  if (!senderId) return "Anonymous User";

  try {
    const doc = await admin.firestore().collection("users").doc(senderId).get();
    if (doc.exists) {
      const data = doc.data()!;
      const name =
        (data.displayName as string | undefined) ??
        (data.name        as string | undefined) ??
        (data.fullName    as string | undefined);
      if (name && name.trim()) return name.trim();
    }
  } catch {
    // Non-fatal — fall through to default
  }
  return "Anonymous User";
}

/**
 * Returns the localised title and body for each message type.
 * These are included in the data payload so the Flutter app can render the
 * notification without additional logic.
 */
function buildNotificationText(payload: FCMPayload): {
  title: string;
  body: string;
} {
  switch (payload.type) {
    case "SOS_REQUEST":
      return {
        title: "🚨 Emergency SOS Alert!",
        body:  "Someone nearby needs help. Tap to respond.",
      };
    case "SOS_ACCEPTED":
      return {
        title: "✅ Help is on the Way!",
        body:  "A helper has accepted your SOS request.",
      };
    case "SOS_GROUP_CREATED":
      return {
        title: "👥 Emergency Group Created",
        body:  "You have been added to an emergency group.",
      };
    case "CHAT_LOCKED":
      return {
        title: "🔒 Chat Locked",
        body:  "The emergency chat has been locked.",
      };
    case "SOS_EXPIRED":
      return {
        title: "⏰ SOS Expired",
        body:  payload.message ?? "No helpers were found in time.",
      };
    default:
      return {
        title: "SOS Emergency",
        body:  payload.message ?? "New notification.",
      };
  }
}
