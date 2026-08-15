import { https as httpsv1 } from 'firebase-functions/v1';
import { getFirestore } from 'firebase-admin/firestore';
import { getAuth } from 'firebase-admin/auth';

const db = () => getFirestore();

/**
 * deleteUsersByManager - HTTPS Callable Cloud Function
 *
 * Allows Estate Managers to delete Firebase Auth user accounts for residents and local staff.
 * 1. Verifies caller is authenticated and is a manager of the specified estate or an admin.
 * 2. Deletes target UIDs from Firebase Auth via admin.auth().deleteUsers().
 * 3. Deletes global mirror documents from top-level /users/{uid}.
 */
export const deleteUsersByManager = httpsv1.onCall(async (data, context) => {
  if (!context.auth) {
    throw new httpsv1.HttpsError('unauthenticated', 'Must be logged in to execute user deletion.');
  }

  const callerUid = context.auth.uid;
  const estateId = data.estateId;
  const targetUids = Array.isArray(data.targetUids)
    ? data.targetUids
    : (data.targetUid ? [data.targetUid] : []);

  if (!estateId || typeof estateId !== 'string') {
    throw new httpsv1.HttpsError('invalid-argument', 'Valid estateId string is required.');
  }

  if (targetUids.length === 0) {
    throw new httpsv1.HttpsError('invalid-argument', 'At least one target UID is required.');
  }

  // Check caller role in estate users subcollection or global users collection
  const estateUserDoc = await db().collection('estates').doc(estateId).collection('users').doc(callerUid).get();
  const globalUserDoc = await db().collection('users').doc(callerUid).get();

  const callerRole = estateUserDoc.data()?.user_type || estateUserDoc.data()?.role || globalUserDoc.data()?.role || globalUserDoc.data()?.user_type;

  if (callerRole !== 'manager' && callerRole !== 'admin' && callerRole !== 'super_admin' && callerRole !== 'global_admin') {
    throw new httpsv1.HttpsError('permission-denied', 'Only estate managers or admins can delete user Auth accounts.');
  }

  // Filter out global staff and admins to prevent accidental permanent deletion
  const safeUidsToDelete = [];
  for (const uid of targetUids) {
    try {
      const userDoc = await db().collection('users').doc(uid).get();
      if (userDoc.exists) {
        const uData = userDoc.data();
        const role = uData.user_type || uData.role;
        const isLocalStaff = uData.is_local_staff === true || uData.isLocalStaff === true;
        if ((role === 'technician' || role === 'financial_secretary') && !isLocalStaff) {
          console.warn(`🛑 Skipping deletion of global staff UID ${uid} in deleteUsersByManager`);
          continue;
        }
        if (role === 'admin' || role === 'super_admin' || role === 'global_admin') {
          console.warn(`🛑 Skipping deletion of admin UID ${uid} in deleteUsersByManager`);
          continue;
        }
      }
    } catch (e) {
      console.warn(`Could not verify user doc for ${uid}, continuing:`, e.message);
    }
    safeUidsToDelete.push(uid);
  }

  if (safeUidsToDelete.length === 0) {
    return { success: true, deletedCount: 0, uids: [] };
  }

  console.log(`🚀 Manager ${callerUid} in estate ${estateId} requesting Auth deletion for UIDs:`, safeUidsToDelete);

  try {
    // Delete Auth accounts in batches of 1000
    for (let i = 0; i < safeUidsToDelete.length; i += 1000) {
      const batch = safeUidsToDelete.slice(i, i + 1000);
      await getAuth().deleteUsers(batch);
    }
    console.log(`✅ Successfully deleted Auth accounts for UIDs:`, safeUidsToDelete);
  } catch (error) {
    console.warn(`⚠️ Warning during Auth account deletion for UIDs ${safeUidsToDelete.join(', ')}:`, error.message);
  }

  // Delete global /users mirror docs
  try {
    const mirrorBatches = [];
    let currentBatch = db().batch();
    let count = 0;

    for (const uid of safeUidsToDelete) {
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
  } catch (error) {
    console.warn(`⚠️ Warning deleting global user mirror docs:`, error.message);
  }

  return {
    success: true,
    deletedCount: safeUidsToDelete.length,
    uids: safeUidsToDelete,
  };
});
