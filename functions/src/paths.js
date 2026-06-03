/**
 * Centralised Firestore path helper for Cloud Functions.
 *
 * Global collections:
 *   /estates          — estate root documents
 *   /users            — lightweight login mirror
 *   /active_cards     — NFC allowlist (global, scanner reads)
 *   /ads
 *
 * Estate-scoped paths live under /estates/{estateId}/.
 */
const P = {
  // ── Estate-scoped paths ───────────────────────────────────────────────────

  users:             (eId) => `estates/${eId}/users`,
  user:              (eId, uid) => `estates/${eId}/users/${uid}`,

  security:          (eId) => `estates/${eId}/security`,
  guard:             (eId, uid) => `estates/${eId}/security/${uid}`,

  tokens:            (eId) => `estates/${eId}/tokens`,
  token:             (eId, uid) => `estates/${eId}/tokens/${uid}`,

  dependents:        (eId) => `estates/${eId}/dependents`,
  dependent:         (eId, depId) => `estates/${eId}/dependents/${depId}`,

  cardRequests:      (eId) => `estates/${eId}/card_requests`,
  cardRequest:       (eId, rId) => `estates/${eId}/card_requests/${rId}`,

  cardInventory:     (eId) => `estates/${eId}/card_inventory`,
  cardWaitlist:      (eId) => `estates/${eId}/card_waitlist`,

  residentPayments:  (eId) => `estates/${eId}/resident_payments`,
  residentPayment:   (eId, rId) => `estates/${eId}/resident_payments/${rId}`,

  residentRent:      (eId) => `estates/${eId}/resident_rent`,

  oneTimeBills:      (eId) => `estates/${eId}/one_time_bills`,

  patrols:           (eId) => `estates/${eId}/patrols`,
  patrol:            (eId, pId) => `estates/${eId}/patrols/${pId}`,

  patrolSchedules:   (eId) => `estates/${eId}/patrol_schedules`,

  patrolZones:       (eId) => `estates/${eId}/patrol_zones`,
  patrolZone:        (eId, zId) => `estates/${eId}/patrol_zones/${zId}`,

  beacons:           (eId) => `estates/${eId}/beacons`,

  panics:            (eId) => `estates/${eId}/panics`,

  notifications:     (eId) => `estates/${eId}/notifications`,

  deletedResidents:  (eId) => `estates/${eId}/deleted_residents`,

  // ── Payment paths ─────────────────────────────────────────────────────────────────────
  // Global audit trail (one doc per Paystack reference)
  payments:            () => `payments`,
  payment:             (ref) => `payments/${ref}`,

  // Per-estate transaction log
  paymentTransactions: (eId) => `estates/${eId}/payment_transactions`,
  paymentTransaction:  (eId, txId) => `estates/${eId}/payment_transactions/${txId}`,

  // Housing plans
  housingPlans:        (eId) => `estates/${eId}/housing_plans`,
  housingPlan:         (eId, pId) => `estates/${eId}/housing_plans/${pId}`,

  // Per-estate payment configuration (legacy / fallback config doc)
  paymentConfig:       (eId) => `estates/${eId}/payment_config`,
};

export { P };
