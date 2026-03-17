import { getFirestore } from 'firebase-admin/firestore';
import { computePaymentRestriction, computeRentRestriction } from './payments_helper.js';

const db = () => getFirestore();

async function isCardEligible(cardRequest, requestId) {

  // ── 1. Basic card state ──
  if (cardRequest.status !== 'issued')
    return { eligible: false, reason: 'not_issued' };
  if (!cardRequest.nfc_uid)
    return { eligible: false, reason: 'no_nfc_uid' };
  if (cardRequest.is_blacklisted)
    return { eligible: false, reason: 'blacklisted' };

  const blockReasons = cardRequest.block_reasons ?? {};
  if (Object.keys(blockReasons).length > 0)
    return { eligible: false, reason: 'blocked' };

  const principalId = cardRequest.principal_resident_id;
  const estateId = cardRequest.estate_id;

  // ── 2. Dues payment status ──
  const paymentDoc = await db()
    .collection('resident_payments')
    .doc(principalId)
    .get();

  if (paymentDoc.exists) {
    const status = computePaymentRestriction(paymentDoc.data());
    if (status === 'restricted')
      return { eligible: false, reason: 'dues_restricted' };
  }

  // ── 3. Bills that can cause restriction ──
  const now = Date.now();
  const billsSnap = await db()
    .collection('bills')
    .where('estate_id', '==', estateId)
    .where('can_cause_restriction', '==', true)
    .get();

  for (const billDoc of billsSnap.docs) {
    const bill = billDoc.data();

    if (bill.expiry_date && bill.expiry_date.toMillis() < now) continue;

    const paidBy = bill.paid_by_resident_ids ?? [];
    if (paidBy.includes(principalId)) continue;

    const isTargeted =
      bill.target_type === 'all' ||
      (bill.target_type === 'specific' &&
        (bill.target_resident_ids ?? []).includes(principalId));

    if (!isTargeted) continue;

    const graceDays = bill.grace_period_days ?? 0;
    const createdAt = bill.created_at.toMillis();
    const restrictionDate = createdAt + graceDays * 86_400_000;

    if (now >= restrictionDate)
      return { eligible: false, reason: `bill_restricted_${billDoc.id}` };
  }

  // ── 4. Rent (tenants only) ──
  const rentDoc = await db()
    .collection('resident_rent')
    .doc(principalId)
    .get();

  if (rentDoc.exists) {
    const status = computeRentRestriction(rentDoc.data());
    if (status === 'restricted')
      return { eligible: false, reason: 'rent_restricted' };
  }

  // ── 5. Unit membership checks ──
  const targetType = cardRequest.target_type;
  const targetId = cardRequest.target_id;

  if (targetType === 'member') {
    const principalDoc = await db().collection('users').doc(principalId).get();
    if (!principalDoc.exists)
      return { eligible: false, reason: 'principal_not_found' };

    const unitMembers = principalDoc.data().unit_members ?? [];
    if (!unitMembers.includes(targetId))
      return { eligible: false, reason: 'member_not_in_unit' };
  }

  if (targetType === 'dependent') {
    const depDoc = await db().collection('dependents').doc(targetId).get();
    if (!depDoc.exists)
      return { eligible: false, reason: 'dependent_not_found' };
    if (depDoc.data().is_restricted)
      return { eligible: false, reason: 'dependent_restricted' };
  }

  return { eligible: true };
}

export { isCardEligible };