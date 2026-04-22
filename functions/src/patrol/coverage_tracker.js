import { firestore } from 'firebase-functions/v1';
import { getFirestore } from 'firebase-admin/firestore';

const db = () => getFirestore();

export const onCheckpointScanned = firestore
    .document('patrols/{patrolId}/checkpoints/{checkpointId}')
    .onCreate(async (snap, context) => {
        const checkpointData = snap.data();
        const patrolId = context.params.patrolId;
        
        // Ensure the scan was valid before applying credit
        if (checkpointData.status !== 'valid') {
            console.log(`Checkpoint ${checkpointData.beacon_name} scan was not valid. Ignored.`);
            return null;
        }

        // 1. Fetch parent patrol to acquire estate_id and guard info
        const patrolDoc = await db().collection('patrols').doc(patrolId).get();
        if (!patrolDoc.exists) {
            console.error(`Parent patrol document ${patrolId} missing.`);
            return null;
        }

        const patrolData = patrolDoc.data();
        const estateId = patrolData.estate_id;

        if (!estateId) {
            console.error(`Patrol ${patrolId} missing estate_id.`);
            return null;
        }

        const street = checkpointData.street;
        const beaconId = checkpointData.beacon_id;

        if (!street || !beaconId) {
            console.warn(`Checkpoint missing street mapping or beaconId.`);
            return null;
        }

        // Extract native offline timestamp, discarding server-receipt time.
        // This solves the 'Offline Time Warp' edge case organically.
        const scanTimestamp = checkpointData.timestamp; 

        const beaconData = {
            name: checkpointData.beacon_name,
            position: checkpointData.position || null,
            last_scan: scanTimestamp,
            guard_id: patrolData.guard_id || null,
            guard_name: patrolData.guard_name || 'Security Guard'
        };

        const updateField = `${street}.${beaconId}`;

        const updates = {
            [updateField]: beaconData
        };

        // 3. Write microscopic footprint to the estate's analytics dashboard
        const docRef = db()
            .collection('estates')
            .doc(estateId)
            .collection('analytics')
            .doc('beacon_coverage');

        try {
            // update() explicitly uses field-level merge avoiding sibling-wipe
            await docRef.update(updates);
            console.log(`[Coverage Updated] ${street} -> ${checkpointData.beacon_name} at ${scanTimestamp.toDate().toISOString()}`);
        } catch (error) {
            // If document doesn't exist yet, we catch NOT_FOUND and create it
            if (error.code === 5 || error.code === 'not-found') {
                await docRef.set({
                    [street]: {
                        [beaconId]: beaconData
                    }
                });
                console.log(`[Coverage Created] ${street} -> ${checkpointData.beacon_name} at ${scanTimestamp.toDate().toISOString()}`);
            } else {
                console.error(`Failed to update beacon coverage:`, error);
            }
        }

        return null;
    });
