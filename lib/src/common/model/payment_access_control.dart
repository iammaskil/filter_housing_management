import 'package:filter_housing_management_app/src/common/model/resident_billing_doc.dart';

/// Feature names for access control
enum FeatureName {
  /// Panic/emergency button - always accessible
  panic,

  /// Estate notices - read-only when restricted
  notices,

  /// Complaints - allowed but tagged when restricted
  complaints,

  /// Visitor management - disabled when restricted
  visitors,

  /// Polls - view-only when restricted
  polls,

  /// Meetings - disabled when restricted
  meetings,

  /// Invitations - disabled when restricted
  invitations,

  /// Access cards - disabled when restricted
  accessCards,
}

/// Feature access control logic based on payment status.
///
/// This class provides static methods to check if a resident
/// can access a specific feature based on their payment status.
///
/// Rules:
/// - Panic/emergency features are ALWAYS accessible
/// - Active status has full access to all features
/// - Grace status has full access (just a warning period)
/// - Restricted status has limited access:
///   - Notices: read-only (enforced in UI)
///   - Complaints: allowed but tagged as from restricted resident
///   - Visitors: disabled
///   - Polls: view-only (enforced in UI)
///   - Meetings: disabled
///   - Invitations: disabled
class PaymentAccessControl {
  /// Checks if a resident can access a specific feature based on their payment status.
  ///
  /// Returns `true` if the feature is accessible, `false` otherwise.
  static bool canAccessFeature(FeatureName feature, PaymentStatusType status) {
    // Panic/emergency is ALWAYS accessible regardless of payment status
    if (feature == FeatureName.panic) return true;

    // Active and suspended statuses have full access
    if (status == PaymentStatusType.active) return true;
    if (status == PaymentStatusType.suspended) return true;

    // Grace status - full access (just a warning period)
    if (status == PaymentStatusType.grace) return true;

    // Restricted status - limited access
    if (status == PaymentStatusType.restricted) {
      switch (feature) {
        case FeatureName.panic:
          return true; // Already handled above, but keeping for clarity
        case FeatureName.notices:
          return true; // Allowed, but UI should enforce read-only
        case FeatureName.complaints:
          return true; // Allowed, but should be tagged as from restricted resident
        case FeatureName.visitors:
          return true; // Allowed, but UI should enforce read-only
        case FeatureName.polls:
          return true; // Allowed, but UI should enforce view-only
        case FeatureName.meetings:
          return true; // Allowed, but UI should enforce read-only
        case FeatureName.invitations:
          return true; // Allowed, but UI should enforce read-only
        case FeatureName.accessCards:
          return false; // Restricted
      }
    }

    // Default: deny access
    return false;
  }

  /// Checks if the resident is in restricted mode.
  static bool isRestrictedMode(PaymentStatusType status) {
    return status == PaymentStatusType.restricted;
  }

  /// Checks if a feature should be read-only for the current payment status.
  ///
  /// This is used by UI to determine if interactive elements should be disabled.
  static bool isFeatureReadOnly(FeatureName feature, PaymentStatusType status) {
    if (status != PaymentStatusType.restricted) return false;

    switch (feature) {
      case FeatureName.notices:
      case FeatureName.polls:
      case FeatureName.visitors:
      case FeatureName.meetings:
      case FeatureName.invitations:
        return true; // Read-only when restricted
      default:
        return false;
    }
  }

  /// Checks if a feature should show a restriction warning.
  ///
  /// Used by UI to show warning banners or messages.
  static bool shouldShowRestrictionWarning(PaymentStatusType status) {
    return status == PaymentStatusType.grace ||
        status == PaymentStatusType.restricted;
  }

  /// Gets a user-friendly message explaining the current payment status.
  static String getStatusMessage(PaymentStatusType status, {bool isAutomatedPayments = true}) {
    if (!isAutomatedPayments) {
      switch (status) {
        case PaymentStatusType.active:
          return 'Your app access is currently enabled.';
        case PaymentStatusType.restricted:
          return 'Your app access has been restricted by estate management. Please contact your estate manager for assistance.';
        case PaymentStatusType.grace:
        case PaymentStatusType.suspended:
          return 'Please contact your estate manager for assistance.';
      }
    }

    switch (status) {
      case PaymentStatusType.active:
        return 'Your payment is up to date.';
      case PaymentStatusType.grace:
        return 'Your bills are overdue. Please pay to avoid feature restrictions.';
      case PaymentStatusType.restricted:
        return 'Your access is restricted due to bills being overdue. Some features are limited.';
      case PaymentStatusType.suspended:
        return 'Your account is pending billing plan assignment. Please contact your estate manager.';
    }
  }


  // /// Gets a list of features that are read-only for restricted users.
  // static List<FeatureName> getReadOnlyFeatures() {
  //   return [
  //     FeatureName.notices,
  //     FeatureName.polls,
  //     FeatureName.visitors,
  //     FeatureName.meetings,
  //     FeatureName.invitations,
  //   ];
  // }
}
