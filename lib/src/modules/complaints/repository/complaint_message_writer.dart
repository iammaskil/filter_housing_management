import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/utils/safe_firestore.dart';

class ComplaintMessageWriter {
  static const int _markReadChunkSize = 5;

  static Future<bool> write({
    required FirebaseFirestore db,
    required String estateId,
    required DocumentReference<Map<String, dynamic>> complaintRef,
    required DocumentReference<Map<String, dynamic>> messageRef,
    required String senderUid,
    required Map<String, dynamic> messageData,
    bool isInternal = false,
    List<DocumentReference<Map<String, dynamic>>> activityLogRefs = const [],
    Map<String, dynamic>? activityEntry,
  }) async {
    final managers = await _managerUids(db, estateId);

    return SafeFirestore.write(
      db,
      (transaction) async {
        final messageSnapshot = await transaction.get(messageRef);
        final complaintSnapshot = await transaction.get(complaintRef);
        final unsentSnapshot = await transaction.get(
          complaintRef.collection('unsent_messages').doc(messageRef.id),
        );
        final workOrderSnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final ref in activityLogRefs) {
          workOrderSnapshots.add(await transaction.get(ref));
        }
        if (messageSnapshot.exists || unsentSnapshot.exists) return false;
        if (!complaintSnapshot.exists) {
          throw StateError('Complaint ${complaintRef.id} no longer exists.');
        }
        final complaintData = complaintSnapshot.data()!;
        final residentUid = complaintData['user_id']?.toString() ?? '';
        final technicianUid =
            complaintData['assigned_technician_id']?.toString();
        final recipients = <String>{
          if (!isInternal && residentUid.isNotEmpty) residentUid,
          if (technicianUid != null && technicianUid.isNotEmpty) technicianUid,
          ...managers,
        }..remove(senderUid);

        final unreadCounts = <String, int>{};
        final rawCounts = complaintSnapshot.data()?['unread_counts_by_uid'];
        if (rawCounts is Map) {
          for (final entry in rawCounts.entries) {
            if (entry.value is num) {
              unreadCounts[entry.key.toString()] = (entry.value as num).toInt();
            }
          }
        }
        for (final uid in recipients) {
          unreadCounts[uid] = (unreadCounts[uid] ?? 0) + 1;
        }

        final message = Map<String, dynamic>.from(messageData)
          ..['read_by_uids'] = senderUid.isEmpty ? <String>[] : [senderUid]
          ..['recipient_uids'] = recipients.toList()
          ..['is_read'] = recipients.isEmpty
          ..['timeline_work_order_ids'] =
              activityLogRefs.map((ref) => ref.id).toSet().toList();
        transaction.set(messageRef, message);
        transaction.update(complaintRef, {
          'updated_at': FieldValue.serverTimestamp(),
          'last_sender_id': senderUid,
          'unread_counts_by_uid': unreadCounts,
          if (!isInternal && recipients.isNotEmpty)
            'unread_count': FieldValue.increment(1),
        });
        for (var index = 0; index < workOrderSnapshots.length; index++) {
          final snapshot = workOrderSnapshots[index];
          if (!snapshot.exists) continue;

          transaction.update(snapshot.reference, {
            'timeline_activity_at': FieldValue.serverTimestamp(),
            if (activityEntry != null)
              'activity_log': FieldValue.arrayUnion([activityEntry]),
          });
        }
        return true;
      },
      maxAttempts: 3,
    );
  }

  static Future<void> unsend({
    required FirebaseFirestore db,
    required DocumentReference<Map<String, dynamic>> complaintRef,
    required DocumentReference<Map<String, dynamic>> messageRef,
    required String deletedBy,
    Iterable<String> mediaUrls = const [],
    Iterable<String> storagePaths = const [],
  }) async {
    final eventRef =
        complaintRef.collection('unsent_messages').doc(messageRef.id);

    await SafeFirestore.write(
      db,
      (transaction) async {
        final messageSnapshot = await transaction.get(messageRef);
        final complaintSnapshot = await transaction.get(complaintRef);
        final eventSnapshot = await transaction.get(eventRef);
        final message = messageSnapshot.data();

        if (messageSnapshot.exists && message != null) {
          final authorUid = message['uid']?.toString() ?? '';
          final createdAt = message['created_at'];
          final createdAtDate = createdAt is Timestamp
              ? createdAt.toDate()
              : createdAt is DateTime
                  ? createdAt
                  : null;
          final age = createdAtDate == null
              ? null
              : DateTime.now().difference(createdAtDate);
          if (authorUid != deletedBy ||
              age == null ||
              age.isNegative ||
              age >= const Duration(minutes: 5)) {
            throw StateError('This message can no longer be unsent.');
          }
        }

        if (messageSnapshot.exists &&
            complaintSnapshot.exists &&
            message != null) {
          final complaint = complaintSnapshot.data()!;
          final rawCounts = complaint['unread_counts_by_uid'];
          final recipients = (message['recipient_uids'] as List?)
                  ?.map((uid) => uid.toString())
                  .where((uid) => uid.isNotEmpty) ??
              const <String>[];
          final readBy = (message['read_by_uids'] as List?)
                  ?.map((uid) => uid.toString()) ??
              const <String>[];
          final currentCounts = <String, int>{};
          if (rawCounts is Map) {
            for (final entry in rawCounts.entries) {
              if (entry.value is num) {
                currentCounts[entry.key.toString()] =
                    (entry.value as num).toInt();
              }
            }
          }
          final unreadCounts = decrementUnreadCounts(
            currentCounts: currentCounts,
            recipients: recipients,
            readBy: readBy,
          );

          final updates = <String, dynamic>{
            'unread_counts_by_uid': unreadCounts,
          };
          if (message['is_internal'] != true && message['is_read'] != true) {
            final unreadCount = complaint['unread_count'];
            if (unreadCount is num) {
              updates['unread_count'] =
                  (unreadCount.toInt() - 1).clamp(0, 1 << 31);
            }
          }
          transaction.update(complaintRef, updates);
        }

        final existingEvent = eventSnapshot.data() ?? const <String, dynamic>{};
        if (existingEvent['deleted_by'] is String &&
            existingEvent['deleted_by'] != deletedBy) {
          throw StateError('This message has already been unsent.');
        }
        final nextMediaUrls = mediaUrls.toSet();
        final nextStoragePaths = storagePaths.toSet();
        transaction.set(
          eventRef,
          {
            ...existingEvent,
            'id': messageRef.id,
            'scope_type': 'complaint',
            'complaint_id': complaintRef.id,
            'deleted_by': deletedBy,
            'deleted_at':
                existingEvent['deleted_at'] ?? FieldValue.serverTimestamp(),
            'media_cleanup_pending': FieldValue.delete(),
            'media_cleanup_completed_at': FieldValue.delete(),
            'media_urls': nextMediaUrls.isEmpty
                ? existingEvent['media_urls'] ?? const <String>[]
                : nextMediaUrls.toList(),
            'storage_paths': nextStoragePaths.isEmpty
                ? existingEvent['storage_paths'] ?? const <String>[]
                : nextStoragePaths.toList(),
          },
          SetOptions(merge: true),
        );
        if (messageSnapshot.exists) transaction.delete(messageRef);
      },
      maxAttempts: 3,
    );
  }

  static Map<String, int> decrementUnreadCounts({
    required Map<String, int> currentCounts,
    required Iterable<String> recipients,
    required Iterable<String> readBy,
  }) {
    final nextCounts = Map<String, int>.from(currentCounts);
    final unreadRecipients = recipients.toSet().difference(readBy.toSet());
    for (final uid in unreadRecipients) {
      nextCounts[uid] = ((nextCounts[uid] ?? 0) - 1).clamp(0, 1 << 31).toInt();
    }
    return nextCounts;
  }

  static Future<void> markRead({
    required FirebaseFirestore db,
    required DocumentReference<Map<String, dynamic>> complaintRef,
    required List<DocumentReference<Map<String, dynamic>>> messageRefs,
    required String readerUid,
  }) async {
    if (readerUid.isEmpty || messageRefs.isEmpty) return;

    for (var start = 0;
        start < messageRefs.length;
        start += _markReadChunkSize) {
      final end = start + _markReadChunkSize > messageRefs.length
          ? messageRefs.length
          : start + _markReadChunkSize;
      final batchMessageRefs = messageRefs.sublist(start, end);

      await SafeFirestore.write(
        db,
        (transaction) async {
          final complaintSnapshot = await transaction.get(complaintRef);
          final messageSnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
          for (final ref in batchMessageRefs) {
            messageSnapshots.add(await transaction.get(ref));
          }
          if (!complaintSnapshot.exists) return;

          final unreadCounts = <String, int>{};
          final rawCounts = complaintSnapshot.data()?['unread_counts_by_uid'];
          if (rawCounts is Map) {
            for (final entry in rawCounts.entries) {
              if (entry.value is num) {
                unreadCounts[entry.key.toString()] =
                    (entry.value as num).toInt();
              }
            }
          }

          var markedReadCount = 0;
          var fullyReadCount = 0;
          for (var index = 0; index < messageSnapshots.length; index++) {
            final snapshot = messageSnapshots[index];
            final data = snapshot.data();
            if (!snapshot.exists || data == null || data['uid'] == readerUid) {
              continue;
            }
            final recipientUids = (data['recipient_uids'] as List?)
                    ?.map((uid) => uid.toString())
                    .toList() ??
                const <String>[];
            if (recipientUids.isNotEmpty &&
                !recipientUids.contains(readerUid)) {
              continue;
            }
            final readByUids = (data['read_by_uids'] as List?)
                    ?.map((uid) => uid.toString())
                    .toSet() ??
                <String>{};
            if (!readByUids.add(readerUid)) continue;

            final isFullyRead = recipientUids.isEmpty ||
                recipientUids.every(readByUids.contains);
            transaction.update(batchMessageRefs[index], {
              'read_by_uids': readByUids.toList(),
              'is_read': isFullyRead,
            });
            markedReadCount++;
            if (isFullyRead && data['is_read'] != true) fullyReadCount++;
          }

          if (markedReadCount == 0) return;
          unreadCounts[readerUid] =
              ((unreadCounts[readerUid] ?? 0) - markedReadCount)
                  .clamp(0, 1 << 31)
                  .toInt();
          transaction.update(complaintRef, {
            'unread_counts_by_uid': unreadCounts,
            if (fullyReadCount > 0)
              'unread_count': FieldValue.increment(-fullyReadCount),
          });
        },
        maxAttempts: 3,
      );
    }
  }

  static Future<Set<String>> _managerUids(
    FirebaseFirestore db,
    String estateId,
  ) async {
    final snapshots = await Future.wait([
      db
          .collection(FP.usersGlobal)
          .where('estate_id', isEqualTo: estateId)
          .where('user_type', isEqualTo: 'manager')
          .get(),
      db
          .collection(FP.users(estateId))
          .where('user_type', isEqualTo: 'manager')
          .get(),
    ]);
    return snapshots
        .expand((snapshot) => snapshot.docs.map((doc) => doc.id))
        .toSet();
  }
}
