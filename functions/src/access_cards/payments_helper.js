// payment_helpers.js  ← rename if needed, but keep .js
// import { firestore } from 'firebase-admin';  // if needed, otherwise remove

export function computePaymentRestriction(payment) {
  if (payment.status === 'restricted') return 'restricted';
  if (payment.status === 'suspended') return 'suspended';

  const now = Date.now();
  const nextDueDate = payment.next_due_date?.toMillis?.() ?? 0;

  if (now > nextDueDate) {
    const gracePeriodDays = payment.grace_period_days ?? 0;
    const graceEnds = nextDueDate + gracePeriodDays * 86_400_000;
    if (now > graceEnds) return 'restricted';
    return 'grace';
  }

  return payment.status ?? 'active';
}

export function computeRentRestriction(rent) {
  if (rent.status === 'restricted') return 'restricted';
  if (rent.status === 'suspended') return 'suspended';

  const now = Date.now();
  const nextRentDueDate = rent.next_rent_due_date?.toMillis?.() ?? 0;

  if (now > nextRentDueDate) {
    const graceDays = rent.grace_period_days ?? 0;
    const graceEnds = nextRentDueDate + graceDays * 86_400_000;
    if (now > graceEnds) return 'restricted'; // instant, no status-field guard
    return 'grace';
  }

  return 'active';
}