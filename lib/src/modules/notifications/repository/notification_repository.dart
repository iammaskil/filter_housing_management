import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../utils/utils.dart' as reader;

final notificationRepositoryProvider =
    Provider<NotificationRepository>((ref) => NotificationRepository(ref.read));

class NotificationRepository {
  NotificationRepository(this._reader);
  final reader.Reader _reader;

  FirebaseFirestore get db => _reader(Dependency.database);

  String? get  _eId => _reader(estateProvider).estate.valueOrNull?.estateId;

  // ─────────────────────────────────────────────────────────────────────────
  // Simple stream (used by legacy callers)
  // ─────────────────────────────────────────────────────────────────────────

  /// Returns a raw stream of the estate-scoped notification collection.
  /// Prefer [getNotificationsForUserMerged] for resident-facing screens.
  Stream<QuerySnapshot> getNotifications() {
    final eId = _eId;
    if (eId == null || eId.isEmpty) return const Stream.empty();
    return db.collection(FP.notifications(eId)).snapshots();
  }

  
  /// Admin notices that have `is_shown_to_resident == false` are **never fetched**,
  /// so residents have zero read cost and zero visibility into them.
  Stream<List<NotificationModel>> getNotificationsForUserMerged(
      String estateId, String uid, {DateTime? userCreatedAt}) {
    if (estateId.isEmpty) return const Stream.empty();

    // Stream 1: estate broadcast notices
    final broadcastStream = db
        .collection(FP.notifications(estateId))
        .where('estate_id', isEqualTo: estateId)
        .where('general', isEqualTo: true)
        .snapshots();

    // Stream 2: personal estate notices
    final personalStream = db
        .collection(FP.notifications(estateId))
        .where('estate_id', isEqualTo: estateId)
        .where('target_uid', arrayContains: uid)
        .snapshots();

    // Stream 3a: general admin notices visible to residents
    final adminGeneralStream = db
        .collection(FP.adminNotices)
        .where('is_shown_to_resident', isEqualTo: true)
        .where('general', isEqualTo: true)
        .snapshots();

    // Stream 3b: estate-specific admin notices visible to residents
    final adminEstateStream = db
        .collection(FP.adminNotices)
        .where('is_shown_to_resident', isEqualTo: true)
        .where('general', isEqualTo: false)
        .where('estate_ids', arrayContains: estateId)
        .snapshots();

    final controller = StreamController<List<NotificationModel>>();

    QuerySnapshot? lastBroadcast;
    QuerySnapshot? lastPersonal;
    QuerySnapshot? lastAdminGeneral;
    QuerySnapshot? lastAdminEstate;

    void emitCombined() {
      final Map<String, NotificationModel> map = {};

      void addDocs(QuerySnapshot? snap) {
        if (snap == null) return;
        for (var doc in snap.docs) {
          try {
            final item =
                NotificationModel.fromMap(doc.data() as Map<String, dynamic>);
            map[item.id] = item;
          } catch (_) {}
        }
      }

      addDocs(lastBroadcast);
      addDocs(lastPersonal);
      addDocs(lastAdminGeneral);
      addDocs(lastAdminEstate);

      var list = map.values.toList();

      // Only show notifications published ON or AFTER the date the user joined / account was created
      final effectiveCreatedAt = userCreatedAt ??
          FirebaseAuth.instance.currentUser?.metadata.creationTime;
      if (effectiveCreatedAt != null) {
        final cutoffDate =
            effectiveCreatedAt.subtract(const Duration(minutes: 5));
        list = list.where((n) {
          final notifDate = n.updatedAt ?? n.createdDate;
          return !notifDate.isBefore(cutoffDate);
        }).toList();
      }

      list.sort((a, b) => b.createdDate.compareTo(a.createdDate));

      controller.add(list);
    }

    final s1 = broadcastStream.listen((snap) {
      lastBroadcast = snap;
      emitCombined();
    });
    final s2 = personalStream.listen((snap) {
      lastPersonal = snap;
      emitCombined();
    });
    final s3 = adminGeneralStream.listen((snap) {
      lastAdminGeneral = snap;
      emitCombined();
    });
    final s4 = adminEstateStream.listen((snap) {
      lastAdminEstate = snap;
      emitCombined();
    });

    controller.onCancel = () {
      s1.cancel();
      s2.cancel();
      s3.cancel();
      s4.cancel();
    };

    return controller.stream;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Street-based filtering helper (client-side after merged fetch)
  // ─────────────────────────────────────────────────────────────────────────

  /// Filters [notifications] to those visible to a resident on [userStreet].
  /// Call this after [getNotificationsForUserMerged] to apply street targeting.
  static List<NotificationModel> filterByStreet(
    List<NotificationModel> notifications,
    String uid,
    String userStreet,
  ) {
    return notifications.where((n) {
      // Admin notices need no street filtering — they're estate/global level
      if (n.source == 'admin') return true;
      // General estate notices
      if (n.general) return true;
      // Personal notices
      if (n.targetUid.contains(uid)) return true;
      // Street-targeted notices
      if (n.targetStreets.isNotEmpty) {
        return n.targetStreets.contains(userStreet);
      }
      return false;
    }).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Write helpers
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> addUserToViewedUsersList(
      String notificationId, String userId, {String? estateId, String? source}) async {
    try {
      final docRef = (source == 'admin')
          ? db.collection(FP.adminNotices).doc(notificationId)
          : db.collection(FP.notifications(estateId ?? _eId ?? '')).doc(notificationId);

      await docRef.update({
        'users_viewed': FieldValue.arrayUnion([userId])
      });
    } catch (e) {
      print('Error adding user to viewed users list: $e');
    }
  }

  Future<void> markNotificationsAsRead(
      List<NotificationModel> notifications, String userId) async {
    try {
      final batch = db.batch();
      for (var notification in notifications) {
        final docRef = (notification.source == 'admin')
            ? db.collection(FP.adminNotices).doc(notification.id)
            : db.collection(FP.notifications(notification.estateId)).doc(notification.id);
        batch.update(docRef, {
          'users_viewed': FieldValue.arrayUnion([userId])
        });
      }
      await batch.commit();
    } catch (e) {
      print('Error batch marking notifications as read: $e');
    }
  }

  Future<void> togglePinNotice(
      String notificationId, String userId, bool shouldPin) async {
    try {
      final eId = _eId ?? '';

      // Determine collection (admin_notices or estate subcollection)
      final adminRef = db.collection(FP.adminNotices).doc(notificationId);
      final adminSnap = await adminRef.get();

      final notificationReference = adminSnap.exists
          ? adminRef
          : (eId.isEmpty ? null : db.collection(FP.notifications(eId)).doc(notificationId));

      if (notificationReference == null) return;
      final notificationSnapshot = await notificationReference.get();
      final data = notificationSnapshot.data() as Map<String, dynamic>?;
      if (data == null) return;

      List<dynamic> pinnedByList = (data['pinned_by'] as List?) ?? [];

      if (shouldPin) {
        if (!pinnedByList.contains(userId)) {
          pinnedByList.add(userId);
        }
      } else {
        pinnedByList.removeWhere((item) => item == userId);
      }

      await notificationReference.update({'pinned_by': pinnedByList});
    } catch (e) {
      print('Error toggling pin notice: $e');
    }
  }
}
