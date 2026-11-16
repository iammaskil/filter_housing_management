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
class PaymentAccessControl {
  /// Checks if the resident is in restricted mode.
  static bool isRestrictedMode(PaymentStatusType status) {
    return status == PaymentStatusType.restricted ||
        status == PaymentStatusType.suspended;
  }

  /// Checks if a feature should be read-only for the current payment status.
  static bool isFeatureReadOnly(FeatureName feature, PaymentStatusType status) {
    if (status != PaymentStatusType.restricted &&
        status != PaymentStatusType.suspended) {
      return false;
    }

    switch (feature) {
      case FeatureName.notices:
      case FeatureName.polls:
      case FeatureName.visitors:
      case FeatureName.meetings:
      case FeatureName.invitations:
      case FeatureName.complaints:
      case FeatureName.accessCards:
        return true; // Read-only when restricted
      default:
        return false;
    }
  }

  /// Checks if a feature should show a restriction warning.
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

  static String getRestrictedTitle(bool isAutomated, bool isMember,
      {bool isRestrictedByPrincipal = false, PaymentStatusType? status}) {
    if (status == PaymentStatusType.suspended) {
      return 'Pending Plan';
    }
    if (isRestrictedByPrincipal) {
      return 'Access restricted';
    }
    if (isAutomated) {
      return 'View-only mode';
    } else {
      return 'Access restricted';
    }
  }

  static String getRestrictedDetail(bool isAutomated, bool isMember,
      {bool isRestrictedByPrincipal = false, PaymentStatusType? status}) {
    if (status == PaymentStatusType.suspended) {
      return 'You don\'t have a plan assigned yet. Please await your estate manager to assign you a plan.';
    }
    if (isRestrictedByPrincipal) {
      return 'You have been restricted by your principal.';
    }
    if (isAutomated) {
      if (isMember) {
        return 'Your access is restricted because the principal has an outstanding balance.';
      } else {
        return 'Overdue bills limited this feature. Pay to restore access.';
      }
    } else {
      if (isMember) {
        return 'Your access has been restricted by estate management.';
      } else {
        return 'Your access has been restricted by estate management. Please contact management to restore access.';
      }
    }
  }

  static String getGraceTitle(bool isAutomated, bool isMember, int? daysLeft) {
    if (!isAutomated) return 'Access pending restriction';
    if (isMember) return 'Payment overdue';
    if (daysLeft != null && daysLeft > 0) {
      return 'Payment overdue, $daysLeft ${daysLeft == 1 ? 'day' : 'days'} left';
    }
    return 'Payment overdue, restriction imminent';
  }

  static String getGraceDetail(bool isAutomated, bool isMember) {
    if (!isAutomated) return 'Contact the estate manager to avoid losing access.';
    if (isMember) return 'The principal member has an overdue payment.';
    return 'Some features lock when the grace period ends.';
  }
}
