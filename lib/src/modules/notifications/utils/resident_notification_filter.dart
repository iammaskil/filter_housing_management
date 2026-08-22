import '../../../common/model/notifications_model.dart';

/// Lightweight, tailored notification filter for Resident Users.
class ResidentNotificationFilter {
  /// Determines if a notification should be visible to a resident user.
  static bool shouldShowToResident({
    required NotificationModel notification,
    required String currentUserId,
    required String residentEstateId,
    required DateTime? residentAccountCreatedAt,
    String? residentStreet,
  }) {
    // 1. Account Creation Cutoff (Ignore notifications created prior to account setup)
    if (residentAccountCreatedAt != null) {
      final notifDate = notification.updatedAt ?? notification.createdDate;
      if (notifDate.isBefore(residentAccountCreatedAt)) {
        return false;
      }
    }

    // 2. Admin Notices
    if (notification.source == 'admin') {
      // Direct UID targeting from admin (e.g. estate feature toggle updates)
      if (notification.targetUid.isNotEmpty) {
        return notification.targetUid.contains(currentUserId);
      }

      // Staff notices are never shown to residents
      if (notification.recipientType == 'staff') return false;

      // Estates mode notices: only shown if includeResidents is true
      if (notification.recipientType == 'estates') {
        if (!notification.includeResidents) return false;
        if (notification.resolvedEstateIds.isNotEmpty &&
            !notification.resolvedEstateIds.contains(residentEstateId)) {
          return false;
        }
        return true;
      }
      return false;
    }

    // 3. Estate-Level Notifications: Must belong to current estate & contain resident's UID
    if (notification.estateId.isNotEmpty && notification.estateId != residentEstateId) {
      return false;
    }

    return notification.targetUid.contains(currentUserId);
  }

  /// Filter a list of notifications for a resident
  static List<NotificationModel> filterList({
    required List<NotificationModel> notifications,
    required String currentUserId,
    required String residentEstateId,
    required DateTime? residentAccountCreatedAt,
    String? residentStreet,
  }) {
    return notifications.where((n) {
      return shouldShowToResident(
        notification: n,
        currentUserId: currentUserId,
        residentEstateId: residentEstateId,
        residentAccountCreatedAt: residentAccountCreatedAt,
        residentStreet: residentStreet,
      );
    }).toList();
  }
}
