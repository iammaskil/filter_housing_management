/**
 * payment_reminders.js — Firebase Cloud Functions for Payment Reminders
 *
 * Replaces the standalone Render cron service.
 * Schedules:
 *   1. hourlyPaymentReminderCron: Every hour (0 * * * * WAT) -> grace period entries & bills
 *   2. dailyPaymentReminderCron: Daily at 9:00 AM WAT (0 9 * * * WAT) -> final 48h deadlines
 *   3. testPaymentReminders: HTTPS Callable for on-demand testing & diagnostic checks
 */

import { pubsub, https as httpsv1, runWith } from 'firebase-functions/v1';
import { getFirestore } from 'firebase-admin/firestore';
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
 * Cached in-process to avoid duplicate reads during a single execution.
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

// ─── Section 1: Dues ─────────────────────────────────────────────────────────

export async function checkDuesGracePeriodEntries() {
  console.log('[DUES] Starting grace period entry check...');

  const snap = await db()
    .collectionGroup('resident_payments')
    .where('status', '==', 'grace')
    .get();

  if (snap.empty) {
    console.log('[DUES] No residents currently in grace period.');
    return { sent: 0, skipped: 0 };
  }

  let sent = 0,
    skipped = 0;
  for (const doc of snap.docs) {
    const payment = doc.data();
    const residentId = payment.resident_id || doc.id;
    const estateId = payment.estate_id;
    if (!estateId) {
      skipped++;
      continue;
    }

    if (!(await isAutomatedEstate(estateId))) {
      skipped++;
      continue;
    }

    const cycleKey = `dues_${toMillis(payment.next_due_date)}`;

    try {
      const logRef = db().collection('payment_email_logs').doc(residentId);
      const logSnap = await logRef.get();
      if ((logSnap.data() ?? {}).graceSentCycleKey === cycleKey) {
        skipped++;
        continue;
      }

      const user = await getResidentUser(residentId, estateId);
      if (!user || !user.email) {
        skipped++;
        continue;
      }

      // Fetch Dues Info
      let duesAmount = payment.dues_amount;
      let frequency = payment.billing_frequency;

      const planId = payment.housing_plan_id || user.housing_plan_id;
      if ((!duesAmount || !frequency) && planId) {
        const planSnap = await db()
          .collection('estates')
          .doc(estateId)
          .collection('housing_plans')
          .doc(planId)
          .get();
        if (planSnap.exists) {
          const plan = planSnap.data();
          duesAmount = duesAmount || plan.dues_amount;
          frequency = frequency || plan.dues_frequency;
        }
      }

      if (!duesAmount || !frequency) {
        const configSnap = await db()
          .collection('estates')
          .doc(estateId)
          .collection('payment_config')
          .doc(estateId)
          .get();
        const config = configSnap.exists ? configSnap.data() : null;
        duesAmount = duesAmount || config?.dues_amount || 0;
        frequency = frequency || config?.billing_frequency || 'monthly';
      }

      const credit = payment.prorata_credit_remaining || 0;
      const netAmount = Math.max(0, duesAmount - credit);

      await sendReminderEmail({
        reminderType: 'grace_period',
        paymentType: 'dues',
        user,
        itemName: 'estate dues',
        amount: netAmount,
        dueDate: payment.next_due_date,
        graceEndDate: payment.grace_end_date,
        frequency: frequency,
      });

      await logRef.set(
        { graceSentCycleKey: cycleKey, graceSentAt: new Date() },
        { merge: true }
      );
      sent++;
    } catch (err) {
      console.error(`[DUES] Error processing ${residentId}:`, err.message);
    }
  }
  console.log(`[DUES] Grace check done — sent: ${sent}, skipped: ${skipped}`);
  return { sent, skipped };
}

export async function checkDuesFinalDeadlines() {
  const now = new Date();
  const in48Hours = new Date(now.getTime() + 48 * 3600000);
  console.log('[DUES] Starting final deadline check...');

  const snap = await db()
    .collectionGroup('resident_payments')
    .where('status', '==', 'grace')
    .get();

  if (snap.empty) {
    console.log('[DUES] No residents in grace period.');
    return { sent: 0, skipped: 0 };
  }

  let sent = 0,
    skipped = 0;
  for (const doc of snap.docs) {
    const payment = doc.data();
    const residentId = payment.resident_id || doc.id;
    const estateId = payment.estate_id;
    if (!estateId) {
      skipped++;
      continue;
    }

    if (!(await isAutomatedEstate(estateId))) {
      skipped++;
      continue;
    }

    const graceEndMillis = toMillis(payment.grace_end_date);
    if (
      !graceEndMillis ||
      graceEndMillis > in48Hours.getTime() ||
      graceEndMillis <= now.getTime()
    ) {
      skipped++;
      continue;
    }

    const finalKey = `dues_final_${graceEndMillis}`;
    try {
      const logRef = db().collection('payment_email_logs').doc(residentId);
      if (((await logRef.get()).data() ?? {}).finalReminderKey === finalKey) {
        skipped++;
        continue;
      }

      const user = await getResidentUser(residentId, estateId);
      if (!user || !user.email) {
        skipped++;
        continue;
      }

      let duesAmount = payment.dues_amount;
      let frequency = payment.billing_frequency;

      const planId = payment.housing_plan_id || user.housing_plan_id;
      if ((!duesAmount || !frequency) && planId) {
        const planSnap = await db()
          .collection('estates')
          .doc(estateId)
          .collection('housing_plans')
          .doc(planId)
          .get();
        if (planSnap.exists) {
          const plan = planSnap.data();
          duesAmount = duesAmount || plan.dues_amount;
          frequency = frequency || plan.dues_frequency;
        }
      }

      if (!duesAmount || !frequency) {
        const configSnap = await db()
          .collection('estates')
          .doc(estateId)
          .collection('payment_config')
          .doc(estateId)
          .get();
        const config = configSnap.exists ? configSnap.data() : null;
        duesAmount = duesAmount || config?.dues_amount || 0;
        frequency = frequency || config?.billing_frequency || 'monthly';
      }

      const credit = payment.prorata_credit_remaining || 0;
      const netAmount = Math.max(0, duesAmount - credit);

      await sendReminderEmail({
        reminderType: 'final_reminder',
        paymentType: 'dues',
        user,
        itemName: 'estate dues',
        amount: netAmount,
        dueDate: payment.next_due_date,
        graceEndDate: payment.grace_end_date,
        frequency: frequency,
      });

      await logRef.set(
        { finalReminderKey: finalKey, finalReminderSentAt: new Date() },
        { merge: true }
      );
      sent++;
    } catch (err) {
      console.error(`[DUES] Final error for ${residentId}:`, err.message);
    }
  }
  console.log(`[DUES] Final check done — sent: ${sent}, skipped: ${skipped}`);
  return { sent, skipped };
}

// ─── Section 2: Rent ─────────────────────────────────────────────────────────

export async function checkRentGracePeriodEntries() {
  console.log('[RENT] Starting grace period entry check...');

  const snap = await db()
    .collectionGroup('resident_rent')
    .where('status', '==', 'grace')
    .get();

  if (snap.empty) {
    console.log('[RENT] No residents currently in grace period.');
    return { sent: 0, skipped: 0 };
  }

  let sent = 0,
    skipped = 0;
  for (const doc of snap.docs) {
    const rent = doc.data();
    const residentId = rent.resident_id || doc.id;
    const estateId = rent.estate_id;
    if (!estateId) {
      skipped++;
      continue;
    }

    if (!(await isAutomatedEstate(estateId))) {
      skipped++;
      continue;
    }

    const graceDays = rent.grace_period_days || 0;
    const graceEndMillis =
      toMillis(rent.next_rent_due_date) + graceDays * 86400000;
    const cycleKey = `rent_${toMillis(rent.next_rent_due_date)}`;

    try {
      const logRef = db().collection('payment_email_logs').doc(residentId);
      if (((await logRef.get()).data() ?? {}).rentGraceCycleKey === cycleKey) {
        skipped++;
        continue;
      }

      const user = await getResidentUser(residentId, estateId);
      if (!user || !user.email) {
        skipped++;
        continue;
      }

      const credit = rent.prorata_credit_remaining || 0;
      const netAmount = Math.max(0, (rent.rent_amount ?? 0) - credit);

      await sendReminderEmail({
        reminderType: 'grace_period',
        paymentType: 'rent',
        user,
        itemName: 'rent',
        amount: netAmount,
        dueDate: rent.next_rent_due_date,
        graceEndDate: new Date(graceEndMillis),
        frequency: rent.billing_frequency ?? 'annually',
      });

      await logRef.set(
        { rentGraceCycleKey: cycleKey, rentGraceSentAt: new Date() },
        { merge: true }
      );
      sent++;
    } catch (err) {
      console.error(`[RENT] Error processing ${residentId}:`, err.message);
    }
  }
  console.log(`[RENT] Grace check done — sent: ${sent}, skipped: ${skipped}`);
  return { sent, skipped };
}

export async function checkRentFinalDeadlines() {
  const now = new Date();
  const in48Hours = new Date(now.getTime() + 48 * 3600000);
  console.log('[RENT] Starting final deadline check...');

  const snap = await db()
    .collectionGroup('resident_rent')
    .where('status', '==', 'grace')
    .get();

  if (snap.empty) {
    console.log('[RENT] No residents in grace period.');
    return { sent: 0, skipped: 0 };
  }

  let sent = 0,
    skipped = 0;
  for (const doc of snap.docs) {
    const rent = doc.data();
    const residentId = rent.resident_id || doc.id;
    const estateId = rent.estate_id;
    if (!estateId) {
      skipped++;
      continue;
    }

    if (!(await isAutomatedEstate(estateId))) {
      skipped++;
      continue;
    }

    const graceDays = rent.grace_period_days || 0;
    const graceEndMillis =
      toMillis(rent.next_rent_due_date) + graceDays * 86400000;

    if (
      !graceEndMillis ||
      graceEndMillis > in48Hours.getTime() ||
      graceEndMillis <= now.getTime()
    ) {
      skipped++;
      continue;
    }

    const finalKey = `rent_final_${graceEndMillis}`;
    try {
      const logRef = db().collection('payment_email_logs').doc(residentId);
      if (
        ((await logRef.get()).data() ?? {}).rentFinalReminderKey === finalKey
      ) {
        skipped++;
        continue;
      }

      const user = await getResidentUser(residentId, estateId);
      if (!user || !user.email) {
        skipped++;
        continue;
      }

      const credit = rent.prorata_credit_remaining || 0;
      const netAmount = Math.max(0, (rent.rent_amount ?? 0) - credit);

      await sendReminderEmail({
        reminderType: 'final_reminder',
        paymentType: 'rent',
        user,
        itemName: 'rent',
        amount: netAmount,
        dueDate: rent.next_rent_due_date,
        graceEndDate: new Date(graceEndMillis),
        frequency: rent.billing_frequency ?? 'annually',
      });

      await logRef.set(
        { rentFinalReminderKey: finalKey, rentFinalSentAt: new Date() },
        { merge: true }
      );
      sent++;
    } catch (err) {
      console.error(`[RENT] Final error for ${residentId}:`, err.message);
    }
  }
  console.log(`[RENT] Final check done — sent: ${sent}, skipped: ${skipped}`);
  return { sent, skipped };
}

// ─── Section 3: Bills ────────────────────────────────────────────────────────

async function getTargetUsersForBill(bill) {
  if (!(await isAutomatedEstate(bill.estate_id))) return [];

  const userMap = new Map();

  // 1. Check root /users collection where estate_id == bill.estate_id
  const rootSnap = await db()
    .collection('users')
    .where('estate_id', '==', bill.estate_id)
    .get();
  rootSnap.docs.forEach((d) => userMap.set(d.id, { id: d.id, ...d.data() }));

  // 2. Check estate subcollection /estates/{estate_id}/users
  const estateSnap = await db()
    .collection('estates')
    .doc(bill.estate_id)
    .collection('users')
    .get();
  estateSnap.docs.forEach((d) => {
    if (!userMap.has(d.id)) {
      userMap.set(d.id, { id: d.id, ...d.data() });
    } else {
      userMap.set(d.id, { ...d.data(), ...userMap.get(d.id) });
    }
  });

  let users = Array.from(userMap.values());

  // Exclude deactivated
  users = users.filter(
    (u) =>
      u.deactivated !== true &&
      u.is_deactivated !== true &&
      u.isDeactivated !== true
  );

  // Principals only (unless debug)
  users = users.filter((u) => process.env.DEBUG || !u.principal_resident_id);

  // Haven't paid
  const paidIds = bill.paid_by_resident_ids || [];
  users = users.filter((u) => !paidIds.includes(u.id));

  // Targeted by specific fields
  const targetType = bill.target_type;
  if (targetType === 'specific') {
    const targetIds = bill.target_resident_ids || [];
    users = users.filter((u) => targetIds.includes(u.id));
  } else if (targetType === 'street') {
    const targetStreets = bill.target_streets || [];
    users = users.filter((u) => {
      const street =
        u.block_or_street_name || u.street_name || u.streetName;
      return street && targetStreets.includes(street);
    });
  }

  // Handle join-date logic (exempt generic targets who joined after creation)
  const billCreatedMillis = toMillis(bill.created_at);
  if (targetType !== 'specific') {
    users = users.filter((u) => {
      const joinMillis =
        toMillis(u.created_at) || toMillis(u.joined_at) || 0;
      return !(joinMillis > 0 && billCreatedMillis < joinMillis - 60000);
    });
  }

  return users;
}

export async function checkBillsGracePeriodEntries() {
  const nowMillis = Date.now();
  console.log('[BILLS] Starting bills grace period entry check...');

  const snap = await db()
    .collectionGroup('one_time_bills')
    .where('can_cause_restriction', '==', true)
    .get();

  if (snap.empty) {
    console.log('[BILLS] No restricting bills found.');
    return { sent: 0, skipped: 0 };
  }

  let sent = 0,
    skipped = 0;
  for (const doc of snap.docs) {
    const bill = doc.data();
    const billId = doc.id;

    if (bill.expiry_date && toMillis(bill.expiry_date) < nowMillis) continue;

    const baseMillis = toMillis(bill.due_date) || toMillis(bill.created_at);
    const graceDays = bill.grace_period_days || 0;
    const graceEndMillis = baseMillis + graceDays * 86400000;

    if (nowMillis <= baseMillis || nowMillis > graceEndMillis) {
      skipped++;
      continue;
    }

    const logKey = `bill_grace_${billId}`;
    try {
      const usersToEmail = await getTargetUsersForBill(bill);
      for (const user of usersToEmail) {
        if (!user.email) {
          skipped++;
          continue;
        }

        const logRef = db().collection('payment_email_logs').doc(user.id);
        if (((await logRef.get()).data() ?? {})[logKey] === true) {
          skipped++;
          continue;
        }

        await sendReminderEmail({
          reminderType: 'grace_period',
          paymentType: 'bill',
          user,
          itemName: `bill: ${bill.title}`,
          amount: bill.amount ?? 0,
          dueDate: bill.due_date ?? bill.created_at,
          graceEndDate: new Date(graceEndMillis),
        });

        await logRef.set(
          { [logKey]: true, [`${logKey}_at`]: new Date() },
          { merge: true }
        );
        sent++;
      }
    } catch (err) {
      console.error(`[BILLS] Error processing bill ${billId}:`, err.message);
    }
  }
  console.log(
    `[BILLS] Grace entry check done — sent: ${sent}, skipped: ${skipped}`
  );
  return { sent, skipped };
}

export async function checkBillsDeadlines() {
  const nowMillis = Date.now();
  const in48HoursMillis = nowMillis + 48 * 3600000;
  console.log('[BILLS] Starting bills check...');

  const snap = await db()
    .collectionGroup('one_time_bills')
    .where('can_cause_restriction', '==', true)
    .get();

  if (snap.empty) {
    console.log('[BILLS] No restricting bills found.');
    return { graceSent: 0, finalSent: 0, skipped: 0 };
  }

  let graceSent = 0,
    finalSent = 0,
    skipped = 0;

  for (const doc of snap.docs) {
    const bill = doc.data();
    const billId = doc.id;

    if (bill.expiry_date && toMillis(bill.expiry_date) < nowMillis) continue;

    const baseMillis = toMillis(bill.due_date) || toMillis(bill.created_at);
    const graceDays = bill.grace_period_days || 0;
    const graceEndMillis = baseMillis + graceDays * 86400000;

    const isPastDue = nowMillis > baseMillis;
    const isInGrace = isPastDue && nowMillis <= graceEndMillis;
    const isNearingDeadline =
      isPastDue &&
      graceEndMillis > nowMillis &&
      graceEndMillis <= in48HoursMillis;

    if (!isInGrace && !isNearingDeadline) continue;

    const usersToEmail = await getTargetUsersForBill(bill);

    for (const user of usersToEmail) {
      if (!user.email) {
        skipped++;
        continue;
      }

      const logRef = db().collection('payment_email_logs').doc(user.id);
      const logData = (await logRef.get()).data() ?? {};

      const graceKey = `bill_grace_${billId}`;
      const finalKey = `bill_final_${billId}`;

      try {
        if (isInGrace && !isNearingDeadline && logData[graceKey] !== true) {
          await sendReminderEmail({
            reminderType: 'grace_period',
            paymentType: 'bill',
            user,
            itemName: `bill: ${bill.title}`,
            amount: bill.amount ?? 0,
            dueDate: bill.due_date ?? bill.created_at,
            graceEndDate: new Date(graceEndMillis),
          });
          await logRef.set(
            { [graceKey]: true, [`${graceKey}_at`]: new Date() },
            { merge: true }
          );
          graceSent++;
        } else if (isNearingDeadline && logData[finalKey] !== true) {
          await sendReminderEmail({
            reminderType: 'final_reminder',
            paymentType: 'bill',
            user,
            itemName: `bill: ${bill.title}`,
            amount: bill.amount ?? 0,
            dueDate: bill.due_date ?? bill.created_at,
            graceEndDate: new Date(graceEndMillis),
          });
          await logRef.set(
            { [finalKey]: true, [`${finalKey}_at`]: new Date() },
            { merge: true }
          );
          finalSent++;
        } else {
          skipped++;
        }
      } catch (err) {
        console.error(
          `[BILLS] Error messaging user ${user.id} for bill:`,
          err.message
        );
      }
    }
  }

  console.log(
    `[BILLS] Check done — graceSent: ${graceSent}, finalSent: ${finalSent}, skipped: ${skipped}`
  );
  return { graceSent, finalSent, skipped };
}

// ─── Cloud Function Scheduled Triggers ───────────────────────────────────────

/**
 * Hourly Cron — Checks for newly entering grace period
 * Runs at minute 0 of every hour in Africa/Lagos (WAT) timezone.
 */
export const hourlyPaymentReminderCron = pubsub
  .schedule('0 * * * *')
  .timeZone('Africa/Lagos')
  .onRun(async (context) => {
    console.log('[CRON] ⏰ Hourly payment reminder check started...');
    try {
      await checkDuesGracePeriodEntries();
      await checkRentGracePeriodEntries();
      await checkBillsDeadlines();
    } catch (err) {
      console.error('[CRON] Hourly check failed:', err);
    }
  });

/**
 * Daily 9 AM WAT Cron — Checks for final 48hr deadlines before card restriction
 * Runs at 09:00 AM every day in Africa/Lagos (WAT) timezone.
 */
export const dailyPaymentReminderCron = pubsub
  .schedule('0 9 * * *')
  .timeZone('Africa/Lagos')
  .onRun(async (context) => {
    console.log('[CRON] ⏰ Daily 9 AM final deadline check started...');
    try {
      await checkDuesFinalDeadlines();
      await checkRentFinalDeadlines();
    } catch (err) {
      console.error('[CRON] Daily final deadline check failed:', err);
    }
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
  if (mode === 'grace' || mode === 'all') {
    results.duesGrace = await checkDuesGracePeriodEntries();
    results.rentGrace = await checkRentGracePeriodEntries();
    results.billsGrace = await checkBillsGracePeriodEntries();
  }
  if (mode === 'final' || mode === 'all') {
    results.duesFinal = await checkDuesFinalDeadlines();
    results.rentFinal = await checkRentFinalDeadlines();
  }
  if (mode === 'bills' || mode === 'all') {
    results.bills = await checkBillsDeadlines();
  }

  return { success: true, results };
});
