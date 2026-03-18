import { firestore } from 'firebase-functions/v1';
import { pubsub } from 'firebase-functions/v1';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { syncCardToActiveCollection, syncAllCardsForPrincipal, syncAllCardsForEstate } from './src/access_cards/sync.js';

initializeApp();

const db = () => getFirestore();

export const onCardRequestChange = firestore
  .document('card_requests/{requestId}')
  .onWrite(async (change, context) => {
    if (!change.after.exists) {
      const before = change.before.data();
      if (before?.nfc_uid) {
        await db().collection('active_cards').doc(before.nfc_uid).delete();
      }
      return;
    }
    await syncCardToActiveCollection(
      change.after.data(),
      context.params.requestId
    );
  });

export const onPaymentStatusChange = firestore
  .document('resident_payments/{residentId}')
  .onWrite(async (_, context) => {
    await syncAllCardsForPrincipal(context.params.residentId);
  });

export const onBillChange = firestore
  .document('one_time_bills/{billId}')
  .onWrite(async (change) => {
    const before = change.before.exists ? change.before.data() : null;
    const after = change.after.exists ? change.after.data() : null;

    const data = after ?? before;
    if (!data) return;

    // Run sync if the bill can cause restriction NOW
    // OR if it previously could (so we can re-enable affected cards)
    const wasRestricting = before?.can_cause_restriction === true;
    const isRestricting = after?.can_cause_restriction === true;

    if (!wasRestricting && !isRestricting) return;

    await syncAllCardsForEstate(data.estate_id);
  });

export const onRentStatusChange = firestore
  .document('resident_rent/{residentId}')
  .onWrite(async (_, context) => {
    await syncAllCardsForPrincipal(context.params.residentId);
  });

export const onUserChange = firestore
  .document('users/{userId}')
  .onWrite(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();

    const membersBefore = JSON.stringify(before?.unit_members ?? []);
    const membersAfter = JSON.stringify(after?.unit_members ?? []);
    if (membersBefore === membersAfter) return;

    await syncAllCardsForPrincipal(context.params.userId);
  });

export const onDependentChange = firestore
  .document('dependents/{dependentId}')
  .onWrite(async (change) => {
    const data = change.after.exists
      ? change.after.data()
      : change.before.data();
    if (!data) return;

    const cardsSnap = await db()
      .collection('card_requests')
      .where('target_id', '==', data.id)
      .where('status', '==', 'issued')
      .get();

    await Promise.all(
      cardsSnap.docs.map((doc) =>
        syncCardToActiveCollection(doc.data(), doc.id)
      )
    );
  });

export const scheduledCardSync = pubsub
// TODO: Change to every 1 minute for testing
  .schedule('every 1 hours')
  .onRun(async () => {
    const snap = await db()
      .collection('card_requests')
      .where('status', '==', 'issued')
      .get();

    const docs = snap.docs;
    for (let i = 0; i < docs.length; i += 10) {
      const chunk = docs.slice(i, i + 10);
      await Promise.all(
        chunk.map((doc) => syncCardToActiveCollection(doc.data(), doc.id))
      );
    }

    console.log(`Scheduled sync done. Processed ${docs.length} cards.`);
  });

/**
 * Daily job that permanently deletes accounts that have been deactivated
 * for 30 or more days with no login to restore.
 *
 * Before wiping, it archives all data to the `deleted_residents` collection.
 */
export const processScheduledDeletions = pubsub
  .schedule('every 24 hours')
  .onRun(async () => {
    const cutoff = new Date();
    cutoff.setDate(cutoff.getDate() - 30);

    // Find all principal/standalone users deactivated for more than 30 days
    const deactivatedSnap = await db()
      .collection('users')
      .where('is_deactivated', '==', true)
      .where('deactivated_at', '<=', cutoff)
      .where('principal_resident_id', '==', null)
      .get();

    if (deactivatedSnap.empty) {
      console.log('No accounts scheduled for deletion.');
      return;
    }

    for (const principalDoc of deactivatedSnap.docs) {
      const principalData = principalDoc.data();
      const principalId = principalDoc.id;
      const estateId = principalData.estate_id;

      try {
        const archiveData = {
          archived_at: new Date(),
          estate_id: estateId,
          deleted_by: 'auto_30_day',
          principal: principalData,
          members: [],
          dependents: [],
          cards: [],
          payment: null,
          rent: null,
        };

        // Gather members
        const membersSnap = await db()
          .collection('users')
          .where('principal_resident_id', '==', principalId)
          .get();
        archiveData.members = membersSnap.docs.map((d) => d.data());

        // Gather dependents
        const dependentsSnap = await db()
          .collection('dependents')
          .where('principal_resident_id', '==', principalId)
          .get();
        archiveData.dependents = dependentsSnap.docs.map((d) => d.data());

        // Gather card requests
        const cardsSnap = await db()
          .collection('card_requests')
          .where('principal_resident_id', '==', principalId)
          .get();
        archiveData.cards = cardsSnap.docs.map((d) => d.data());

        // Gather payment and rent
        const paymentDoc = await db().collection('resident_payments').doc(principalId).get();
        if (paymentDoc.exists) archiveData.payment = paymentDoc.data();
        const rentDoc = await db().collection('resident_rent').doc(principalId).get();
        if (rentDoc.exists) archiveData.rent = rentDoc.data();

        // Write archive
        await db().collection('deleted_residents').doc(principalId).set(archiveData);

        // Delete all live data in a batch
        const batch = db().batch();
        membersSnap.docs.forEach((d) => batch.delete(d.ref));
        dependentsSnap.docs.forEach((d) => batch.delete(d.ref));
        cardsSnap.docs.forEach((d) => batch.delete(d.ref));
        batch.delete(db().collection('resident_payments').doc(principalId));
        batch.delete(db().collection('resident_rent').doc(principalId));
        batch.delete(principalDoc.ref);
        await batch.commit();

        console.log(`Archived and deleted account: ${principalId} (estate: ${estateId})`);
      } catch (err) {
        console.error(`Failed to process deletion for ${principalId}:`, err);
      }
    }
  });