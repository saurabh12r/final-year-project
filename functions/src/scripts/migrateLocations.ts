/**
 * migrateLocations.ts
 *
 * One-time migration script to standardize Firestore location field names.
 *
 * Changes:
 *   user_locations: { lat, lng } → { latitude, longitude }
 *   sos_requests:   { lat, lng } → { latitude, longitude }
 *
 * Run with:
 *   cd functions
 *   npx ts-node src/scripts/migrateLocations.ts
 *
 * Safe to run multiple times (idempotent — skips docs already migrated).
 */

import * as admin from 'firebase-admin';
import * as serviceAccount from '../../serviceAccountKey.json';  // Download from Firebase Console → Project Settings → Service Accounts

admin.initializeApp({
    credential: admin.credential.cert(serviceAccount as admin.ServiceAccount),
});

const db = admin.firestore();

async function migrateBatch(
    collectionName: string,
    latField: string,
    lngField: string,
    newLatField: string,
    newLngField: string,
): Promise<void> {
    console.log(`\n[Migration] Starting ${collectionName}...`);

    const snapshot = await db.collection(collectionName).get();
    console.log(`[Migration] ${snapshot.size} documents found in ${collectionName}`);

    let migratedCount = 0;
    let skippedCount = 0;
    const BATCH_LIMIT = 400; // Firestore batch max is 500
    let batch = db.batch();
    let batchCount = 0;

    for (const doc of snapshot.docs) {
        const data = doc.data();

        const hasOldFields = data[latField] != null || data[lngField] != null;
        const hasNewFields = data[newLatField] != null && data[newLngField] != null;

        if (!hasOldFields) {
            if (!hasNewFields) {
                console.warn(`[Migration] ⚠️  Doc ${doc.id} — no location fields at all. Skipping.`);
            } else {
                // Already migrated
                skippedCount++;
            }
            continue;
        }

        const latitude: number = data[newLatField] ?? data[latField];
        const longitude: number = data[newLngField] ?? data[lngField];

        if (latitude == null || longitude == null) {
            console.warn(`[Migration] ⚠️  Doc ${doc.id} — could not resolve valid coordinates. Skipping.`);
            skippedCount++;
            continue;
        }

        const update: Record<string, any> = {
            [newLatField]: latitude,
            [newLngField]: longitude,
            // Remove old fields
            [latField]: admin.firestore.FieldValue.delete(),
            [lngField]: admin.firestore.FieldValue.delete(),
        };

        batch.update(doc.ref, update);
        migratedCount++;
        batchCount++;

        console.log(`[Migration] Doc ${doc.id}: ${latField}=${data[latField]} → ${newLatField}=${latitude}`);

        if (batchCount >= BATCH_LIMIT) {
            await batch.commit();
            console.log(`[Migration] Committed batch of ${batchCount}`);
            batch = db.batch();
            batchCount = 0;
        }
    }

    if (batchCount > 0) {
        await batch.commit();
        console.log(`[Migration] Committed final batch of ${batchCount}`);
    }

    console.log(`[Migration] ✅ ${collectionName} done — migrated: ${migratedCount}, skipped (already done): ${skippedCount}`);
}

async function main() {
    console.log('=== Firestore Location Field Migration ===\n');

    // Migrate user_locations: lat/lng → latitude/longitude
    await migrateBatch('user_locations', 'lat', 'lng', 'latitude', 'longitude');

    // Migrate sos_requests: lat/lng → latitude/longitude
    await migrateBatch('sos_requests', 'lat', 'lng', 'latitude', 'longitude');

    console.log('\n=== Migration Complete ===');
    process.exit(0);
}

main().catch(err => {
    console.error('[Migration] ❌ Fatal error:', err);
    process.exit(1);
});
