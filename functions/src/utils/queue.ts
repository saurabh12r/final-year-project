import * as admin from "firebase-admin";
import * as geofire from "geofire-common";
import * as logger from "firebase-functions/logger";
import { Location } from "./distance";

// ─── Sequential matching constants ───────────────────────────────────────────

/** Maximum candidates stored in the queue for a single SOS. */
export const MAX_CANDIDATES = 10;

/**
 * Seconds to wait for a single user to respond before timing out and
 * moving to the next candidate. Cloud Tasks fires the advanceToNext
 * handler after this delay.
 */
export const NOTIFICATION_TIMEOUT_SECONDS = 60;

/** Km radius to search for helpers. */
export const SEARCH_RADIUS_KM = 50;

/** Location data older than this is considered stale. */
export const LOCATION_FRESHNESS_MS = 10 * 60 * 1000; // 10 min

// ─── Types ───────────────────────────────────────────────────────────────────

interface Candidate {
  userId: string;
  distance: number;
}

// ─── GeoHash-based user search (user_locations collection) ───────────────────

/**
 * Fetches up to `limit` valid helpers using GeoHash-bounded Firestore queries
 * against the `user_locations` collection.
 *
 * ⚠️  Requires `user_locations/{uid}.geohash` field.
 *     Use the users-collection scan in onSOSCreated (findNearbyHelpers) if
 *     the geohash field is not yet populated.
 *
 * @param center   SOS origin coordinates
 * @param exclude  User IDs to skip (always include the SOS sender)
 * @param limit    Max users to return
 */
export async function fetchNearbyValidUsers(
  center: Location,
  exclude: string[],
  limit: number
): Promise<string[]> {
  const db = admin.firestore();
  const now = Date.now();
  const excludeSet = new Set(exclude);

  logger.info("[Queue] fetchNearbyValidUsers", { center, excludeCount: exclude.length, limit });

  const bounds = geofire.geohashQueryBounds(
    [center.latitude, center.longitude],
    SEARCH_RADIUS_KM * 1000
  );

  const snapshots = await Promise.all(
    bounds.map((b) =>
      db.collection("user_locations").orderBy("geohash").startAt(b[0]).endAt(b[1]).get()
    )
  );

  const seen = new Set<string>();
  const candidates: Candidate[] = [];

  for (const snap of snapshots) {
    for (const doc of snap.docs) {
      const uid = doc.id;
      if (seen.has(uid) || excludeSet.has(uid)) continue;
      seen.add(uid);

      const data = doc.data();
      if (!data.timestamp) continue;

      const ageMs = now - (data.timestamp as admin.firestore.Timestamp).toMillis();
      if (ageMs > LOCATION_FRESHNESS_MS) continue;

      const lat: number | undefined = data.latitude ?? data.lat;
      const lng: number | undefined = data.longitude ?? data.lng;
      if (lat == null || lng == null) continue;

      const dist = geofire.distanceBetween(
        [center.latitude, center.longitude],
        [lat, lng]
      );
      if (dist <= SEARCH_RADIUS_KM) candidates.push({ userId: uid, distance: dist });
    }
  }

  candidates.sort((a, b) => a.distance - b.distance);

  const validUsers: string[] = [];
  for (const c of candidates) {
    if (validUsers.length >= limit) break;
    const userDoc = await db.collection("users").doc(c.userId).get();
    if (!userDoc.exists) continue;
    const u = userDoc.data()!;
    if (!u.isAvailable || u.activeSOS || !u.fcmToken) continue;
    validUsers.push(c.userId);
  }

  logger.info(`[Queue] ${validUsers.length}/${limit} valid users`);
  return validUsers;
}
