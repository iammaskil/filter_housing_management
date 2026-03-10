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
  ///
  /// Also includes admin notices that are:
  /// - general (sent to all estates), or
  /// - targeting this specific estate via estate_ids
  ///
  /// Street-based filtering is handled at the UI layer since it requires user context.
  Stream<List<DocumentSnapshot>> getNotificationsForUserWithAllMarker(
      String estateId, String uid) {
    // Fetch all notifications and filter client-side to support:
    // 1. Estate notices matching this estate (general, targeted, or street-based)
    // 2. Admin notices that are general
    // 3. Admin notices that include this estate in estate_ids
    return db.collection('notifications').snapshots().map((snapshot) {
      return snapshot.docs.where((doc) {
        final data = doc.data();
        final docEstateId = data['estate_id'] as String? ?? '';
        final isGeneral = data['general'] == true;
        final targetUids = data['target_uid'] as List<dynamic>?;
        final containsUid = targetUids?.contains(uid) ?? false;
        final source = data['source'] as String? ?? 'estate';
        final estateIds = data['estate_ids'] as List<dynamic>?;
        final targetStreets = data['target_streets'] as List<dynamic>?;
        final hasStreetTargeting =
            targetStreets != null && targetStreets.isNotEmpty;

        // Admin notices
        if (source == 'admin') {
          // General admin notice (sent to all estates)
          if (isGeneral) return true;
          // Specific estate admin notice
          if (estateIds != null && estateIds.contains(estateId)) return true;
          return false;
        }

        // Estate notices: must match this estate
        if (docEstateId == estateId) {
          // Include if: general, targets this user, or has street targeting (UI will filter by street)
          return isGeneral || containsUid || hasStreetTargeting;
        }

        return false;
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
        // .where('source', isEqualTo: 'admin')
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

  Future<void> togglePinNotice(
      String notificationId, String userId, bool shouldPin) async {
    try {
      final notificationReference =
          db.collection('notifications').doc(notificationId);

      final notificationSnapshot = await notificationReference.get();
      final data = notificationSnapshot.data() as Map<String, dynamic>;

      List<dynamic> pinnedByList = (data['pinned_by'] ?? []);

      if (shouldPin) {
        // Add user to pinned list if not already there
        if (!pinnedByList.contains(userId)) {
          pinnedByList.add(userId);
        }
      } else {
        // Remove user from pinned list
        pinnedByList.removeWhere((item) => item == userId);
      }

      // Limit to 4 pins per user - if adding a pin and already at 4, this is handled by UI
      await notificationReference.update({'pinned_by': pinnedByList});
    } catch (e) {
      print('Error toggling pin notice: $e');
    }
  }
}

