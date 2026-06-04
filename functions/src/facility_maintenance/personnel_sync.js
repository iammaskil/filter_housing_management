import { getFirestore } from 'firebase-admin/firestore';
import { firestore } from 'firebase-functions/v1';
import { P } from '../paths.js';

const db = () => getFirestore();

/**
 * Syncs globally created Technicians and Financial Secretaries down to
 * the 'users' subcollection of the estates they are assigned to.
 * Ensures multi-estate personnel can be read locally within the estate app
 * and linked correctly for complaints.
 */
export const onGlobalPersonnelChange = firestore
  .document('users/{userId}')
  .onWrite(async (change, context) => {
    const userId = context.params.userId;
    const before = change.before.data();
    const after = change.after.data();

    const wasFMUser = before?.user_type === 'technician' || before?.user_type === 'financial_secretary';
    const isFMUser = after?.user_type === 'technician' || after?.user_type === 'financial_secretary';

    // If it was never and is not an FM user, do nothing.
    if (!wasFMUser && !isFMUser) return;

    const assignedBefore = wasFMUser ? (before?.assigned_estate_ids || []) : [];
    const assignedAfter = isFMUser ? (after?.assigned_estate_ids || []) : [];

    const addedEstates = assignedAfter.filter(eId => !assignedBefore.includes(eId));
    const removedEstates = assignedBefore.filter(eId => !assignedAfter.includes(eId));
    const maintainedEstates = assignedAfter.filter(eId => assignedBefore.includes(eId));

    const batch = db().batch();

    // 1. Remove from unassigned estates
    removedEstates.forEach(estateId => {
      const userRef = db().collection(`estates/${estateId}/users`).doc(userId);
      batch.delete(userRef);
    });

    if (change.after.exists && isFMUser) {
      // 2. Add or update in assigned estates
      const estatesToSync = [...addedEstates, ...maintainedEstates];
      estatesToSync.forEach(estateId => {
        const userRef = db().collection(`estates/${estateId}/users`).doc(userId);
        batch.set(userRef, {
          ...after,
          estate_id: estateId, // Add estate_id context for this subcollection
        }, { merge: true });
      });
    }

    await batch.commit();
  });
