import { getFirestore } from 'firebase-admin/firestore';
import { firestore } from 'firebase-functions/v1';

const db = () => getFirestore();

/**
 * Ensures globally created Technicians and Financial Secretaries (Super Admin-created)
 * are NEVER stored in estate 'users' subcollections.
 * If any global staff document was previously mirrored into `estates/{estateId}/users/{userId}`,
 * this function cleans it up.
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

    // Local staff (created by Estate Managers) are allowed to have estate subcollection presence.
    // Only clean up Global Staff (is_local_staff != true).
    const isLocalBefore = before?.is_local_staff === true;
    const isLocalAfter = after?.is_local_staff === true;
    if (isLocalAfter || (isLocalBefore && !change.after.exists)) return;

    const assignedBefore = wasFMUser ? (before?.assigned_estate_ids || []) : [];
    const assignedAfter = isFMUser ? (after?.assigned_estate_ids || []) : [];
    const allEstatesToCheck = Array.from(new Set([...assignedBefore, ...assignedAfter]));

    if (allEstatesToCheck.length === 0) return;

    const batch = db().batch();
    allEstatesToCheck.forEach(estateId => {
      const userRef = db().collection(`estates/${estateId}/users`).doc(userId);
      batch.delete(userRef);
    });

    await batch.commit();
  });
