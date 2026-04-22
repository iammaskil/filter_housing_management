import { firestore } from 'firebase-functions/v1';
import { pubsub } from 'firebase-functions/v1';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { syncCardToActiveCollection, syncAllCardsForPrincipal, syncAllCardsForEstate } from './src/access_cards/sync.js';
import { generatePatrolTasks, validatePatrols, rotateGuardAssignments } from './src/patrol/patrol_functions.js';
import { onPanicCreated } from './src/patrol/panic_patrol_integration.js';
import { onCheckpointScanned } from './src/patrol/coverage_tracker.js';

// Re-export patrol functions (including new rotation function)
export { generatePatrolTasks, validatePatrols, rotateGuardAssignments, onPanicCreated, onCheckpointScanned };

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

export const processScheduledDeletions = pubsub
  .schedule('every 24 hours')
  .onRun(async () => {
    const cutoff = new Date();
    cutoff.setDate(cutoff.getDate() - 30);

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

        const membersSnap = await db()
          .collection('users')
          .where('principal_resident_id', '==', principalId)
          .get();
        archiveData.members = membersSnap.docs.map((d) => d.data());

        const dependentsSnap = await db()
          .collection('dependents')
          .where('principal_resident_id', '==', principalId)
          .get();
        archiveData.dependents = dependentsSnap.docs.map((d) => d.data());

        const cardsSnap = await db()
          .collection('card_requests')
          .where('principal_resident_id', '==', principalId)
          .get();
        archiveData.cards = cardsSnap.docs.map((d) => d.data());

        const paymentDoc = await db()
          .collection('resident_payments')
          .doc(principalId)
          .get();
        if (paymentDoc.exists) archiveData.payment = paymentDoc.data();

        const rentDoc = await db()
          .collection('resident_rent')
          .doc(principalId)
          .get();
        if (rentDoc.exists) archiveData.rent = rentDoc.data();

        await db()
          .collection('deleted_residents')
          .doc(principalId)
          .set(archiveData);

        const allRefs = [
          ...membersSnap.docs.map((d) => d.ref),
          ...dependentsSnap.docs.map((d) => d.ref),
          ...cardsSnap.docs.map((d) => d.ref),
          db().collection('resident_payments').doc(principalId),
          db().collection('resident_rent').doc(principalId),
          principalDoc.ref,
        ];

        for (let i = 0; i < allRefs.length; i += 499) {
          const chunk = allRefs.slice(i, i + 499);
          const b = db().batch();
          chunk.forEach((ref) => b.delete(ref));
          await b.commit();
        }

        console.log(
          `Archived and deleted account: ${principalId} (estate: ${estateId})`
        );
      } catch (err) {
        console.error(
          `Failed to process deletion for ${principalId}:`,
          err
        );
      }
    }
  });

// ── Card Inventory: warn residents 30 min before slot expires ─────────────────
// Runs every 15 minutes, finds pending_payment requests expiring within 30 min,
// and sends a reminder push notification (idempotent via expiry_warned flag).
export const warnExpiringReservations = pubsub
  .schedule('every 15 minutes')
  .onRun(async () => {
    const now = new Date();
    const thirtyMinFromNow = new Date(now.getTime() + 30 * 60_000);

    const soonSnap = await db()
      .collection('card_requests')
      .where('status', '==', 'pending_payment')
      .where('expires_at', '<=', thirtyMinFromNow)
      .where('expires_at', '>', now)
      .get();

    if (soonSnap.empty) {
      console.log('No reservations expiring soon.');
      return;
    }

    let warned = 0;
    for (const doc of soonSnap.docs) {
      const data = doc.data();
      if (data.expiry_warned) continue; // already notified

      const residentId = data.principal_resident_id;
      const targetName = data.target_name ?? 'your';

      try {
        await sendPushNotification(
          residentId,
          'Payment Reminder',
          `Your card reservation for ${targetName} expires in less than 30 minutes. Pay now to keep your slot.`
        );
        await doc.ref.update({ expiry_warned: true });
        warned++;
      } catch (e) {
        console.error(`Failed to warn resident ${residentId}:`, e);
      }
    }

    console.log(`Warned ${warned} resident(s) about expiring reservations.`);
  });

// ── Card Inventory: expire unpaid holds every 15 minutes ─────────────────────
// When a resident reserves a slot they have 2 hours to pay.
// This cron cancels overdue reservations and returns the slot to the pool.
export const expireCardReservations = pubsub
  .schedule('every 15 minutes')
  .onRun(async () => {
    const now = new Date();

    const expiredSnap = await db()
      .collection('card_requests')
      .where('status', '==', 'pending_payment')
      .where('expires_at', '<=', now)
      .get();

    if (expiredSnap.empty) {
      console.log('No expired card reservations.');
      return;
    }

    const byEstate = {};

    for (const doc of expiredSnap.docs) {
      const data = doc.data();
      const estateId = data.estate_id;
      if (!byEstate[estateId]) byEstate[estateId] = [];
      byEstate[estateId].push(doc);
    }

    for (const [estateId, docs] of Object.entries(byEstate)) {
      const inventoryRef = db().collection('card_inventory').doc(estateId);

      await db().runTransaction(async (tx) => {
        const invSnap = await tx.get(inventoryRef);

        // Cancel each card request and return slots if inventory exists
        for (const doc of docs) {
          tx.update(doc.ref, {
            'status': 'expired',
            'expires_at': null,
          });
        }

        if (invSnap.exists) {
          tx.update(inventoryRef, {
            'available_cards': FieldValue.increment(docs.length),
          });
        }
      });

      // Send push notifications to affected residents
      for (const doc of docs) {
        const data = doc.data();
        const residentId = data.principal_resident_id;
        try {
          await sendPushNotification(
            residentId,
            'Card Reservation Expired',
            'Your reserved access card has expired due to non-payment. Please reserve again if you still need it.'
          );
        } catch (e) {
          console.error(`Failed to notify resident ${residentId}:`, e);
        }
      }

      console.log(
        `Expired ${docs.length} reservation(s) for estate ${estateId}; slots returned to pool.`
      );
    }
  });

// ── Card Inventory: auto-close when sold out ──────────────────────────────────
// When available_cards reaches 0, mark is_active = false automatically.
export const onCardInventoryChange = firestore
  .document('card_inventory/{estateId}')
  .onWrite(async (change, context) => {
    if (!change.after.exists) return;

    const after = change.after.data();
    const before = change.before.exists ? change.before.data() : null;

    // Auto-close when sold out
    if (after.is_active && after.available_cards <= 0) {
      await change.after.ref.update({ 'is_active': false });
      console.log(`Estate ${context.params.estateId}: sold out, is_active set to false.`);
    }

    // When is_active flips to true (new announcement) → re-sync all estate cards
    // so previously blocked cards are re-evaluated against the new inventory.
    const justActivated = after.is_active && (!before || !before.is_active);
    if (justActivated) {
      await syncAllCardsForEstate(context.params.estateId);

      // Auto-notify waitlisted residents that cards are now available
      const estateId = context.params.estateId;
      const waitlistSnap = await db()
        .collection('card_waitlist')
        .where('estate_id', '==', estateId)
        .get();

      if (!waitlistSnap.empty) {
        const promises = waitlistSnap.docs.map(async (doc) => {
          const entry = doc.data();
          try {
            await sendPushNotification(
              entry.resident_id,
              'Cards Now Available!',
              `${after.available_cards ?? after.total_cards} access cards are now available. You requested ${entry.cards_needed} — reserve yours before they run out!`
            );
          } catch (e) {
            console.error(`Failed to notify waitlisted resident ${entry.resident_id}:`, e);
          }
        });
        await Promise.all(promises);
        console.log(`Notified ${waitlistSnap.size} waitlisted resident(s) for estate ${estateId}.`);
      }
    }
  });

  // Send push notifaction helper
async function sendPushNotification(residentId, title, body) {
  try {
    const tokenSnap = await db()
      .collection('tokens')
      .where('uid', '==', residentId)
      .limit(1)
      .get();

    if (tokenSnap.empty) {
      console.warn(`[PUSH] No FCM token for resident ${residentId}`);
      return;
    }

    const fcmToken = tokenSnap.docs[0].data().token;

    await getMessaging().send({
      token: fcmToken,
      notification: { title, body },
    });

    console.log(`[PUSH] Notification sent to resident ${residentId}`);
  } catch (err) {
    console.error(`[PUSH] Failed to send notification to ${residentId}:`, err);
  }
}