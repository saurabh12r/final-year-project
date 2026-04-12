import * as logger from "firebase-functions/logger";
import { onTaskDispatched } from "firebase-functions/v2/tasks";
import {
  performSequentialAdvance,
  notifyNextOrFail,
} from "../utils/sequentialAdvancer";

// ─── Task payload ─────────────────────────────────────────────────────────────

interface AdvancePayload {
  /** SOS request document ID. */
  sosId: string;
  /** The candidate user who was notified and has not responded within the window. */
  userId: string;
  /**
   * The candidateQueue index of `userId` at the time the notification was sent.
   * Acts as an optimistic-lock: if currentIndex has already been moved past
   * this value (by an earlier ACCEPT or DECLINE), the task is a no-op.
   */
  expectedIndex: number;
}

// ─── advanceToNext Cloud Task ─────────────────────────────────────────────────

/**
 * Fired by a Cloud Task after NOTIFICATION_TIMEOUT_SECONDS (60 s) when the
 * current candidate has not responded.
 *
 * Calls performSequentialAdvance with terminalStatus = "TIMEOUT":
 *   • If the user already responded  → all guards pass cleanly → no-op.
 *   • If the queue is exhausted      → SOS marked FAILED, sender notified.
 *   • Otherwise                      → next candidate notified, new task enqueued.
 */
export const advanceToNext = onTaskDispatched<AdvancePayload>(
  {
    region: "asia-south1",
    retryConfig: {
      maxAttempts:         1, // Do not retry — duplicate fires must be avoided.
      maxBackoffSeconds:   60,
      minBackoffSeconds:   10,
    },
    rateLimits: {
      maxConcurrentDispatches: 100,
    },
  },
  async (req) => {
    const { sosId, userId, expectedIndex } = req.data;

    logger.info(
      `[advanceToNext] ⏱️  Timeout fired: userId=${userId} ` +
      `index=${expectedIndex} sosId=${sosId}`
    );

    const result = await performSequentialAdvance(
      sosId,
      userId,
      "TIMEOUT",
      expectedIndex
    );

    if (!result.succeeded) {
      logger.info(
        `[advanceToNext] Guard blocked advance for sosId=${sosId}. No-op.`
      );
      return;
    }

    await notifyNextOrFail(sosId, result);
  }
);
