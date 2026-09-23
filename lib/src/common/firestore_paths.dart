/// Centralised Firestore path helper.
///
/// Prevents magic-string drift across the entire codebase.
/// All path segments must go through this class.
///
/// Global (non-estate-scoped) collections:
///   /estates          — estate root documents
///   /users            — lightweight global login mirror
///   /ads              — advertisements
///   /active_cards     — NFC card allowlist (scanner reads)
///   /admin_notices    — global admin-originated notices (source: 'admin')
///
/// Estate-scoped collections live under /estates/{estateId}/.
class FP {
  FP._();

  // ── Root collections (always global) ───────────────────────────────────────

  /// Root estates collection: `estates`
  static const String estatesRoot = 'estates';

  /// Global lightweight user mirror: `users`
  /// Fields: uid, email, phone_number, estate_id, user_type
  static const String usersGlobal = 'users';

  /// Global NFC allowlist: `active_cards`
  static const String activeCards = 'active_cards';

  /// Global advertisements: `ads`
  static const String ads = 'ads';

  /// Global admin notices: `admin_notices`
  /// All notices created by the admin app live here.
  /// Fields: general, estate_ids, is_shown_to_resident, source: 'admin'
  static const String adminNotices = 'admin_notices';

  /// Global email change requests: `email_change_requests`
  static const String emailChangeRequests = 'email_change_requests';

  // ── Estate-scoped collection paths ─────────────────────────────────────────

  /// `/estates/{eId}/users` — full resident profiles
  static String users(String eId) => 'estates/$eId/users';

  /// `/estates/{eId}/users/{uid}`
  static String user(String eId, String uid) => 'estates/$eId/users/$uid';

  /// `/estates/{eId}/security` — guard profiles
  static String security(String eId) => 'estates/$eId/security';

  /// `/estates/{eId}/security/{uid}`
  static String guard(String eId, String uid) => 'estates/$eId/security/$uid';

  /// `/estates/{eId}/tokens` — push/FCM tokens keyed by uid
  static String tokens(String eId) => 'estates/$eId/tokens';

  /// `/estates/{eId}/tokens/{uid}`
  static String token(String eId, String uid) => 'estates/$eId/tokens/$uid';

  /// `/estates/{eId}/dependents`
  static String dependents(String eId) => 'estates/$eId/dependents';

  /// `/estates/{eId}/dependents/{depId}`
  static String dependent(String eId, String depId) =>
      'estates/$eId/dependents/$depId';

  /// `/estates/{eId}/complaints`
  static String complaints(String eId) => 'estates/$eId/complaints';

  /// `/estates/{eId}/complaints/{cId}`
  static String complaint(String eId, String cId) =>
      'estates/$eId/complaints/$cId';

  /// `/estates/{eId}/patrols`
  static String patrols(String eId) => 'estates/$eId/patrols';

  /// `/estates/{eId}/patrols/{pId}`
  static String patrol(String eId, String pId) => 'estates/$eId/patrols/$pId';

  /// `/estates/{eId}/patrol_schedules`
  static String patrolSchedules(String eId) =>
      'estates/$eId/patrol_schedules';

  /// `/estates/{eId}/patrol_schedules/{sId}`
  static String patrolSchedule(String eId, String sId) =>
      'estates/$eId/patrol_schedules/$sId';

  /// `/estates/{eId}/patrol_zones`
  static String patrolZones(String eId) => 'estates/$eId/patrol_zones';

  /// `/estates/{eId}/patrol_zones/{zId}`
  static String patrolZone(String eId, String zId) =>
      'estates/$eId/patrol_zones/$zId';

  /// `/estates/{eId}/beacons`
  static String beacons(String eId) => 'estates/$eId/beacons';

  /// `/estates/{eId}/beacons/{bId}`
  static String beacon(String eId, String bId) =>
      'estates/$eId/beacons/$bId';

  /// `/estates/{eId}/card_requests`
  static String cardRequests(String eId) => 'estates/$eId/card_requests';

  /// `/estates/{eId}/card_requests/{rId}`
  static String cardRequest(String eId, String rId) =>
      'estates/$eId/card_requests/$rId';

  /// `/estates/{eId}/card_inventory` — single doc keyed by estateId
  static String cardInventory(String eId) => 'estates/$eId/card_inventory';

  /// `/estates/{eId}/card_waitlist`
  static String cardWaitlist(String eId) => 'estates/$eId/card_waitlist';

  /// `/estates/{eId}/card_deletion_logs`
  static String cardDeletionLogs(String eId) =>
      'estates/$eId/card_deletion_logs';

  /// `/estates/{eId}/resident_payments`
  /// @deprecated Use [residentBilling] instead.
  static String residentPayments(String eId) =>
      'estates/$eId/resident_payments';

  /// `/estates/{eId}/resident_payments/{rId}`
  /// @deprecated Use [residentBillingDoc] instead.
  static String residentPayment(String eId, String rId) =>
      'estates/$eId/resident_payments/$rId';

  /// `/estates/{eId}/resident_rent`
  /// @deprecated Use [residentBilling] instead.
  static String residentRent(String eId) => 'estates/$eId/resident_rent';

  /// `/estates/{eId}/resident_rent/{rId}`
  /// @deprecated Use [residentBillingDoc] instead.
  static String residentRentDoc(String eId, String rId) =>
      'estates/$eId/resident_rent/$rId';

  /// `/estates/{eId}/resident_billing`
  /// Unified billing collection replacing `resident_payments` and `resident_rent`.
  /// Doc IDs follow the pattern `{residentId}_dues` or `{residentId}_rent`.
  static String residentBilling(String eId) => 'estates/$eId/resident_billing';

  /// `/estates/{eId}/resident_billing/{docId}`
  /// [docId] should be `{residentId}_dues` or `{residentId}_rent`.
  static String residentBillingDoc(String eId, String docId) =>
      'estates/$eId/resident_billing/$docId';


  /// `/estates/{eId}/payment_config` — single doc keyed by estateId
  static String paymentConfig(String eId) => 'estates/$eId/payment_config';

  /// `/estates/{eId}/one_time_bills`
  static String oneTimeBills(String eId) => 'estates/$eId/one_time_bills';

  /// `/estates/{eId}/notifications`
  static String notifications(String eId) => 'estates/$eId/notifications';

  /// `/estates/{eId}/gate_override_logs`
  static String gateOverrideLogs(String eId) =>
      'estates/$eId/gate_override_logs';

  /// `/estates/{eId}/override_reasons` — single doc keyed by estateId
  static String overrideReasons(String eId) =>
      'estates/$eId/override_reasons';

  /// `/estates/{eId}/gate_sensors`
  static String gateSensors(String eId) => 'estates/$eId/gate_sensors';

  /// `/estates/{eId}/guard_station_logs`
  static String guardStationLogs(String eId) =>
      'estates/$eId/guard_station_logs';

  /// `/estates/{eId}/guard_auth_logs`
  static String guardAuthLogs(String eId) => 'estates/$eId/guard_auth_logs';

  /// `/panics`
  static const String panics = 'panics';

  /// `/estates/{eId}/deleted_residents`
  static String deletedResidents(String eId) =>
      'estates/$eId/deleted_residents';

  /// `/estates/{eId}/invitations`
  static String invitations(String eId) => 'estates/$eId/invitations';

  /// `/estates/{eId}/invite_codes`
  static String inviteCodes(String eId) => 'estates/$eId/invite_codes';

  /// `/estates/{eId}/meetings`
  static String meetings(String eId) => 'estates/$eId/meetings';

  /// `/estates/{eId}/polls`
  static String polls(String eId) => 'estates/$eId/polls';

  /// `/estates/{eId}/unit_invites`
  static String unitInvites(String eId) => 'estates/$eId/unit_invites';

  /// `/estates/{eId}/incidents`
  static String incidents(String eId) => 'estates/$eId/incidents';

  /// `/estates/{eId}/devices`
  static String devices(String eId) => 'estates/$eId/devices';

  /// `/estates/{eId}/housing_plans`
  static String housingPlans(String eId) => 'estates/$eId/housing_plans';

  /// `/estates/{eId}/payment_transactions`
  static String paymentTransactions(String eId) => 'estates/$eId/payment_transactions';

  // ── Facility Maintenance Paths (Resident Relevant) ─────────────────────────────

  /// `/estates/{eId}/ticket_categories` — FM ticket categories
  static String ticketCategories(String eId) => 'estates/$eId/ticket_categories';

  /// `/estates/{eId}/financial_approvals`
  static String financialApprovals(String eId) => 'estates/$eId/financial_approvals';

  /// `/estates/{eId}/work_orders`
  static String workOrders(String eId) => 'estates/$eId/work_orders';

  /// `/estates/{eId}/work_orders/{wId}`
  static String workOrder(String eId, String wId) => 'estates/$eId/work_orders/$wId';

  /// `/estates/{eId}/maintenance_logs`
  static String maintenanceLogs(String eId) => 'estates/$eId/maintenance_logs';

  /// `/estates/{eId}/audit_logs`
  static String auditLogs(String eId) => 'estates/$eId/audit_logs';
}
