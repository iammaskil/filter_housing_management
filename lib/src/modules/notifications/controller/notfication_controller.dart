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

  /// Convenience: server-side 'ALL' marker approach (if you add 'ALL' to target_uid for broadcast notices)
  Stream<List<DocumentSnapshot>> notificationStreamForUserWithAllMarker() =>
      _repository.getNotificationsForUserWithAllMarker(
        ref.read(userProvider).user.value!.estateId,
        ref.read(userProvider).user.value!.uid,
      );

  /// Merged stream (broadcasts + user personal notifications) returned as a List<NotificationModel>
  Stream<List<NotificationModel>> get notificationListStreamForUser =>
      _repository.getNotificationsForUserMerged(
        ref.read(userProvider).user.value!.estateId,
        ref.read(userProvider).user.value!.uid,
      );
  void addToUserViewedList({
    required String notificationId,
  }) =>
      _repository.addUserToViewedUsersList(
          notificationId, ref.read(userProvider).user.value!.uid);

  bool userHasViewed(NotificationModel notification) =>
      notification.usersViewed.contains(
        ref.read(userProvider).user.value!.uid,
      );

  void togglePinNotice({
    required String notificationId,
    required bool isPinned,
  }) =>
      _repository.togglePinNotice(
        notificationId,
        ref.read(userProvider).user.value!.uid,
        isPinned,
      );

  bool isNoticePinnedByUser(NotificationModel notification) =>
      notification.pinnedBy.contains(
        ref.read(userProvider).user.value!.uid,
      );
}
