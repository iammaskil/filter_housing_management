import './src/env_init.js';
import { firestore } from 'firebase-functions/v1';
import { pubsub } from 'firebase-functions/v1';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { getAuth } from 'firebase-admin/auth';
import { getMessaging } from 'firebase-admin/messaging';
import { syncCardToActiveCollection, syncAllCardsForPrincipal, syncAllCardsForEstate, syncAllDependentCards } from './src/access_cards/sync.js';
import { generatePatrolTasks, validatePatrols, rotateGuardAssignments } from './src/patrol/patrol_functions.js';
import { onPanicCreated } from './src/patrol/panic_patrol_integration.js';
import { onCheckpointScanned } from './src/patrol/coverage_tracker.js';
import { P } from './src/paths.js';
 
// Re-export patrol functions
export { generatePatrolTasks, validatePatrols, rotateGuardAssignments, onPanicCreated, onCheckpointScanned };

// Re-export Paystack functions
export {
  verifyBankAccount,
  createEstateBank,
  updateEstateBank,
  initializeEstatePayment,
  listPaystackBanks,
  paystackWebhook,
  verifyPaystackReference,
} from './src/paystack/paystack_functions.js';

// Re-export Facility Maintenance triggers
export { onGlobalPersonnelChange } from './src/facility_maintenance/personnel_sync.js';
export { onComplaintUpdated } from './src/facility_maintenance/complaint_triggers.js';

// Re-export Estate Administration & Manager User Cloud Functions
import { onEstateConfigUpdate } from './src/estate/estate_configuration.js';
export const onEstateConfigChange = firestore.document('estates/{estateId}').onUpdate(onEstateConfigUpdate);
export { deleteEstateByAdmin } from './src/estate/delete_estate.js';
export { deleteUsersByManager } from './src/user/delete_user.js';
export {
  requestResidentSelfDeactivation,
  restoreDeactivatedAccount,
  purgeExpiredDeactivatedAccounts,
} from './src/user/self_deletion.js';

// Re-export Resident Email Change Workflow Cloud Functions
export {
  approveEmailChangeRequest,
  rejectEmailChangeRequest,
} from './src/user/email_change_functions.js';

// Re-export Payment Reminder Cron & Test Cloud Functions
export {
  hourlyPaymentReminderCron,
  dailyPaymentReminderCron,
  testPaymentReminders,
} from './src/payments/payment_reminders.js';

// Re-export Multi-Device Login Challenge Functions
export {
  initiateDeviceLoginChallenge,
  respondDeviceLoginChallenge,
  claimApprovedDeviceSession,
  sendLoginChallengeOtp,
  verifyLoginChallengeOtp,
  cancelDeviceLoginChallenge,
} from './src/auth/device_challenge_functions.js';

// Re-export Broadcast & Direct Email Functions and Job Processing Trigger
export { broadcastEmail } from './src/email/broadcast_email.js';
export { directEmail } from './src/email/direct_email.js';
export { onEmailJobCreated } from './src/email/process_email_job.js';

initializeApp();

const db = () => getFirestore();

// ── Card Request ──────────────────────────────────────────────────────────────
export const onCardRequestChange = firestore
  .document('estates/{estateId}/card_requests/{requestId}')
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

// ── Resident Billing ──────────────────────────────────────────────────────────
export const onBillingStatusChange = firestore
  .document('estates/{estateId}/resident_billing/{billingDocId}')
  .onWrite(async (change, context) => {
    const estateId = context.params.estateId;
    const actualResidentId = context.params.billingDocId.split('_')[0];
    await syncAllCardsForPrincipal(actualResidentId, estateId);
  });

// ── One-Time Bill ─────────────────────────────────────────────────────────────
export const onBillChange = firestore
  .document('estates/{estateId}/one_time_bills/{billId}')
  .onWrite(async (change, context) => {
    const before = change.before.exists ? change.before.data() : null;
    const after = change.after.exists ? change.after.data() : null;

    const wasRestricting = before?.can_cause_restriction === true;
    const isRestricting = after?.can_cause_restriction === true;

    if (!wasRestricting && !isRestricting) return;

    await syncAllCardsForEstate(context.params.estateId);
  });

// (Removed old resident_rent trigger as it is now covered by onBillingStatusChange)

// ── User Change (Card Sync & Global Mirror) ──────────────────────────────────
export const onUserChange = firestore
  .document('estates/{estateId}/users/{userId}')
  .onWrite(async (change, context) => {
    const estateId = context.params.estateId;
    const userId = context.params.userId;
    const before = change.before.data();
    const after = change.after.data();

    // 1. Skip sync back to global if this is a globally managed role
    const userType = after?.user_type || before?.user_type;
    if (userType === 'technician' || userType === 'financial_secretary' || userType === 'manager' || userType === 'admin') {
      return;
    }

    // 2. Sync global /users mirror for routing
    if (!change.after.exists) {
      // User deleted
      await db().collection('users').doc(userId).delete();
    } else {
      // User created or updated
      // Only mirror non-null fields so partial updates do not wipe existing global user profile fields
      const mirrorData = {
        uid: userId,
        estate_id: estateId,
      };
      if (after.email !== undefined && after.email !== null) mirrorData.email = after.email;
      if (after.phone_number !== undefined && after.phone_number !== null) mirrorData.phone_number = after.phone_number;
      if (after.name !== undefined && after.name !== null) mirrorData.name = after.name;
      if (after.img_url !== undefined && after.img_url !== null) mirrorData.img_url = after.img_url;
      if (after.user_type !== undefined && after.user_type !== null) {
        mirrorData.user_type = after.user_type;
      } else if (before?.user_type) {
        mirrorData.user_type = before.user_type;
      } else {
        mirrorData.user_type = 'user';
      }

      await db().collection('users').doc(userId).set(mirrorData, { merge: true });
    }

    // 3. Sync Cards if unit members changed
    const membersBefore = JSON.stringify(before?.unit_members ?? []);
    const membersAfter = JSON.stringify(after?.unit_members ?? []);
    if (membersBefore !== membersAfter) {
      await syncAllCardsForPrincipal(userId, estateId);
    }
  });

// ── Security Change (Global Mirror) ──────────────────────────────────────────
export const onSecurityChange = firestore
  .document('estates/{estateId}/security/{userId}')
  .onWrite(async (change, context) => {
    const estateId = context.params.estateId;
    const userId = context.params.userId;
    const after = change.after.data();

    // Sync global /users mirror for routing
    if (!change.after.exists) {
      // Guard deleted
      await db().collection('users').doc(userId).delete();
    } else {
      // Guard created or updated
      const mirrorData = {
        uid: userId,
        estate_id: estateId,
        user_type: after.user_type || 'security'
      };
      if (after.email !== undefined && after.email !== null) mirrorData.email = after.email;
      if (after.phone_number !== undefined && after.phone_number !== null) mirrorData.phone_number = after.phone_number;
      if (after.name !== undefined && after.name !== null) mirrorData.name = after.name;
      if (after.img_url !== undefined && after.img_url !== null) mirrorData.img_url = after.img_url;

      await db().collection('users').doc(userId).set(mirrorData, { merge: true });
    }
  });

// ── Dependent Change ──────────────────────────────────────────────────────────
export const onDependentChange = firestore
  .document('estates/{estateId}/dependents/{dependentId}')
  .onWrite(async (change, context) => {
    const data = change.after.exists
      ? change.after.data()
      : change.before.data();
    if (!data) return;

    const estateId = context.params.estateId;

    const cardsSnap = await db()
      .collection(P.cardRequests(estateId))
      .where('target_id', '==', data.id)
      .where('status', '==', 'issued')
      .get();

    await Promise.all(
      cardsSnap.docs.map((doc) =>
        syncCardToActiveCollection(doc.data(), doc.id)
      )
    );
  });

// ── Scheduled full card sync (hourly) ─────────────────────────────────────────
export const scheduledCardSync = pubsub
  .schedule('every 1 hours')
  .onRun(async () => {
    // collectionGroup to touch all estates in one pass
    const snap = await db()
      .collectionGroup('card_requests')
      .where('status', '==', 'issued')
      .get();

    const cache = {};
    const docs = snap.docs;
    for (let i = 0; i < docs.length; i += 10) {
      const chunk = docs.slice(i, i + 10);
      await Promise.all(
        chunk.map((doc) => syncCardToActiveCollection(doc.data(), doc.id, cache))
      );
    }

    console.log(`Scheduled sync done. Processed ${docs.length} cards.`);
  });

// ── Dependent schedule cards: re-sync every 5 minutes ────────────────────────
export const syncDependentScheduleCards = pubsub
  .schedule('every 5 minutes')
  .onRun(async () => {
    const count = await syncAllDependentCards();
    console.log(`Dependent schedule sync done. Processed ${count} card(s).`);
  });

// ── Scheduled account deletions (30-day auto-delete) ─────────────────────────
export const processScheduledDeletions = pubsub
  .schedule('every 24 hours')
  .onRun(async () => {
    const cutoff = new Date();
    cutoff.setDate(cutoff.getDate() - 30);

    // collectionGroup to find deactivated users across all estates
    const deactivatedSnap = await db()
      .collectionGroup('users')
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
          .collection(P.users(estateId))
          .where('principal_resident_id', '==', principalId)
          .get();
        archiveData.members = membersSnap.docs.map((d) => d.data());

        const dependentsSnap = await db()
          .collection(P.dependents(estateId))
          .where('principal_resident_id', '==', principalId)
          .get();
        archiveData.dependents = dependentsSnap.docs.map((d) => d.data());

        const cardsSnap = await db()
          .collection(P.cardRequests(estateId))
          .where('principal_resident_id', '==', principalId)
          .get();
        archiveData.cards = cardsSnap.docs.map((d) => d.data());

        const paymentDoc = await db()
          .collection(P.residentBilling(estateId))
          .doc(`${principalId}_dues`)
          .get();
        if (paymentDoc.exists) archiveData.payment = paymentDoc.data();

        const rentDoc = await db()
          .collection(P.residentBilling(estateId))
          .doc(`${principalId}_rent`)
          .get();
        if (rentDoc.exists) archiveData.rent = rentDoc.data();

        await db()
          .collection(P.deletedResidents(estateId))
          .doc(principalId)
          .set(archiveData);

        const memberTokenRefs = membersSnap.docs.map((d) =>
          db().collection(P.tokens(estateId)).doc(d.id)
        );

        const allRefs = [
          ...membersSnap.docs.map((d) => d.ref),
          ...dependentsSnap.docs.map((d) => d.ref),
          ...cardsSnap.docs.map((d) => d.ref),
          ...memberTokenRefs,
          db().collection(P.tokens(estateId)).doc(principalId),
          db().collection(P.residentBilling(estateId)).doc(`${principalId}_dues`),
          db().collection(P.residentBilling(estateId)).doc(`${principalId}_rent`),
          principalDoc.ref,
        ];

        for (let i = 0; i < allRefs.length; i += 499) {
          const chunk = allRefs.slice(i, i + 499);
          const b = db().batch();
          chunk.forEach((ref) => b.delete(ref));
          await b.commit();
        }

        // Clean global /users mirror for principal and members
        try {
          await db().collection('users').doc(principalId).delete();
          for (const mDoc of membersSnap.docs) {
            await db().collection('users').doc(mDoc.id).delete();
          }
        } catch (_) { }

        // Permanently delete Firebase Auth accounts so phone numbers/emails can re-register
        const authUserIds = [principalId, ...membersSnap.docs.map((d) => d.id)];
        for (const authUid of authUserIds) {
          try {
            await getAuth().deleteUser(authUid);
          } catch (authErr) {
            console.warn(`Could not delete Auth user ${authUid}:`, authErr);
          }
        }

        console.log(`Archived and permanently deleted account: ${principalId} (estate: ${estateId})`);
      } catch (err) {
        console.error(`Failed to process deletion for ${principalId}:`, err);
      }
    }
  });

// ── Delete Auth user whenever a resident is archived to deleted_residents ─────
export const onResidentDeleted = firestore
  .document('estates/{estateId}/deleted_residents/{docId}')
  .onCreate(async (snap, context) => {
    const docId = context.params.docId;
    const data = snap.data();

    // 1. Delete primary target Auth account
    try {
      await getAuth().deleteUser(docId);
      console.log(`Deleted Auth user for archived resident: ${docId}`);
    } catch (err) {
      console.warn(`Could not delete Auth user ${docId}:`, err.message);
    }

    // 2. Delete member Auth accounts if archived
    if (data && Array.isArray(data.members)) {
      for (const m of data.members) {
        const memberUid = m.uid || m.user_id;
        if (memberUid) {
          try {
            await getAuth().deleteUser(memberUid);
            console.log(`Deleted Auth user for archived member: ${memberUid}`);
          } catch (err) {
            console.warn(`Could not delete Auth user ${memberUid}:`, err.message);
          }
        }
      }
    }
  });

// ── Billing Status Checker: mark restricted & sync cards every 30 min ──────────
//
// This fills the gap between payment events. When a resident's due date (or
// grace period) passes without a payment, neither dues nor rent Firestore docs
// are written to — so the Firestore triggers never fire. This scheduler catches
// those cases and ensures `active_cards` stays accurate within 30 minutes.
export const checkExpiredPayments = pubsub
  .schedule('every 30 minutes')
  .onRun(async () => {
    const now = new Date();
    const nowMs = now.getTime();
    let restrictedCount = 0;

    // Cache to prevent redundant estate reads
    const automatedEstatesCache = new Map();
    const isAutomated = async (estateId) => {
      if (automatedEstatesCache.has(estateId)) return automatedEstatesCache.get(estateId);
      const eDoc = await db().collection('estates').doc(estateId).get();
      if (!eDoc.exists) {
        automatedEstatesCache.set(estateId, true);
        return true;
      }
      const data = eDoc.data();
      // Skip restriction logic if pilot mode is enabled (always active, no billing)
      if (data.pilot_settings?.is_enabled === true) {
        automatedEstatesCache.set(estateId, false);
        return false;
      }
      const val = data.is_automated_payments ?? true;
      automatedEstatesCache.set(estateId, val);
      return val;
    };

    // ── 1. Sweep dues (resident_billing dues) ──────────────────────────────────
    const duesSnap = await db()
      .collectionGroup('resident_billing')
      .where('billing_type', '==', 'dues')
      .where('next_due_date', '<=', now)
      .get();

    for (const doc of duesSnap.docs) {
      const data = doc.data();
      // Skip docs that are already explicitly restricted (admin override) or suspended
      if (data.status === 'restricted' || data.status === 'suspended') continue;

      const nextDueMs  = data.next_due_date?.toMillis?.() ?? 0;
      const graceDays  = data.grace_period_days ?? 0;           // written by webhook since fix
      const graceEnds  = nextDueMs + graceDays * 86_400_000;

      if (nowMs > graceEnds) {
        // Extract estateId from the doc path: estates/{estateId}/resident_payments/{residentId}
        const pathParts = doc.ref.path.split('/');
        const estateId  = pathParts[1];

        // Skip restriction logic for manual estates
        if (!(await isAutomated(estateId))) continue;

        // Grace has expired — mark restricted and sync cards
        try {
          await doc.ref.set({ status: 'restricted', updated_at: new Date() }, { merge: true });
          const principalId = doc.id.replace('_dues', '');
          await syncAllCardsForPrincipal(principalId, estateId);
          restrictedCount++;
        } catch (err) {
          console.error(`[BillingChecker] Failed to restrict dues for ${doc.id}:`, err);
        }
      } else if (data.status === 'active') {
        // Due date passed but grace not expired — mark grace
        try {
          await doc.ref.set({ status: 'grace', updated_at: new Date() }, { merge: true });
        } catch (err) {
          console.error(`[BillingChecker] Failed to mark grace dues for ${doc.id}:`, err);
        }
      }
    }

    // ── 2. Sweep rent (resident_billing rent) ──────────────────────────────────
    const rentSnap = await db()
      .collectionGroup('resident_billing')
      .where('billing_type', '==', 'rent')
      .where('next_rent_due_date', '<=', now)
      .get();

    for (const doc of rentSnap.docs) {
      const data = doc.data();
      // Skip docs already explicitly restricted (admin override or already processed) or suspended
      if (data.status === 'restricted' || data.status === 'suspended') continue;

      const nextDueMs  = data.next_rent_due_date?.toMillis?.() ?? 0;
      const graceDays  = data.grace_period_days ?? 30;
      const graceEnds  = nextDueMs + graceDays * 86_400_000;

      if (nowMs > graceEnds) {
        const pathParts  = doc.ref.path.split('/');
        const estateId   = pathParts[1];

        // Skip restriction logic for manual estates
        if (!(await isAutomated(estateId))) continue;

        try {
          await doc.ref.set({ status: 'restricted', updated_at: new Date() }, { merge: true });
          const principalId = doc.id.replace('_rent', '');
          await syncAllCardsForPrincipal(principalId, estateId);
          restrictedCount++;
        } catch (err) {
          console.error(`[BillingChecker] Failed to restrict rent for ${doc.id}:`, err);
        }
      } else if (data.status === 'active') {
        // Due date passed but grace not expired — mark grace
        try {
          await doc.ref.set({ status: 'grace', updated_at: new Date() }, { merge: true });
        } catch (err) {
          console.error(`[BillingChecker] Failed to mark grace rent for ${doc.id}:`, err);
        }
      }
    }

    // ── 3. Sweep one_time_bills with canCauseRestriction ───────────────────────
    // Bills are estate-wide docs — there is no per-resident status to write.
    // Instead, when a bill's grace period expires, we re-sync ALL cards for that
    // estate so isCardEligible re-evaluates every resident against the bill live.
    // We only act on bills whose grace window JUST expired (within the last 30 min)
    // to avoid redundant full-estate syncs on every run.
    const billsSnap = await db()
      .collectionGroup('one_time_bills')
      .where('can_cause_restriction', '==', true)
      .get();

    const estatesNeedingBillSync = new Set();

    for (const doc of billsSnap.docs) {
      const bill = doc.data();

      // Skip expired bills (expiry_date passed — no longer active)
      if (bill.expiry_date && bill.expiry_date.toMillis() < nowMs) continue;

      // Restriction window: base is due_date if set, else created_at
      const baseMillis =
        bill.due_date?.toMillis?.() ??
        bill.created_at?.toMillis?.() ??
        nowMs;
      const graceDays = bill.grace_period_days ?? 0;
      const restrictionDate = baseMillis + graceDays * 86_400_000;

      // Only act if grace JUST expired (within the last 30 min window)
      const thirtyMinAgoMs = nowMs - 30 * 60_000;
      if (nowMs >= restrictionDate && restrictionDate >= thirtyMinAgoMs) {
        // Extract estateId from path: estates/{estateId}/one_time_bills/{billId}
        const pathParts = doc.ref.path.split('/');
        const estateId = pathParts[1];

        // Skip sync for manual estates
        if (!(await isAutomated(estateId))) continue;

        estatesNeedingBillSync.add(estateId);
      }
    }

    for (const estateId of estatesNeedingBillSync) {
      try {
        await syncAllCardsForEstate(estateId);
        console.log(`[BillingChecker] Bill grace expired — synced all cards for estate ${estateId}`);
        restrictedCount++;
      } catch (err) {
        console.error(`[BillingChecker] Failed to sync cards for estate ${estateId}:`, err);
      }
    }

    console.log(`[BillingChecker] Done. Processed ${restrictedCount} restriction event(s).`);
  });

// ── Card Inventory: warn 30 min before slot expires ───────────────────────────
export const warnExpiringReservations = pubsub
  .schedule('every 15 minutes')
  .onRun(async () => {
    const now = new Date();
    const thirtyMinFromNow = new Date(now.getTime() + 30 * 60_000);

    // collectionGroup across all estates
    const soonSnap = await db()
      .collectionGroup('card_requests')
      .where('status', '==', 'pending_payment')
      .where('expires_at', '<=', thirtyMinFromNow)
      .where('expires_at', '>', now)
      .get();

    if (soonSnap.empty) {
      console.log('No reservations expiring soon.');
      return;
    }

    let warned = 0;
    const warnedResidents = new Set();
    for (const doc of soonSnap.docs) {
      const data = doc.data();
      if (data.expiry_warned) continue;

      const residentId = data.principal_resident_id;
      const estateId = data.estate_id;
      const targetName = data.target_name ?? 'your';

      if (residentId && warnedResidents.has(residentId)) {
        await doc.ref.update({ expiry_warned: true });
        continue;
      }
      if (residentId) warnedResidents.add(residentId);

      try {
        await sendPushNotification(
          residentId,
          estateId,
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
export const expireCardReservations = pubsub
  .schedule('every 15 minutes')
  .onRun(async () => {
    const now = new Date();

    // collectionGroup across all estates
    const expiredSnap = await db()
      .collectionGroup('card_requests')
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
      const inventoryRef = db().collection(P.cardInventory(estateId)).doc(estateId);

      await db().runTransaction(async (tx) => {
        const invSnap = await tx.get(inventoryRef);

        for (const doc of docs) {
          tx.update(doc.ref, { 'status': 'expired', 'expires_at': null });
        }

        if (invSnap.exists) {
          tx.update(inventoryRef, {
            'available_cards': FieldValue.increment(docs.length),
          });
        }
      });

      const notifiedResidents = new Set();
      for (const doc of docs) {
        const data = doc.data();
        const residentId = data.principal_resident_id;
        if (!residentId || notifiedResidents.has(residentId)) continue;
        notifiedResidents.add(residentId);
        try {
          await sendPushNotification(
            residentId,
            estateId,
            'Card Reservation Expired',
            'Your reserved access card has expired due to non-payment. Please reserve again if you still need it.'
          );
        } catch (e) {
          console.error(`Failed to notify resident ${residentId}:`, e);
        }
      }

      console.log(`Expired ${docs.length} reservation(s) for estate ${estateId}; slots returned to pool.`);
    }
  });

// ── Card Inventory: auto-close when sold out ──────────────────────────────────
export const onCardInventoryChange = firestore
  .document('estates/{estateId}/card_inventory/{docId}')
  .onWrite(async (change, context) => {
    if (!change.after.exists) return;

    const after = change.after.data();
    const before = change.before.exists ? change.before.data() : null;
    const estateId = context.params.estateId;

    if (after.is_active && after.available_cards <= 0) {
      await change.after.ref.update({ 'is_active': false });
      console.log(`Estate ${estateId}: sold out, is_active set to false.`);
    }

    const justActivated = after.is_active && (!before || !before.is_active);
    const restocked = after.is_active && before && (after.available_cards > before.available_cards);

    if (justActivated || restocked) {
      await syncAllCardsForEstate(estateId);

      const waitlistSnap = await db()
        .collection(P.cardWaitlist(estateId))
        .get();

      if (!waitlistSnap.empty) {
        const batch = db().batch();
        const promises = waitlistSnap.docs.map(async (doc) => {
          const entry = doc.data();
          try {
            await sendPushNotification(
              entry.resident_id,
              estateId,
              'Cards Now Open',
              `Access cards are now open! Reserve yours before they run out!`
            );
          } catch (e) {
            console.error(`Failed to notify waitlisted resident ${entry.resident_id}:`, e);
          }
          batch.delete(doc.ref);
        });
        await Promise.all(promises);
        await batch.commit();
        console.log(`Notified and cleared ${waitlistSnap.size} waitlisted resident(s) for estate ${estateId}.`);
      }
    }
  });

// ── Push Notification Helper ──────────────────────────────────────────────────
export async function sendPushNotification(residentId, estateId, title, body) {
  try {
    // Direct doc lookup using uid as token doc ID
    const tokenDoc = await db()
      .collection(P.tokens(estateId))
      .doc(residentId)
      .get();

    if (!tokenDoc.exists) {
      console.warn(`[PUSH] No FCM token for resident ${residentId}`);
      return;
    }

    const fcmToken = tokenDoc.data().token;

    await getMessaging().send({
      token: fcmToken,
      notification: { title, body },
    });

    console.log(`[PUSH] Notification sent to resident ${residentId}`);
  } catch (err) {
    console.error(`[PUSH] Failed to send notification to ${residentId}:`, err);
  }
}