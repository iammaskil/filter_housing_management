import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/repository/notification_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final notificationControllerProvider = Provider<NotificationController>((ref) {
  final repository = ref.read(notificationRepositoryProvider);
  return NotificationController(repository, ref);
});

class NotificationController {
  final NotificationRepository _repository;
  NotificationController(this._repository, this.ref);
  Ref ref;

  Stream<QuerySnapshot> get notificationStream =>
      _repository.getNotifications();

  void addToUserViewedList({
    required String notificationId,
  }) =>
      _repository.addUserToViewedUsersList(
          notificationId, ref.read(userProvider).user.value!.uid);

  bool userHasViewed(NotificationModel notification) =>
      notification.usersViewed.contains(
        ref.read(userProvider).user.value!.uid,
      );
}
