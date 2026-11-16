// ignore_for_file: avoid_print
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/utils/safe_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../utils/utils.dart' as reader;

import '../utils/resident_notification_filter.dart';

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
      String estateId, String uid, {DateTime? userCreatedAt, String? userStreet}) {
    if (estateId.isEmpty) return const Stream.empty();

    // Stream 1: estate broadcast notices
    // Stream 1: personal estate notices (targeted by UID)
    final personalStream = db
        .collection(FP.notifications(estateId))
        .where('target_uid', arrayContains: uid)
        .snapshots();

    // Stream 2: admin notices where residents are included
    final adminStream = db
        .collection(FP.adminNotices)
        .where('include_residents', isEqualTo: true)
        .snapshots();

    final controller = StreamController<List<NotificationModel>>();

    QuerySnapshot? lastPersonal;
    QuerySnapshot? lastAdmin;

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

      addDocs(lastPersonal);
      addDocs(lastAdmin);

      var rawList = map.values.toList();

      final effectiveCreatedAt = userCreatedAt ??
          FirebaseAuth.instance.currentUser?.metadata.creationTime;

      final list = ResidentNotificationFilter.filterList(
        notifications: rawList,
        currentUserId: uid,
        residentEstateId: estateId,
        residentAccountCreatedAt: effectiveCreatedAt,
        residentStreet: userStreet,
      );

      list.sort((a, b) => b.createdDate.compareTo(a.createdDate));

      controller.add(list);
    }

    final s1 = personalStream.listen((snap) {
      lastPersonal = snap;
      emitCombined();
    });
    final s2 = adminStream.listen((snap) {
      lastAdmin = snap;
      emitCombined();
    });

    controller.onCancel = () {
      s1.cancel();
      s2.cancel();
    };

    return controller.stream;
  }



  // ─────────────────────────────────────────────────────────────────────────
  // Write helpers
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> addUserToViewedUsersList(
      String notificationId, String userId, {String? estateId, String? source}) async {
    try {
      final fallbackEstateId = _eId ?? '';
      final actualEstateId = (estateId != null && estateId.isNotEmpty) ? estateId : fallbackEstateId;
      if (source != 'admin' && actualEstateId.isEmpty) return;

      final docRef = (source == 'admin')
          ? db.collection(FP.adminNotices).doc(notificationId)
          : db.collection(FP.notifications(actualEstateId)).doc(notificationId);

      await SafeFirestore.updateDoc(db, docRef, {
        'users_viewed': FieldValue.arrayUnion([userId])
      });
    } catch (e) {
      print('Error adding user to viewed users list: $e');
    }
  }

  Future<void> markNotificationsAsRead(
      List<NotificationModel> notifications, String userId) async {
    try {
      await SafeFirestore.write(db, (tx) async {
        for (var notification in notifications) {
          final actualEstateId = notification.estateId.isNotEmpty ? notification.estateId : (_eId ?? '');
          if (notification.source != 'admin' && actualEstateId.isEmpty) continue;

          final docRef = (notification.source == 'admin')
              ? db.collection(FP.adminNotices).doc(notification.id)
              : db.collection(FP.notifications(actualEstateId)).doc(notification.id);
          tx.update(docRef, {
            'users_viewed': FieldValue.arrayUnion([userId])
          });
        }
      });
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
      final data = notificationSnapshot.data();
      if (data == null) return;

      List<dynamic> pinnedByList = (data['pinned_by'] as List?) ?? [];

      if (shouldPin) {
        if (!pinnedByList.contains(userId)) {
          pinnedByList.add(userId);
        }
      } else {
        pinnedByList.removeWhere((item) => item == userId);
      }

      await SafeFirestore.updateDoc(db, notificationReference, {'pinned_by': pinnedByList});
    } catch (e) {
      print('Error toggling pin notice: $e');
    }
  }
}
