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
  .document('bills/{billId}')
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