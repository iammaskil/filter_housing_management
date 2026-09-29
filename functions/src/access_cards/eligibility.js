import { getFirestore } from 'firebase-admin/firestore';
import { computePaymentRestriction, computeRentRestriction } from './payments_helper.js';
import { P } from '../paths.js';

const db = () => getFirestore();

async function isCardEligible(cardRequest, requestId, cache = {}) {
  // Initialize cache maps if they don't exist
  cache.payments = cache.payments || {};
  cache.rent = cache.rent || {};
  cache.users = cache.users || {};
  cache.dependents = cache.dependents || {};
  cache.estateBills = cache.estateBills || {};
  cache.estates = cache.estates || {};   // mode cache: estateId → is_automated_payments

  // Helper to fetch a document once per run
  const getDocCached = async (collectionPath, id, cacheMap) => {
    if (cacheMap[id] !== undefined) return cacheMap[id];
    const doc = await db().collection(collectionPath).doc(id).get();
    cacheMap[id] = doc;
    return doc;
  };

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
  const paymentDoc = await getDocCached(P.residentBilling(estateId), `${principalId}_dues`, cache.payments);

  if (paymentDoc.exists) {
    // Resolve estate payment mode (cached per run to avoid redundant reads)
    if (cache.estates[estateId] === undefined) {
      const eDoc = await db().collection('estates').doc(estateId).get();
      cache.estates[estateId] = eDoc.exists
        ? (eDoc.data().is_automated_payments ?? true)
        : true;
    }
    const isAutomated = cache.estates[estateId];

    let duesStatus;
    if (!isAutomated) {
      // Manual estate: read explicit status field only — no time-based logic.
      // The estate manager controls access via direct status writes.
      duesStatus = paymentDoc.data().status === 'restricted' ? 'restricted' : 'active';
    } else {
      duesStatus = computePaymentRestriction(paymentDoc.data());
    }
    if (duesStatus === 'restricted')
      return { eligible: false, reason: 'dues_restricted' };
  }

  // ── 3. Bills that can cause restriction ──
  try {
    const now = Date.now();
    let estateBillsDocs = cache.estateBills[estateId];
    if (estateBillsDocs === undefined) {
      const billsSnap = await db()
        .collection(P.oneTimeBills(estateId))
        .where('can_cause_restriction', '==', true)
        .get();
      estateBillsDocs = billsSnap.docs;
      cache.estateBills[estateId] = estateBillsDocs;
    }

    // ── Fetch principal's join date for pre-join bill filtering ──
    let principalJoinMillis = 0; // default: allow all bills
    let principalStreet = null;

    const needsPrincipalDoc =
      estateBillsDocs.some((d) => d.data().target_type === 'street') ||
      estateBillsDocs.length > 0; // always need it now for join date

    if (needsPrincipalDoc) {
      const principalDoc = await getDocCached(P.users(estateId), principalId, cache.users);

      if (principalDoc.exists) {
        const principalData = principalDoc.data();
        principalStreet = principalData.block_or_street_name ?? null;

        // Use Firebase Auth creation time equivalent stored on the user doc,
        // or fall back to the resident_payments createdAt
        // You need a reliable join date field — use whichever you store
        const joinTimestamp =
          principalData.created_at ??     // adjust to your actual field name
          principalData.joined_at ??
          null;

        if (joinTimestamp) {
          // Subtract 1 minute safety margin (same as Flutter side)
          principalJoinMillis = joinTimestamp.toMillis() - 60_000;
        }
      }
    }

    for (const billDoc of estateBillsDocs) {
      const bill = billDoc.data();

      // Skip expired bills
      if (bill.expiry_date && bill.expiry_date.toMillis() < now) continue;

      // ── Skip bills created before the principal joined ──
      // Exception: bills specifically targeting this principal by ID
      const billCreatedMillis = bill.created_at?.toMillis?.() ?? 0;
      if (
        principalJoinMillis > 0 &&
        billCreatedMillis < principalJoinMillis &&
        !(
          bill.target_type === 'specific' &&
          (bill.target_resident_ids ?? []).includes(principalId)
        )
      ) {
        continue;
      }

      // Skip if principal already paid
      const paidBy = bill.paid_by_resident_ids ?? [];
      if (paidBy.includes(principalId)) continue;

      // Check if this bill targets the principal
      let isTargeted = false;
      if (bill.target_type === 'all') {
        isTargeted = true;
      } else if (bill.target_type === 'specific') {
        isTargeted = (bill.target_resident_ids ?? []).includes(principalId);
      } else if (bill.target_type === 'street') {
        isTargeted =
          principalStreet != null &&
          (bill.target_streets ?? []).includes(principalStreet);
      }

      if (!isTargeted) continue;

      // Restriction window
      const graceDays = bill.grace_period_days ?? 0;
      const baseMillis =
        bill.due_date?.toMillis?.() ??
        bill.created_at?.toMillis?.() ??
        now;
      const restrictionDate = baseMillis + graceDays * 86_400_000;

      if (now >= restrictionDate)
        return { eligible: false, reason: `bill_restricted_${billDoc.id}` };
    }
  } catch (err) {
    console.error('Bill eligibility check failed:', err);
  }

  // ── 4. Rent (tenants only) ──
  const rentDoc = await getDocCached(P.residentBilling(estateId), `${principalId}_rent`, cache.rent);

  if (rentDoc.exists) {
    const status = computeRentRestriction(rentDoc.data());
    if (status === 'restricted')
      return { eligible: false, reason: 'rent_restricted' };
  }

  // ── 5. Unit membership checks ──
  const targetType = cardRequest.target_type;
  const targetId = cardRequest.target_id;

  if (targetType === 'member') {
    const principalDoc = await getDocCached(P.users(estateId), principalId, cache.users);
    if (!principalDoc.exists)
      return { eligible: false, reason: 'principal_not_found' };

    const unitMembers = principalDoc.data().unit_members ?? [];
    if (!unitMembers.includes(targetId))
      return { eligible: false, reason: 'member_not_in_unit' };
  }

  if (targetType === 'dependent') {
    const depDoc = await getDocCached(P.dependents(estateId), targetId, cache.dependents);
    if (!depDoc.exists)
      return { eligible: false, reason: 'dependent_not_found' };
    const dep = depDoc.data();

    if (dep.is_restricted)
      return { eligible: false, reason: 'dependent_restricted' };

    // ── Access schedule check ──
    if (dep.schedule_enabled && dep.start_time && dep.end_time) {
      const now = new Date();

      // Convert to UTC+1 (West Africa Time)
      const offsetMs = 1 * 60 * 60 * 1000;
      const localNow = new Date(now.getTime() + offsetMs);

      // Day-of-week check (0 = Sun … 6 = Sat)
      const allowedDays = dep.allowed_days ?? [];
      if (allowedDays.length > 0 && !allowedDays.includes(localNow.getUTCDay())) {
        console.log(`Dependent ${targetId} is not allowed on day ${localNow.getUTCDay()}`);
        return { eligible: false, reason: 'schedule_day_restricted' };
      }

      // Time-window check
      const toMins = (hhmm) => {
        const [h, m] = hhmm.split(':').map(Number);
        return h * 60 + m;
      };
      const nowMins = localNow.getUTCHours() * 60 + localNow.getUTCMinutes();
      if (nowMins < toMins(dep.start_time) || nowMins > toMins(dep.end_time))
        return { eligible: false, reason: 'schedule_time_restricted' };
    }
  }

  return { eligible: true };
}

export { isCardEligible };