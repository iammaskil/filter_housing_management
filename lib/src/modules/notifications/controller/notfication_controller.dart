import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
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


  /// Merged stream (broadcasts + user personal notifications) returned as a List<NotificationModel>
  Stream<List<NotificationModel>> get notificationListStreamForUser {
    final user = ref.read(unitUserStreamProvider).value ?? ref.read(userProvider).user.value;
    final authCreatedAt = FirebaseAuth.instance.currentUser?.metadata.creationTime;
    final userCreatedAt = user?.createdAt ?? authCreatedAt;
    return _repository.getNotificationsForUserMerged(
      user?.estateId ?? '',
      user?.uid ?? '',
      userCreatedAt: userCreatedAt,
    );
  }
  void addToUserViewedList({
    required String notificationId,
    String? estateId,
    String? source,
  }) =>
      _repository.addUserToViewedUsersList(
        notificationId,
        ref.read(userProvider).user.value!.uid,
        estateId: estateId,
        source: source,
      );

  void markAllAsRead(List<NotificationModel> notifications) {
    final uid = ref.read(userProvider).user.value!.uid;
    final unread = notifications.where((n) => !n.usersViewed.contains(uid)).toList();
    if (unread.isEmpty) return;
    _repository.markNotificationsAsRead(unread, uid);
  }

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
