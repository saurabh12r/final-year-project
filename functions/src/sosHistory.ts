/**
 * Creates `sos_history` when `sos_requests` status transitions to COMPLETED or FAILED.
 * Schema: sos_firestore_schema.md (sos_history, sos_requests).
 */
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { onDocumentUpdated } from "firebase-functions/v2/firestore";
import * as logger from "firebase-functions/logger";

const db = getFirestore();

type SOSStatus = string;

interface SOSRequestAfter {
  senderId?: string;
  status?: SOSStatus;
  lat?: unknown;
  lng?: unknown;
  primaryHelperId?: string | null;
  createdAt?: FirebaseFirestore.Timestamp;
  resolvedAt?: FirebaseFirestore.Timestamp | null;
}

function isTerminalStatus(s: unknown): s is "COMPLETED" | "FAILED" {
  return s === "COMPLETED" || s === "FAILED";
}

function buildSenderLocation(data: SOSRequestAfter): { lat: number; lng: number } | undefined {
  const lat = data.lat;
  const lng = data.lng;
  if (typeof lat === "number" && typeof lng === "number") {
    return { lat, lng };
  }
  return undefined;
}

export const onSOSUpdate = onDocumentUpdated(
  {
    document: "sos_requests/{sosId}",
    region: "asia-south1",
  },
  async (event) => {
    const sosId = event.params.sosId as string;
    const change = event.data;
    if (!change) {
      return;
    }

    const before = change.before.data() as SOSRequestAfter | undefined;
    const after = change.after.data() as SOSRequestAfter | undefined;

    const prevStatus = before?.status;
    const nextStatus = after?.status;

    if (prevStatus === nextStatus) {
      return;
    }
    if (!isTerminalStatus(nextStatus)) {
      return;
    }

    try {
      await db.runTransaction(async (tx) => {
        const historyRef = db.collection("sos_history").doc(sosId);
        const existing = await tx.get(historyRef);
        if (existing.exists) {
          logger.info("[SOS_HISTORY] Already exists, skipping", { sosId });
          return;
        }

        const senderId = after?.senderId;
        if (!senderId || typeof senderId !== "string") {
          logger.warn("[SOS_HISTORY] Missing senderId on sos_requests", { sosId });
          return;
        }

        const helperRaw = after?.primaryHelperId;
        const helperId =
          helperRaw === null || helperRaw === undefined || helperRaw === ""
            ? null
            : String(helperRaw);

        const requestedAt = after?.createdAt ?? FieldValue.serverTimestamp();
        const resolvedAt = after?.resolvedAt ?? FieldValue.serverTimestamp();

        const senderLocation = buildSenderLocation(after ?? {});

        // Exact field names per sos_history schema — no extra fields.
        const payload: Record<string, unknown> = {
          sosId,
          senderId,
          status: nextStatus,
          requestedAt,
          resolvedAt,
        };

        if (helperId) {
          payload.helperId = helperId;
        }

        if (senderLocation) {
          payload.senderLocation = senderLocation;
        }

        // acceptedAt: not available on sos_requests — TODO when backend stores acceptance time.
        // helperLocation: not on sos_requests — omit (optional in practice).

        tx.set(historyRef, payload);
      });

      console.log("[SOS_HISTORY] Created for:", sosId);
    } catch (err) {
      logger.error("[SOS_HISTORY] Transaction failed", { sosId, err });
      throw err;
    }
  }
);
