/**
 * payment_reminders.js — Firebase Cloud Functions for Payment Reminders
 *
 * Replaces the standalone Render cron service.
 * Schedules:
 *   1. hourlyPaymentReminderCron: Every hour (0 * * * * WAT) -> grace period entries & bills
 *   2. testPaymentReminders: HTTPS Callable for on-demand testing & diagnostic checks
 */

import { pubsub, https as httpsv1, runWith } from 'firebase-functions/v1';
import { getFirestore } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { sendReminderEmail } from './reminder_email.js';

const db = () => getFirestore();

function toMillis(ts) {
  if (!ts) return 0;
  if (typeof ts.toMillis === 'function') return ts.toMillis();
  if (ts instanceof Date) return ts.getTime();
  return 0;
}

/**
 * Returns true if the estate is running automated payments.
 */
const _estateAutoCache = new Map();
async function isAutomatedEstate(estateId) {
  if (!estateId) return true;
  if (_estateAutoCache.has(estateId)) return _estateAutoCache.get(estateId);
  const doc = await db().collection('estates').doc(estateId).get();
  const val = doc.exists ? (doc.data().is_automated_payments ?? true) : true;
  _estateAutoCache.set(estateId, val);
  return val;
}

/**
 * Fetch resident user data with fallback to estate subcollection
 */
async function getResidentUser(residentId, estateId) {
  if (!residentId) return null;
  let userSnap = await db().collection('users').doc(residentId).get();
  let user = userSnap.exists ? { id: userSnap.id, ...userSnap.data() } : null;

  if ((!user || !user.email) && estateId) {
    const estateUserSnap = await db()
      .collection('estates')
      .doc(estateId)
      .collection('users')
      .doc(residentId)
      .get();
    if (estateUserSnap.exists) {
      user = { id: estateUserSnap.id, ...estateUserSnap.data(), ...(user || {}) };
    }
  }
  return user;
}

/**
 * Helper to get the global SLA grace period reminder frequency (default 1)
 */
const _graceFreqCache = new Map();
async function getGraceReminderFrequency(estateId) {
  if (!estateId) return 1;
  if (_graceFreqCache.has(estateId)) return _graceFreqCache.get(estateId);

  const snap = await db()
    .collection('estates')
    .doc(estateId)
    .collection('sla_config')
    .doc('Low')
    .get();
    
  const freq = snap.exists ? (snap.data().grace_period_reminder_frequency_days || 1) : 1;
  _graceFreqCache.set(estateId, freq);
  return freq;
}

/**
 * Push Notification Helper
 */
async function sendPushNotification(residentId, estateId, title, body) {
  try {
    const tokenDoc = await db()
      .collection('estates')
      .doc(estateId)
      .collection('tokens')
      .doc(residentId)
      .get();

    if (!tokenDoc.exists) return;

    const fcmToken = tokenDoc.data().token;

    await getMessaging().send({
      token: fcmToken,
      notification: { title, body },
    });
  } catch (err) {
    console.error(`[PUSH] Failed for ${residentId}:`, err);
  }
}

// ─── Section 1: Dues ─────────────────────────────────────────────────────────

export async function checkDuesGracePeriodEntries() {
  console.log('[DUES] Starting grace period check...');
  const now = new Date();
  const nowMillis = now.getTime();

  const snap = await db()
    .collectionGroup('resident_billing')
    .where('status', '==', 'grace')
    .where('billing_type', '==', 'dues')
    .get();

  if (snap.empty) {
    console.log('[DUES] No residents currently in grace period.');
    return { sentGrace: 0, sentFinal: 0, skipped: 0 };
  }

  let sentGrace = 0, sentFinal = 0, skipped = 0;
  
  for (const doc of snap.docs) {
    const payment = doc.data();
    const residentId = payment.resident_id || doc.id;
    const estateId = payment.estate_id;
    
    if (!estateId || !(await isAutomatedEstate(estateId))) {
      skipped++;
      continue;
    }

    const graceDays = payment.grace_period_days || 0;
    const graceEndMillis = toMillis(payment.next_due_date) + graceDays * 86400000;
    if (!graceEndMillis || graceEndMillis <= nowMillis) {
      skipped++;
      continue;
    }

    const timeRemainingMillis = graceEndMillis - nowMillis;
    const isFinal24h = timeRemainingMillis <= 24 * 3600000;

    const cycleKey = `dues_${toMillis(payment.next_due_date)}`;
    const finalKey = `dues_final_${graceEndMillis}`;

    try {
      const logRef = db().collection('payment_email_logs').doc(residentId);
      const logData = (await logRef.get()).data() ?? {};

      // 1. Check if we need to send the final 24h guarantee message
      if (isFinal24h) {
        if (logData.finalReminderKey === finalKey) {
          skipped++;
          continue;
        }

        const user = await getResidentUser(residentId, estateId);
        if (!user || !user.email) {
          skipped++;
          continue;
        }

        await sendReminderEmail({
          reminderType: 'final_reminder',
          paymentType: 'dues',
          user,
          itemName: 'estate dues',
          amount: payment.dues_amount || 0,
          dueDate: payment.next_due_date,
          graceEndDate: new Date(graceEndMillis),
          frequency: payment.billing_frequency || 'monthly',
        });
        
        await sendPushNotification(
          residentId, 
          estateId, 
          'Payment Access Restriction Notice', 
          'Your dues payment grace period expires in less than 24 hours. Please pay to avoid access restriction.'
        );

        await logRef.set({ finalReminderKey: finalKey, finalReminderSentAt: now }, { merge: true });
        sentFinal++;
      } 
      // 2. Otherwise, check standard frequency
      else {
        const frequencyDays = await getGraceReminderFrequency(estateId);
        const lastSentAtMillis = logData.graceSentCycleKey === cycleKey && logData.graceSentAt ? toMillis(logData.graceSentAt) : 0;
        
        if (nowMillis - lastSentAtMillis >= frequencyDays * 24 * 3600000) {
          const user = await getResidentUser(residentId, estateId);
          if (!user || !user.email) {
            skipped++;
            continue;
          }

          await sendReminderEmail({
            reminderType: 'grace_period',
            paymentType: 'dues',
            user,
            itemName: 'estate dues',
            amount: payment.dues_amount || 0,
            dueDate: payment.next_due_date,
            graceEndDate: new Date(graceEndMillis),
            frequency: payment.billing_frequency || 'monthly',
          });

          await sendPushNotification(
            residentId, 
            estateId, 
            'Dues Payment Reminder', 
            'This is a friendly reminder that your dues payment is currently in its grace period.'
          );

          await logRef.set({ graceSentCycleKey: cycleKey, graceSentAt: now }, { merge: true });
          sentGrace++;
        } else {
          skipped++;
        }
      }
    } catch (err) {
      console.error(`[DUES] Error processing ${residentId}:`, err.message);
    }
  }
  console.log(`[DUES] Check done — Grace: ${sentGrace}, Final: ${sentFinal}, Skipped: ${skipped}`);
  return { sentGrace, sentFinal, skipped };
}

// ─── Section 2: Rent ─────────────────────────────────────────────────────────

export async function checkRentGracePeriodEntries() {
  console.log('[RENT] Starting grace period check...');
  const now = new Date();
  const nowMillis = now.getTime();

  const snap = await db()
    .collectionGroup('resident_billing')
    .where('status', '==', 'grace')
    .where('billing_type', '==', 'rent')
    .get();

  if (snap.empty) {
    console.log('[RENT] No residents currently in grace period.');
    return { sentGrace: 0, sentFinal: 0, skipped: 0 };
  }

  let sentGrace = 0, sentFinal = 0, skipped = 0;
  
  for (const doc of snap.docs) {
    const rent = doc.data();
    const residentId = rent.resident_id || doc.id;
    const estateId = rent.estate_id;
    
    if (!estateId || !(await isAutomatedEstate(estateId))) {
      skipped++;
      continue;
    }

    const graceDays = rent.grace_period_days || 0;
    const graceEndMillis = toMillis(rent.next_rent_due_date) + graceDays * 86400000;
    
    if (!graceEndMillis || graceEndMillis <= nowMillis) {
      skipped++;
      continue;
    }

    const timeRemainingMillis = graceEndMillis - nowMillis;
    const isFinal24h = timeRemainingMillis <= 24 * 3600000;

    const cycleKey = `rent_${toMillis(rent.next_rent_due_date)}`;
    const finalKey = `rent_final_${graceEndMillis}`;

    try {
      const logRef = db().collection('payment_email_logs').doc(residentId);
      const logData = (await logRef.get()).data() ?? {};

      // 1. Check final 24h guarantee
      if (isFinal24h) {
        if (logData.rentFinalReminderKey === finalKey) {
          skipped++;
          continue;
        }

        const user = await getResidentUser(residentId, estateId);
        if (!user || !user.email) {
          skipped++;
          continue;
        }

        await sendReminderEmail({
          reminderType: 'final_reminder',
          paymentType: 'rent',
          user,
          itemName: 'rent',
          amount: rent.rent_amount || 0,
          dueDate: rent.next_rent_due_date,
          graceEndDate: new Date(graceEndMillis),
          frequency: rent.billing_frequency || 'annually',
        });
        
        await sendPushNotification(
          residentId, 
          estateId, 
          'Payment Access Restriction Notice', 
          'Your rent payment grace period expires in less than 24 hours. Please pay to avoid access restriction.'
        );

        await logRef.set({ rentFinalReminderKey: finalKey, rentFinalSentAt: now }, { merge: true });
        sentFinal++;
      } 
      // 2. Otherwise, check standard frequency
      else {
        const frequencyDays = await getGraceReminderFrequency(estateId);
        const lastSentAtMillis = logData.rentGraceCycleKey === cycleKey && logData.rentGraceSentAt ? toMillis(logData.rentGraceSentAt) : 0;
        
        if (nowMillis - lastSentAtMillis >= frequencyDays * 24 * 3600000) {
          const user = await getResidentUser(residentId, estateId);
          if (!user || !user.email) {
            skipped++;
            continue;
          }

          await sendReminderEmail({
            reminderType: 'grace_period',
            paymentType: 'rent',
            user,
            itemName: 'rent',
            amount: rent.rent_amount || 0,
            dueDate: rent.next_rent_due_date,
            graceEndDate: new Date(graceEndMillis),
            frequency: rent.billing_frequency || 'annually',
          });

          await sendPushNotification(
            residentId, 
            estateId, 
            'Rent Payment Reminder', 
            'This is a friendly reminder that your rent payment is currently in its grace period.'
          );

          await logRef.set({ rentGraceCycleKey: cycleKey, rentGraceSentAt: now }, { merge: true });
          sentGrace++;
        } else {
          skipped++;
        }
      }
    } catch (err) {
      console.error(`[RENT] Error processing ${residentId}:`, err.message);
    }
  }
  console.log(`[RENT] Check done — Grace: ${sentGrace}, Final: ${sentFinal}, Skipped: ${skipped}`);
  return { sentGrace, sentFinal, skipped };
}

// ─── Section 3: Bills ────────────────────────────────────────────────────────

async function getTargetUsersForBill(bill) {
  if (!(await isAutomatedEstate(bill.estate_id))) return [];

  const userMap = new Map();

  const rootSnap = await db().collection('users').where('estate_id', '==', bill.estate_id).get();
  rootSnap.docs.forEach((d) => userMap.set(d.id, { id: d.id, ...d.data() }));

  const estateSnap = await db().collection('estates').doc(bill.estate_id).collection('users').get();
  estateSnap.docs.forEach((d) => {
    if (!userMap.has(d.id)) {
      userMap.set(d.id, { id: d.id, ...d.data() });
    } else {
      userMap.set(d.id, { ...d.data(), ...userMap.get(d.id) });
    }
  });

  let users = Array.from(userMap.values());

  // Exclude deactivated
  users = users.filter((u) => u.deactivated !== true && u.is_deactivated !== true && u.isDeactivated !== true);

  // Principals only
  users = users.filter((u) => process.env.DEBUG || !u.principal_resident_id);

  // Haven't paid
  const paidIds = bill.paid_by_resident_ids || [];
  users = users.filter((u) => !paidIds.includes(u.id));

  // Targeted
  const targetType = bill.target_type;
  if (targetType === 'specific') {
    const targetIds = bill.target_resident_ids || [];
    users = users.filter((u) => targetIds.includes(u.id));
  } else if (targetType === 'street') {
    const targetStreets = bill.target_streets || [];
    users = users.filter((u) => {
      const street = u.block_or_street_name || u.street_name || u.streetName;
      return street && targetStreets.includes(street);
    });
  }

  // Handle join-date logic
  const billCreatedMillis = toMillis(bill.created_at);
  if (targetType !== 'specific') {
    users = users.filter((u) => {
      const joinMillis = toMillis(u.created_at) || toMillis(u.joined_at) || 0;
      return !(joinMillis > 0 && billCreatedMillis < joinMillis - 60000);
    });
  }

  return users;
}

export async function checkBillsGracePeriodEntries() {
  const now = new Date();
  const nowMillis = now.getTime();
  console.log('[BILLS] Starting bills check...');

  const snap = await db()
    .collectionGroup('one_time_bills')
    .where('can_cause_restriction', '==', true)
    .get();

  if (snap.empty) {
    console.log('[BILLS] No restricting bills found.');
    return { sentGrace: 0, sentFinal: 0, skipped: 0 };
  }

  let sentGrace = 0, sentFinal = 0, skipped = 0;

  for (const doc of snap.docs) {
    const bill = doc.data();
    const billId = doc.id;
    const estateId = bill.estate_id;

    if (bill.expiry_date && toMillis(bill.expiry_date) < nowMillis) continue;

    const baseMillis = toMillis(bill.due_date) || toMillis(bill.created_at);
    const graceDays = bill.grace_period_days || 0;
    const graceEndMillis = baseMillis + graceDays * 86400000;

    const isPastDue = nowMillis > baseMillis;
    const isInGrace = isPastDue && nowMillis <= graceEndMillis;

    if (!isInGrace) {
      skipped++;
      continue;
    }

    const timeRemainingMillis = graceEndMillis - nowMillis;
    const isFinal24h = timeRemainingMillis <= 24 * 3600000;

    const graceKey = `bill_grace_${billId}`;
    const finalKey = `bill_final_${billId}`;

    try {
      const usersToEmail = await getTargetUsersForBill(bill);
      const frequencyDays = await getGraceReminderFrequency(estateId);

      for (const user of usersToEmail) {
        if (!user.email) {
          skipped++;
          continue;
        }

        const logRef = db().collection('payment_email_logs').doc(user.id);
        const logData = (await logRef.get()).data() ?? {};

        // 1. Check final 24h guarantee
        if (isFinal24h) {
          if (logData[finalKey] === true) {
            skipped++;
            continue;
          }

          await sendReminderEmail({
            reminderType: 'final_reminder',
            paymentType: 'bill',
            user,
            itemName: `bill: ${bill.title}`,
            amount: bill.amount ?? 0,
            dueDate: bill.due_date ?? bill.created_at,
            graceEndDate: new Date(graceEndMillis),
          });

          await sendPushNotification(
            user.id, 
            estateId, 
            'Payment Access Restriction Notice', 
            `Your grace period for bill '${bill.title}' expires in less than 24 hours. Please pay to avoid access restriction.`
          );

          await logRef.set({ [finalKey]: true, [`${finalKey}_at`]: now }, { merge: true });
          sentFinal++;
        } 
        // 2. Check standard frequency
        else {
          const lastSentAtMillis = logData[graceKey] && logData[`${graceKey}_at`] ? toMillis(logData[`${graceKey}_at`]) : 0;
          
          if (nowMillis - lastSentAtMillis >= frequencyDays * 24 * 3600000) {
            await sendReminderEmail({
              reminderType: 'grace_period',
              paymentType: 'bill',
              user,
              itemName: `bill: ${bill.title}`,
              amount: bill.amount ?? 0,
              dueDate: bill.due_date ?? bill.created_at,
              graceEndDate: new Date(graceEndMillis),
            });

            await sendPushNotification(
              user.id, 
              estateId, 
              'Bill Payment Reminder', 
              `This is a friendly reminder that your bill '${bill.title}' is currently in its grace period.`
            );

            await logRef.set({ [graceKey]: true, [`${graceKey}_at`]: now }, { merge: true });
            sentGrace++;
          } else {
            skipped++;
          }
        }
      }
    } catch (err) {
      console.error(`[BILLS] Error processing bill ${billId}:`, err.message);
    }
  }

  console.log(`[BILLS] Check done — Grace: ${sentGrace}, Final: ${sentFinal}, Skipped: ${skipped}`);
  return { sentGrace, sentFinal, skipped };
}

// ─── Section 4: Status Updates ───────────────────────────────────────────────

export async function updateBillingStatuses() {
  console.log('[STATUS] Starting billing status updates...');
  const nowMillis = Date.now();
  
  // We need to check 'active' and 'grace'
  const statusesToCheck = ['active', 'grace'];
  let updatedCount = 0;

  for (const statusVal of statusesToCheck) {
    const snap = await db()
      .collectionGroup('resident_billing')
      .where('status', '==', statusVal)
      .get();
      
    if (snap.empty) continue;

    for (const doc of snap.docs) {
      const data = doc.data();
      const estateId = data.estate_id;
      if (!estateId || !(await isAutomatedEstate(estateId))) continue;
      
      const billingType = data.billing_type;
      
      // Determine due date field based on billing_type
      let nextDueTs = null;
      if (billingType === 'rent') {
        nextDueTs = data.next_rent_due_date;
      } else {
        nextDueTs = data.next_due_date;
      }
      
      if (!nextDueTs) continue;
      const dueMillis = toMillis(nextDueTs);
      
      const graceDays = data.grace_period_days || 0;
      const graceEndMillis = dueMillis + graceDays * 86400000;
      
      let newStatus = statusVal;
      
      if (nowMillis > graceEndMillis) {
        newStatus = 'restricted';
      } else if (nowMillis > dueMillis) {
        newStatus = 'grace';
      }
      
      if (newStatus !== statusVal) {
        await doc.ref.update({ status: newStatus });
        updatedCount++;
      }
    }
  }
  
  console.log(`[STATUS] Check done — Updated ${updatedCount} bills.`);
  return { updatedCount };
}

// ─── Cloud Function Scheduled Triggers ───────────────────────────────────────

/**
 * Hourly Cron — Checks for grace periods and final deadlines
 * Runs at minute 0 of every hour in Africa/Lagos (WAT) timezone.
 */
export const hourlyPaymentReminderCron = pubsub
  .schedule('0 * * * *')
  .timeZone('Africa/Lagos')
  .onRun(async (context) => {
    console.log('[CRON] ⏰ Hourly payment reminder check started...');
    
    // Clear in-memory caches so we pull fresh SLA configs every hour 
    // while still saving thousands of reads during the loops.
    _estateAutoCache.clear();
    if (typeof _graceFreqCache !== 'undefined') _graceFreqCache.clear();

    try {
      await updateBillingStatuses();
      await checkDuesGracePeriodEntries();
      await checkRentGracePeriodEntries();
      await checkBillsGracePeriodEntries();
    } catch (err) {
      console.error('[CRON] Hourly check failed:', err);
    }
  });

/**
 * Daily 9 AM WAT Cron
 * Retained temporarily to prevent function deletion mismatch, 
 * but logic is now fully handled in the hourly check.
 */
export const dailyPaymentReminderCron = pubsub
  .schedule('0 9 * * *')
  .timeZone('Africa/Lagos')
  .onRun(async (context) => {
    console.log('[CRON] ⏰ Daily 9 AM final deadline check (now handled via hourly cron)...');
    return null;
  });

/**
 * testPaymentReminders — Callable Cloud Function
 * Allows admins / developers to manually trigger payment reminder checks.
 */
export const testPaymentReminders = runWith({
  timeoutSeconds: 300,
  memory: '512MB',
}).https.onCall(async (data, context) => {
  const mode = data?.mode || 'all';
  console.log(`[TEST] Manual payment reminder trigger: mode=${mode}`);

  const results = {};
  if (mode === 'grace' || mode === 'final' || mode === 'all') {
    results.dues = await checkDuesGracePeriodEntries();
    results.rent = await checkRentGracePeriodEntries();
    results.bills = await checkBillsGracePeriodEntries();
  }

  return { success: true, results };
});
