import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../utils/utils.dart' as reader;

final notificationRepositoryProvider =
    Provider<NotificationRepository>((ref) => NotificationRepository(ref.read));

class NotificationRepository {
  NotificationRepository(this._reader);
  final reader.Reader _reader;

  FirebaseFirestore get db => _reader(Dependency.database);

  Stream<QuerySnapshot> getNotifications() {
    return db.collection('notifications').snapshots();
  }

  /// Server-side helper: If you store a broadcast marker in `target_uid` (for example: 'ALL'),
  /// this returns a single Firestore stream that contains both personal notifications
  /// for [uid] and broadcasts (via the 'ALL' marker). Use this when you can add 'ALL'
  /// to the `target_uid` array for broadcast notifications.
  Stream<List<DocumentSnapshot>> getNotificationsForUserWithAllMarker(
      String estateId, String uid) {
    return db
        .collection('notifications')
        .where('estate_id', isEqualTo: estateId)
        // .orderBy('created_date', descending: true)
        .snapshots()
        .map((snapshot) {
      // Filter on the client side
      return snapshot.docs.where((doc) {
        final data = doc.data();
        final isGeneral = data['general'] == true;
        final targetUids = data['target_uid'] as List<dynamic>?;
        final containsUid = targetUids?.contains(uid) ?? false;

        // Return notifications that are either general OR targeted to this user
        return isGeneral || containsUid;
      }).toList();
    });
  }

  /// Server-side merged stream: if broadcasts are flagged with `general == true`,
  /// Firestore can't express an OR between `general == true` and `target_uid array-contains uid` in a single query.
  /// This helper listens to two queries (broadcasts and personal notifications) and merges them
  /// into a single stream of `List<NotificationModel>` without duplicates, sorted by createdDate.
  Stream<List<NotificationModel>> getNotificationsForUserMerged(
      String estateId, String uid) {
    final broadcastStream = db
        .collection('notifications')
        .where('estate_id', isEqualTo: estateId)
        .where('general', isEqualTo: true)
        .snapshots();

    final personalStream = db
        .collection('notifications')
        .where('estate_id', isEqualTo: estateId)
        .where('target_uid', arrayContains: uid)
        .snapshots();

    final controller = StreamController<List<NotificationModel>>();

    QuerySnapshot? lastBroadcast;
    QuerySnapshot? lastPersonal;

    void emitCombined() {
      final Map<String, NotificationModel> map = {};

      if (lastBroadcast != null) {
        for (var doc in lastBroadcast!.docs) {
          final item =
              NotificationModel.fromMap(doc.data() as Map<String, dynamic>);
          map[item.id] = item;
        }
      }

      if (lastPersonal != null) {
        for (var doc in lastPersonal!.docs) {
          final item =
              NotificationModel.fromMap(doc.data() as Map<String, dynamic>);
          map[item.id] = item;
        }
      }

      final list = map.values.toList()
        ..sort((a, b) => b.createdDate.compareTo(a.createdDate));

      controller.add(list);
    }

    final bSub = broadcastStream.listen((snap) {
      lastBroadcast = snap;
      emitCombined();
    });

    final pSub = personalStream.listen((snap) {
      lastPersonal = snap;
      emitCombined();
    });

    controller.onCancel = () {
      bSub.cancel();
      pSub.cancel();
    };

    return controller.stream;
  }

  Future<void> addUserToViewedUsersList(
      String notificationId, String userId) async {
    try {
      final notificationReference =
          db.collection('notifications').doc(notificationId);

      final notificationSnapshot = await notificationReference.get();
      final data = notificationSnapshot.data() as Map<String, dynamic>;

      List<dynamic> usersViewedList = (data['users_viewed']);

      // Check if the user ID is not already in the "users_viewed" list
      if (!usersViewedList.contains(userId)) {
        // Add the user ID to the list
        usersViewedList.add(userId);

        // Update the document with the new "users_viewed" list
        await notificationReference.update({'users_viewed': usersViewedList});
      }
    } catch (e) {
      print('Error adding user to viewed users list: $e');
    }
  }
}
