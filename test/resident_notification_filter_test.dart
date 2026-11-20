import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/modules/notifications/utils/resident_notification_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const residentUid = 'resident-1';
  const managerUid = 'manager-1';
  const technicianUid = 'technician-1';
  const estateId = 'estate-1';

  test('Staff-targeted chat notifications are hidden from the resident', () {
    final notification = NotificationModel(
      id: 'staff-chat-message',
      title: 'New Message',
      details: 'A resident sent a message',
      notificationType: NotificationType.complaint.name,
      createdDate: DateTime.now(),
      estateId: estateId,
      targetUid: [managerUid, technicianUid],
      source: 'estate',
    );

    expect(
      ResidentNotificationFilter.shouldShowToResident(
        notification: notification,
        currentUserId: residentUid,
        residentEstateId: estateId,
        residentAccountCreatedAt: null,
      ),
      isFalse,
    );
  });

  test('A directly targeted ticket closure is shown only in its estate', () {
    final notification = NotificationModel(
      id: 'ticket-closed',
      title: 'Ticket Closed',
      details: 'The ticket was closed',
      notificationType: NotificationType.complaint.name,
      createdDate: DateTime.now(),
      estateId: estateId,
      targetUid: [residentUid],
      source: 'estate',
    );

    expect(
      ResidentNotificationFilter.shouldShowToResident(
        notification: notification,
        currentUserId: residentUid,
        residentEstateId: estateId,
        residentAccountCreatedAt: null,
      ),
      isTrue,
    );
    expect(
      ResidentNotificationFilter.shouldShowToResident(
        notification: notification,
        currentUserId: residentUid,
        residentEstateId: 'another-estate',
        residentAccountCreatedAt: null,
      ),
      isFalse,
    );
  });
}
