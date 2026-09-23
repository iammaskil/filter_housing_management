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

  // @deprecated Use residentBilling instead.
  residentPayments:  (eId) => `estates/${eId}/resident_payments`,
  // @deprecated Use residentBillingDoc instead.
  residentPayment:   (eId, rId) => `estates/${eId}/resident_payments/${rId}`,

  // @deprecated Use residentBilling instead.
  residentRent:      (eId) => `estates/${eId}/resident_rent`,
  // @deprecated Use residentBillingDoc instead.
  residentRentDoc:   (eId, rId) => `estates/${eId}/resident_rent/${rId}`,

  // Unified billing collection replacing resident_payments + resident_rent.
  // Doc IDs: `{residentId}_dues` or `{residentId}_rent`.
  residentBilling:    (eId) => `estates/${eId}/resident_billing`,
  residentBillingDoc: (eId, docId) => `estates/${eId}/resident_billing/${docId}`,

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

  // ── Facility Maintenance paths ────────────────────────────────────────────────

  // Global collections
  techniciansGlobal:      'technicians',
  financialSecretariesGlobal: 'financial_secretaries',

  // Estate-scoped FM paths
  ticketCategories:     (eId) => `estates/${eId}/ticket_categories`,
  financialApprovals:   (eId) => `estates/${eId}/financial_approvals`,
  financialApproval:    (eId, aId) => `estates/${eId}/financial_approvals/${aId}`,
  workOrders:           (eId) => `estates/${eId}/work_orders`,
  workOrder:            (eId, wId) => `estates/${eId}/work_orders/${wId}`,
  technicians:          (eId) => `estates/${eId}/technicians`,
  technician:           (eId, uid) => `estates/${eId}/technicians/${uid}`,
  financialSecretaries: (eId) => `estates/${eId}/financial_secretaries`,
  financialSecretary:   (eId, uid) => `estates/${eId}/financial_secretaries/${uid}`,
  fmAssets:             (eId) => `estates/${eId}/fm_assets`,
  fmAsset:              (eId, aId) => `estates/${eId}/fm_assets/${aId}`,
  metricSchemas:        (eId) => `estates/${eId}/metric_schemas`,
  maintenanceSchedules: (eId) => `estates/${eId}/maintenance_schedules`,
  maintenanceChecklists:(eId) => `estates/${eId}/maintenance_checklists`,
  maintenanceLogs:      (eId) => `estates/${eId}/maintenance_logs`,
  nfcTags:              (eId) => `estates/${eId}/nfc_tags`,
  nfcScanLogs:          (eId) => `estates/${eId}/nfc_scan_logs`,
  // Canonical singular form; slaConfigs kept as alias
  slaConfig:            (eId) => `estates/${eId}/sla_config`,
  slaConfigs:           (eId) => `estates/${eId}/sla_config`,
  auditLogs:            (eId) => `estates/${eId}/audit_logs`,
  emailLogs:            (eId) => `estates/${eId}/email_logs`,

  // ── Global notices and requests ───────────────────────────────────────────────
  adminNotices:         'admin_notices',
  emailChangeRequests:  'email_change_requests',
  emailChangeRequest:   (uid) => `email_change_requests/${uid}`,
  loginChallenges:      'login_challenges',
  loginChallenge:       (cId) => `login_challenges/${cId}`,
};

export { P };
