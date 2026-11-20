// ignore_for_file: avoid_print
import 'dart:async';
import 'dart:io';
import 'dart:developer';
import 'dart:math' as math;
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/model/failure.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:filter_housing_management_app/src/common/services/complaint_work_order_resolver.dart';
import 'package:filter_housing_management_app/src/modules/complaints/repository/complaint_message_writer.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/push_notifications/repository/push_notification_repository.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/safe_firestore.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as read;
import 'package:firebase_storage/firebase_storage.dart' as str;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';

final complaintRepositoryProvider = Provider(
  (ref) => ComplaintRepository(
    ref.read,
    PushNotificationRepository(ref.read),
  ),
);

class ComplaintHasActiveWorkOrderException implements Exception {}

class ComplaintRepository {
  final read.Reader _reader;
  final PushNotificationRepository _pushNotificationRepository;

  ComplaintRepository(this._reader, this._pushNotificationRepository);

  FirebaseFirestore get _db => _reader(Dependency.database);

  String get eid => _reader(estateProvider).estate.value!.estateId;
  str.FirebaseStorage get _storage => _reader(Dependency.storage);

  Stream<QuerySnapshot<Complaint>> get getComplaints => _db
      .collection(FP.complaints(eid))
      .where('user_id', isEqualTo: _reader(userProvider).user.value!.uid)
      .withConverter<Complaint>(
        fromFirestore: (snapshot, _) => Complaint.fromMap(snapshot.data()!),
        toFirestore: (data, _) => data.toMap(),
      )
      .snapshots();

  Stream<QuerySnapshot> get getComplaintConversation => _db
      .collectionGroup('conversations')
      .withConverter<ComplaintConversation>(
        fromFirestore: (snapshot, _) =>
            ComplaintConversation.fromMap(snapshot.data()!),
        toFirestore: (data, _) => data.toMap(),
      )
      .snapshots();

  Stream<QuerySnapshot<ComplaintConversation>> getComplaintConversationById(
          String id,
          {int limit = 30}) =>
      _db
          .collection(FP.complaints(eid))
          .doc(id)
          .collection('conversations')
          .orderBy('created_at', descending: true)
          .limit(limit)
          .withConverter<ComplaintConversation>(
            fromFirestore: (snapshot, _) =>
                ComplaintConversation.fromMap(snapshot.data()!),
            toFirestore: (data, _) => data.toMap(),
          )
          .snapshots();

  Future<Either<void, Failure>> createComplaint(Complaint complaint) async {
    try {
      await SafeFirestore.setDoc(
        _db,
        _db.collection(FP.complaints(eid)).doc(complaint.complaintId),
        complaint.toMap(),
      );

      return const Left(null);
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message));
    } on FirebaseException catch (e) {
      return Right(
        Failure(message: e.message ?? 'Failed to submit complaint'),
      );
    }
  }

  /// Atomically creates the complaint document AND its initial conversation message
  /// in a single transaction so that one never exists without the other.
  Future<Either<void, Failure>> createComplaintWithConversation({
    required Complaint complaint,
    required ComplaintConversation conversation,
  }) async {
    try {
      final complaintRef =
          _db.collection(FP.complaints(eid)).doc(complaint.complaintId);
      final convoRef =
          complaintRef.collection('conversations').doc(conversation.id);

      final messageData = Map<String, dynamic>.from(conversation.toMap())
        ..['read_by_uids'] =
            conversation.uid.isEmpty ? <String>[] : [conversation.uid]
        ..['recipient_uids'] = <String>[]
        ..['is_read'] = false;

      final complaintMap = complaint.toMap();
      complaintMap['updated_at'] = FieldValue.serverTimestamp();
      complaintMap['last_sender_id'] = conversation.uid;

      await SafeFirestore.write(_db, (tx) async {
        tx.set(complaintRef, complaintMap);
        tx.set(convoRef, messageData);
      });

      return const Left(null);
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message));
    } on FirebaseException catch (e) {
      return Right(
        Failure(message: e.message ?? 'Failed to submit complaint'),
      );
    } catch (e) {
      return Right(Failure(message: e.toString()));
    }
  }

  Future<Either<void, Failure>> updateComplaintDateTime(
      {required DateTime updatedAt, required String id}) async {
    try {
      await SafeFirestore.updateDoc(
        _db,
        _db.collection(FP.complaints(eid)).doc(id),
        {'updated_at': updatedAt},
      );

      return const Left(null);
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message));
    } on FirebaseException catch (e) {
      return Right(Failure(message: e.message ?? 'Failed to update timestamp'));
    }
  }

  Future<Either<void, Failure>> updateComplaint(Complaint complaint) async {
    try {
      await SafeFirestore.updateDoc(
        _db,
        _db.collection(FP.complaints(eid)).doc(complaint.complaintId),
        complaint.toMap(),
      );
      return const Left(null);
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message));
    } on FirebaseException catch (e) {
      return Right(Failure(message: e.message ?? 'Failed to update complaint'));
    }
  }

  Future<Either<void, Failure>> signOffComplaint(
      String complaintId, String userId) async {
    try {
      final complaintRef = _db.collection(FP.complaints(eid)).doc(complaintId);
      final complaintSnapshot = await complaintRef.get(
        const GetOptions(source: Source.server),
      );
      if (!complaintSnapshot.exists) {
        throw StateError('The complaint no longer exists.');
      }
      final resolvedWorkOrderRef = await ComplaintWorkOrderResolver.resolve(
        db: _db,
        estateId: eid,
        complaintId: complaintId,
        complaintData: complaintSnapshot.data()!,
      );
      final workOrderRef = resolvedWorkOrderRef ??
          _db.collection('estates').doc(eid).collection('work_orders').doc(
                complaintId,
              );
      await SafeFirestore.write(_db, (tx) async {
        final latestComplaint = await tx.get(complaintRef);
        await tx.get(workOrderRef);
        if (!latestComplaint.exists) {
          throw StateError('The complaint no longer exists.');
        }
        tx.update(complaintRef, {
          'status': StatusType.completed,
          'signed_off_by_resident_id': userId,
          'signed_off_at': Timestamp.now(),
        });

        tx.set(
            workOrderRef,
            {
              'status': 'completed',
              'completed_at': Timestamp.now(),
              'updated_at': Timestamp.now(),
              'timeline_activity_at': FieldValue.serverTimestamp(),
              'activity_log': FieldValue.arrayUnion([
                {
                  'type': 'signoff',
                  'message': 'Resident signed off work order as completed.',
                  'timestamp': Timestamp.now(),
                  'author': 'Resident',
                  'role': 'resident',
                }
              ]),
            },
            SetOptions(merge: true));

        final msgId = const Uuid().v4();
        final convoRef = _db
            .collection(FP.complaints(eid))
            .doc(complaintId)
            .collection('conversations')
            .doc(msgId);
        tx.set(convoRef, {
          'id': msgId,
          'complaint_id': complaintId,
          'created_at': Timestamp.now(),
          'message':
              'system: Resident successfully signed off this complaint as completed.',
          'image_url': '',
          'is_manger': false,
          'uid': userId,
        });
      });

      return const Left(null);
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message));
    } on FirebaseException catch (e) {
      return Right(
          Failure(message: e.message ?? 'Failed to sign off work order'));
    }
  }

  Future<Either<bool, Failure>> createComplaintConversation(
    ComplaintConversation conversationConversation, {
    List<DocumentReference<Map<String, dynamic>>> activityLogRefs = const [],
    Map<String, dynamic>? activityEntry,
  }) async {
    try {
      final complaintRef = _db
          .collection(FP.complaints(eid))
          .doc(conversationConversation.complaintId);
      final convoRef = complaintRef
          .collection('conversations')
          .doc(conversationConversation.id);
      final complaintSnapshot = await complaintRef.get(
        const GetOptions(source: Source.server),
      );
      final workOrderRef = complaintSnapshot.exists
          ? await ComplaintWorkOrderResolver.resolve(
              db: _db,
              estateId: eid,
              complaintId: conversationConversation.complaintId,
              complaintData: complaintSnapshot.data()!,
            )
          : null;
      final linkedActivityLogRefs = {
        ...activityLogRefs,
        if (workOrderRef != null) workOrderRef,
      }.toList();
      final created = await ComplaintMessageWriter.write(
        db: _db,
        estateId: eid,
        complaintRef: complaintRef,
        messageRef: convoRef,
        senderUid: conversationConversation.uid,
        messageData: conversationConversation.toMap(),
        isInternal: conversationConversation.isInternal,
        activityLogRefs: linkedActivityLogRefs,
        activityEntry: activityEntry,
      );
      return Left(created);
    } on UnconfirmedWriteException catch (e) {
      return Right(Failure(
        message: e.message,
        isUnconfirmed: true,
        isRetryable: true,
      ));
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message, isRetryable: true));
    } on FirebaseException catch (e) {
      return Right(Failure(message: e.message ?? 'Failed to send message'));
    } on StateError catch (e) {
      return Right(Failure(message: e.message));
    }
  }

  Future<void> markConversationMessagesRead({
    required String complaintId,
    required List<String> messageIds,
    required String readerUid,
  }) {
    final complaintRef = _db.collection(FP.complaints(eid)).doc(complaintId);
    return ComplaintMessageWriter.markRead(
      db: _db,
      complaintRef: complaintRef,
      messageRefs: messageIds
          .map((id) => complaintRef.collection('conversations').doc(id))
          .toList(),
      readerUid: readerUid,
    );
  }

  // Future<void> addComplaintConversation(
  //     ComplaintConversation conversation) async {
  //   try {
  //     await _db
  //         .collection(FP.complaints(eid))
  //         .doc(conversation.complaintId)
  //         .collection('conversations')
  //         .doc(conversation.id)
  //         .set(conversation.toMap());
  //   } catch (e, stackTrace) {
  //     log(e.toString());
  //     log(stackTrace.toString());
  //   }
  // }

  Future<void> deleteComplaintConversation(
      String complaintId, String messageId) async {
    try {
      await _db
          .collection(FP.complaints(eid))
          .doc(complaintId)
          .collection('conversations')
          .doc(messageId)
          .delete();
    } catch (e, stackTrace) {
      log(e.toString());
      log(stackTrace.toString());
      rethrow;
    }
  }

  Future<void> unsendComplaintConversation({
    required String complaintId,
    required String messageId,
    required String deletedBy,
    required Iterable<String> mediaUrls,
    required Iterable<String> storagePaths,
  }) async {
    final complaintRef = _db.collection(FP.complaints(eid)).doc(complaintId);
    await ComplaintMessageWriter.unsend(
      db: _db,
      complaintRef: complaintRef,
      messageRef: complaintRef.collection('conversations').doc(messageId),
      deletedBy: deletedBy,
      mediaUrls: mediaUrls,
      storagePaths: storagePaths,
    );
  }

  Future<void> softDeleteComplaintConversation(
      String complaintId, String messageId, String uid) async {
    try {
      await _db
          .collection(FP.complaints(eid))
          .doc(complaintId)
          .collection('conversations')
          .doc(messageId)
          .update({
        'deleted_for_uids': FieldValue.arrayUnion([uid]),
      });
    } catch (e, stackTrace) {
      log(e.toString());
      log(stackTrace.toString());
      rethrow;
    }
  }

  Future<Either<void, Failure>> updateComplaintConversation(
      ComplaintConversation complaintCoversation) async {
    try {
      final result = await _db
          .collection(FP.complaints(eid))
          .doc(complaintCoversation.complaintId)
          .collection('conversations')
          .doc(complaintCoversation.id)
          .update(complaintCoversation.toMap());

      return Left(result);
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        print("${e.message}🔴");
      }
      return Right(Failure(message: e.message!));
    }
  }

  Future<Either<String, Failure>> uploadImage(
      File file, ComplaintConversation conversation) async {
    try {
      final snaphot = await _storage
          .ref()
          .child(
              'complaints/${'${conversation.complaintId}/${math.Random().nextInt(99999)}'}')
          .putFile(file);

      final downloadUrl = await snaphot.ref.getDownloadURL();

      return Left(downloadUrl);
    } on str.FirebaseException catch (e) {
      if (kDebugMode) {
        print("${e.message}🔴");
      }
      return Right(
        Failure(message: e.message!),
      );
    }
  }

  Future<void> deleteUploadedImage(String downloadUrl) async {
    try {
      await _storage.refFromURL(downloadUrl).delete();
    } on str.FirebaseException catch (error, stackTrace) {
      debugPrint('Failed to clean up uploaded complaint photo: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> createNotification(NotificationModel model) async {
    try {
      await _db.collection(FP.notifications(eid)).doc(model.id).set(
            model.toMap(),
          );
    } catch (e) {
      print("👺 -- Error occured uploading meeting notification:  $e 👺 --");
    }
  }

  Future<void> sendPushNotification(
      String token, NotificationModel model) async {
    try {
      await _pushNotificationRepository.sendOneSignalNotification(
          targetUids: [token],
          title: model.title,
          body: model.details,
          route: AppRoutes.complaints,
          notificationId: model.id);
    } catch (e, stackTrace) {
      debugPrint('Failed to send complaint push notification: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<bool> softDeleteComplaint(String complaintId, String uid) async {
    try {
      final complaintRef = _db.collection(FP.complaints(eid)).doc(complaintId);
      final complaintSnapshot = await complaintRef.get(
        const GetOptions(source: Source.server),
      );
      if (!complaintSnapshot.exists) {
        throw StateError('The complaint no longer exists.');
      }

      final complaintData = complaintSnapshot.data()!;
      final workOrderRef = await ComplaintWorkOrderResolver.resolve(
        db: _db,
        estateId: eid,
        complaintId: complaintId,
        complaintData: complaintData,
      );
      final workOrder = workOrderRef == null
          ? null
          : await workOrderRef.get(
              const GetOptions(source: Source.server),
            );
      if (workOrder?.exists == true) {
        final status = workOrder?.data()?['status']?.toString();
        if (status != 'cancelled' && status != 'completed') {
          throw ComplaintHasActiveWorkOrderException();
        }
      }

      final closeMessageId = const Uuid().v4();
      final closedByResident = complaintData['user_id']?.toString() == uid;
      return await SafeFirestore.write(_db, (transaction) async {
        final latestComplaint = await transaction.get(complaintRef);
        if (!latestComplaint.exists) {
          throw StateError('The complaint no longer exists.');
        }
        final latestWorkOrder = workOrderRef == null
            ? null
            : await transaction.get(workOrderRef);
        if (latestWorkOrder != null && latestWorkOrder.exists) {
          final status = latestWorkOrder.data()?['status']?.toString();
          if (status != 'cancelled' && status != 'completed') {
            throw ComplaintHasActiveWorkOrderException();
          }
        }
        final latestStatus =
            latestComplaint.data()?['status']?.toString().toLowerCase();
        final didClose = latestStatus != StatusType.close.toLowerCase();
        transaction.update(complaintRef, {
          'deleted_for_uids': FieldValue.arrayUnion([uid]),
          'status': StatusType.close,
          'updated_at': Timestamp.now(),
        });
        if (didClose) {
          final messageRef =
            complaintRef.collection('conversations').doc(closeMessageId);
          transaction.set(messageRef, {
            'id': closeMessageId,
            'complaint_id': complaintId,
            'created_at': Timestamp.now(),
            'message': closedByResident
              ? 'system:closed_by_resident'
              : 'system:closed_by_manager',
            'image_url': '',
            'is_manger': !closedByResident,
            'uid': uid,
          });
          if (latestWorkOrder != null &&
              latestWorkOrder.exists &&
              workOrderRef != null) {
            transaction.update(workOrderRef, {
              'timeline_activity_at': FieldValue.serverTimestamp(),
            });
          }
        }
        return didClose;
      }, maxAttempts: 3);
    } catch (e, stackTrace) {
      log(e.toString());
      log(stackTrace.toString());
      rethrow;
    }
  }
}
