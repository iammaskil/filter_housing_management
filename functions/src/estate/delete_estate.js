import { https as httpsv1, runWith } from 'firebase-functions/v1';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { getAuth } from 'firebase-admin/auth';

const db = () => getFirestore();

/**
 * deleteEstateByAdmin - HTTPS Callable Cloud Function
 *
 * Permanently deletes an estate:
 * 1. Verifies caller is authenticated.
 * 2. Fetches single-estate user Auth UIDs & security guard UIDs and batch deletes them with admin.auth().deleteUsers().
 * 3. Removes estate ID from multi-estate users (technicians, financial secretaries).
 * 4. Deletes active cards matching estate_id in top-level /active_cards.
 * 5. Uses recursiveDelete() to wipe /estates/{estateId} and all 48 subcollections.
 */
export const deleteEstateByAdmin = runWith({
  timeoutSeconds: 540,
  memory: '1GB',
}).https.onCall(async (data, context) => {
  // 1. Authentication check
  if (!context.auth) {
    throw new httpsv1.HttpsError('unauthenticated', 'Must be logged in to execute this operation.');
  }

  const callerUid = context.auth.uid;

  const estateId = data.estateId;
  if (!estateId || typeof estateId !== 'string') {
    throw new httpsv1.HttpsError('invalid-argument', 'Valid estateId string is required.');
  }

  const estateRef = db().collection('estates').doc(estateId);
  const estateDoc = await estateRef.get();
  if (!estateDoc.exists) {
    throw new httpsv1.HttpsError('not-found', `Estate '${estateId}' does not exist.`);
  }

  console.log(`🚀 Starting permanent deletion for estate: ${estateId} by caller: ${callerUid}`);

  try {
    // 3. Fetch all estate users & security personnel
    const usersSnapshot = await estateRef.collection('users').get();
    const securitySnapshot = await estateRef.collection('security').get();
    const singleEstateUids = [];
    const multiEstateUserUpdates = [];

    for (const userDoc of usersSnapshot.docs) {
      const uData = userDoc.data();
      const uid = userDoc.id || uData.uid;
      if (!uid) continue;

      const userType = uData.user_type || uData.role;
      const assignedEstateIds = uData.assigned_estate_ids || uData.assignedEstateIds || [];

      // Check if global / multi-estate user (technicians, financial secretaries, global staff)
      const isLocalStaff = uData.is_local_staff === true || uData.isLocalStaff === true;
      const isGlobalStaff = (userType === 'technician' || userType === 'financial_secretary') && !isLocalStaff;

      if (isGlobalStaff || (Array.isArray(assignedEstateIds) && assignedEstateIds.length > 1)) {
        multiEstateUserUpdates.push(uid);
      } else {
        singleEstateUids.push(uid);
      }
    }

    // Collect security guard UIDs for Firebase Auth deletion
    for (const secDoc of securitySnapshot.docs) {
      const sData = secDoc.data();
      const uid = secDoc.id || sData.uid;
      if (uid && !singleEstateUids.includes(uid) && !multiEstateUserUpdates.includes(uid)) {
        singleEstateUids.push(uid);
      }
    }

    // 4. Batch delete single-estate user Auth accounts (Firebase Auth batch limit: 1000)
    if (singleEstateUids.length > 0) {
      console.log(`🗑️ Deleting ${singleEstateUids.length} single-estate user Auth accounts...`);
      for (let i = 0; i < singleEstateUids.length; i += 1000) {
        const batch = singleEstateUids.slice(i, i + 1000);
        try {
          const deleteResult = await getAuth().deleteUsers(batch);
          console.log(`Successfully deleted ${deleteResult.successCount} Auth accounts (${deleteResult.failureCount} already removed/failed).`);
        } catch (authErr) {
          console.error(`Error deleting Auth batch:`, authErr);
        }
      }

      // Delete top-level /users mirror docs for single-estate users
      const mirrorBatches = [];
      let currentBatch = db().batch();
      let count = 0;

      for (const uid of singleEstateUids) {
        const mirrorRef = db().collection('users').doc(uid);
        currentBatch.delete(mirrorRef);
        count++;
        if (count === 500) {
          mirrorBatches.push(currentBatch.commit());
          currentBatch = db().batch();
          count = 0;
        }
      }
      if (count > 0) {
        mirrorBatches.push(currentBatch.commit());
      }
      await Promise.all(mirrorBatches);
    }

    // 5. Update multi-estate users (arrayRemove estateId)
    if (multiEstateUserUpdates.length > 0) {
      console.log(`🔄 Removing estate ${estateId} from ${multiEstateUserUpdates.length} multi-estate users...`);
      const updatePromises = multiEstateUserUpdates.map(async (uid) => {
        const updates = {
          assigned_estate_ids: FieldValue.arrayRemove(estateId),
          assignedEstateIds: FieldValue.arrayRemove(estateId),
        };
        await db().collection('users').doc(uid).set(updates, { merge: true });
        await db().collection('technicians').doc(uid).set(updates, { merge: true }).catch(() => {});
        await db().collection('financial_secretaries').doc(uid).set(updates, { merge: true }).catch(() => {});
      });
      await Promise.all(updatePromises);
    }

    // 6. Delete top-level active_cards for this estate
    const activeCardsSnapshot = await db().collection('active_cards').where('estate_id', '==', estateId).get();
    if (!activeCardsSnapshot.empty) {
      console.log(`💳 Deleting ${activeCardsSnapshot.size} active cards for estate ${estateId}...`);
      const cardBatches = [];
      let currentBatch = db().batch();
      let count = 0;

      for (const cardDoc of activeCardsSnapshot.docs) {
        currentBatch.delete(cardDoc.ref);
        count++;
        if (count === 500) {
          cardBatches.push(currentBatch.commit());
          currentBatch = db().batch();
          count = 0;
        }
      }
      if (count > 0) {
        cardBatches.push(currentBatch.commit());
      }
      await Promise.all(cardBatches);
    }

    // 7. Recursive delete root estate doc and ALL subcollections (48 total)
    console.log(`🔥 Executing recursiveDelete for /estates/${estateId}...`);
    await db().recursiveDelete(estateRef);

    console.log(`✅ Successfully completed permanent deletion for estate: ${estateId}`);

    return {
      success: true,
      message: `Estate '${estateId}' and all associated subcollections, user accounts, and data were permanently deleted.`,
    };
  } catch (error) {
    console.error(`❌ Error during deleteEstateByAdmin for estate ${estateId}:`, error);
    throw new httpsv1.HttpsError('internal', `Failed to delete estate: ${error.message}`);
  }
});
