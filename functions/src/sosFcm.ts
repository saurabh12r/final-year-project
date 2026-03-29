/**
 * SOS FCM: data-only payloads (no notification block) via Firebase Admin SDK.
 * Recipients are chosen server-side; no SOS UI logic here.
 */
import { getApps, initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { onDocumentCreated } from "firebase-functions/v2/firestore";
import * as logger from "firebase-functions/logger";

if (!getApps().length) {
  initializeApp();
}

const db = getFirestore();
const messaging = getMessaging();

/** FCM `data` map values must be strings. */
export async function sendSosDataOnlyToTokens(params: {
  tokens: string[];
  sosId: string;
  senderId: string;
  senderName: string;
  lat: number;
  lng: number;
}): Promise<{ successCount: number; failureCount: number }> {
  const { tokens, sosId, senderId, senderName, lat, lng } = params;
  const unique = [...new Set(tokens.filter((t) => typeof t === "string" && t.length > 0))];
  if (unique.length === 0) {
    return { successCount: 0, failureCount: 0 };
  }

  const data: Record<string, string> = {
    type: "sos_request",
    sos_id: sosId,
    sender_id: senderId,
    sender_name: senderName,
    lat: String(lat),
    lng: String(lng),
  };

  const messages = unique.map((token) => ({
    token,
    data,
    android: {
      priority: "high" as const,
    },
    apns: {
      headers: {
        "apns-priority": "10",
      },
      payload: {
        aps: {
          "content-available": 1,
        },
      },
    },
  }));

  const result = await messaging.sendEach(messages);
  if (result.failureCount > 0) {
    result.responses.forEach((r, i) => {
      if (!r.success) {
        logger.warn("[SOS_FCM] token send failed", {
          index: i,
          error: r.error?.message,
        });
      }
    });
  }
  logger.info("[SOS_FCM] sendEach done", {
    success: result.successCount,
    failure: result.failureCount,
  });
  return {
    successCount: result.successCount,
    failureCount: result.failureCount,
  };
}

/**
 * When an SOS document is created, push data messages to multiple eligible helpers.
 * Recipient selection: available users with FCM token and no active SOS (excludes sender).
 * Replace with geo batching per cloud_functions_architecture.md when ready.
 */
export const onSosRequestCreated = onDocumentCreated(
  {
    document: "sos_requests/{sosId}",
    region: "asia-south1",
  },
  async (event) => {
    const sosId = event.params.sosId as string;
    const snap = event.data;
    if (!snap) {
      return;
    }

    const doc = snap.data();
    const senderId = doc?.senderId;
    const lat = doc?.lat;
    const lng = doc?.lng;

    if (typeof senderId !== "string" || !senderId) {
      logger.warn("[SOS_FCM] missing senderId", { sosId });
      return;
    }
    if (typeof lat !== "number" || typeof lng !== "number") {
      logger.warn("[SOS_FCM] missing lat/lng", { sosId });
      return;
    }

    let senderName = "Someone";
    try {
      const senderSnap = await db.collection("users").doc(senderId).get();
      const name = senderSnap.data()?.name;
      if (typeof name === "string" && name.trim().length > 0) {
        senderName = name.trim();
      }
    } catch (e) {
      logger.error("[SOS_FCM] sender profile read failed", { senderId, e });
    }

    const usersSnap = await db
      .collection("users")
      .where("isAvailable", "==", true)
      .limit(50)
      .get();

    const tokens: string[] = [];
    for (const u of usersSnap.docs) {
      if (u.id === senderId) {
        continue;
      }
      const row = u.data();
      const active = row?.activeSOSId;
      if (active != null && active !== "") {
        continue;
      }
      const t = row?.fcmToken;
      if (typeof t === "string" && t.length > 0) {
        tokens.push(t);
      }
    }

    if (tokens.length === 0) {
      logger.info("[SOS_FCM] no recipient tokens", { sosId });
      return;
    }

    await sendSosDataOnlyToTokens({
      tokens,
      sosId,
      senderId,
      senderName,
      lat,
      lng,
    });
  }
);
