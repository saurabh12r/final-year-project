import * as geofire from "geofire-common";

/** Canonical location type. Always use latitude/longitude internally. */
export type Location = {
  latitude: number;
  longitude: number;
};

export type UserLocation = Location & { userId: string };

export type UserDistance = { userId: string; distance: number };

/** Haversine distance (km) between two coordinates. */
export function getDistance(a: Location, b: Location): number {
  return geofire.distanceBetween(
    [a.latitude, a.longitude],
    [b.latitude, b.longitude]
  );
}

/**
 * Returns all users within `radiusInKm` of `center`, sorted nearest-first.
 *
 * Optimised to compute the distance only once per user (avoids the
 * double-computation that separate .filter() + .map() chains cause).
 */
export function getNearbyUsers(
  center: Location,
  radiusInKm: number,
  allUserLocations: UserLocation[]
): UserDistance[] {
  const nearby: UserDistance[] = [];

  for (const user of allUserLocations) {
    const dist = geofire.distanceBetween(
      [center.latitude, center.longitude],
      [user.latitude, user.longitude]
    );
    if (dist <= radiusInKm) {
      nearby.push({ userId: user.userId, distance: dist });
    }
  }

  nearby.sort((a, b) => a.distance - b.distance);
  return nearby;
}
