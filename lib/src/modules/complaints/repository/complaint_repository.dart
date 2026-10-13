// ignore_for_file: avoid_print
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
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/push_notifications/repository/push_notification_repository.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as read;
import 'package:firebase_storage/firebase_storage.dart' as str;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

final complaintRepositoryProvider = Provider(
  (ref) => ComplaintRepository(
    ref.read,
    PushNotificationRepository(ref.read),
  ),
);

class ComplaintRepository {
  final read.Reader _reader;
  final PushNotificationRepository _pushNotificationRepository;

  ComplaintRepository(this._reader, this._pushNotificationRepository);

  FirebaseFirestore get _db => _reader(Dependency.database);

  String get eid => _reader(estateProvider).estate.value!.estateId;
  str.FirebaseStorage get _storage => _reader(Dependency.storage);

  Stream<QuerySnapshot> get getComplaints => _db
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

  Stream<QuerySnapshot<ComplaintConversation>> getComplaintConversationById(String id, {int limit = 30}) => _db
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
      final result = await _db
          .collection(FP.complaints(eid))
          .doc(complaint.complaintId)
          .set(complaint.toMap());

      return Left(result);
    } on FirebaseException catch (e) {
      return Right(
        Failure(message: e.message!),
      );
    }
  }

  Future<Either<void, Failure>> updateComplaintDateTime(
      {required DateTime updatedAt, required String id}) async {
    FirebaseFirestore firestore = FirebaseFirestore.instance;
    CollectionReference complaintsCollection =
        firestore.collection(FP.complaints(eid));
    try {
      Map<String, dynamic> updateData = {
        'updated_at': updatedAt,
      };
      final result = await complaintsCollection.doc(id).update(updateData);

      return Left(result);
    } on FirebaseException catch (e) {
      return Right(Failure(message: e.message!));
    }
  }

  Future<Either<void, Failure>> updateComplaint(Complaint complaint) async {
    try {
      final result = await _db
          .collection(FP.complaints(eid))
          .doc(complaint.complaintId)
          .update(complaint.toMap());
      return Left(result);
    } on FirebaseException catch (e) {
      return Right(Failure(message: e.message!));
    }
  }

  Future<Either<void, Failure>> signOffComplaint(String complaintId, String userId) async {
    try {
      final result = await _db
          .collection(FP.complaints(eid))
          .doc(complaintId)
          .update({
        'status': StatusType.completed,
        'signed_off_by_resident_id': userId,
        'signed_off_at': Timestamp.now(),
      });

      try {
        final woRef = _db
            .collection('estates')
            .doc(eid)
            .collection('work_orders')
            .doc(complaintId);
        final woDoc = await woRef.get();
        await woRef.set({
          'status': 'completed',
          'completed_at': Timestamp.now(),
          'updated_at': Timestamp.now(),
          'activity_log': FieldValue.arrayUnion([
            {
              'type': 'signoff',
              'message': 'Resident signed off work order as completed.',
              'timestamp': Timestamp.now(),
              'author': 'Resident',
              'role': 'resident',
            }
          ]),
        }, SetOptions(merge: true));

        if (woDoc.exists) {

          final assetId = (woDoc.data())?['asset_id'] as String?;
          if (assetId != null && assetId.isNotEmpty) {
            final otherInProgress = await _db
                .collection('estates')
                .doc(eid)
                .collection('work_orders')
                .where('asset_id', isEqualTo: assetId)
                .where('status', isEqualTo: 'inProgress')
                .get();
            final hasOtherInProgress = otherInProgress.docs.any((doc) => doc.id != complaintId);
            final targetStatus = hasOtherInProgress ? 'maintenance' : 'active';

            await _db
                .collection('estates')
                .doc(eid)
                .collection('assets')
                .doc(assetId)
                .update({
              'status': targetStatus,
              'updated_at': DateTime.now().toIso8601String(),
            });
          }
        }
      } catch (_) {}

      return Left(result);
    } on FirebaseException catch (e) {
      return Right(Failure(message: e.message!));
    }
  }

  Future<Either<void, Failure>> createComplaintConversation(
      ComplaintConversation conversationConversation) async {
    try {
      final batch = _db.batch();

      final convoRef = _db
          .collection(FP.complaints(eid))
          .doc(conversationConversation.complaintId)
          .collection('conversations')
          .doc(conversationConversation.id);

      final parentRef = _db
          .collection(FP.complaints(eid))
          .doc(conversationConversation.complaintId);

      batch.set(convoRef, conversationConversation.toMap());
      batch.update(parentRef, {
        'updated_at': Timestamp.now(),
        'unread_count': FieldValue.increment(1),
        'last_sender_id': conversationConversation.uid,
      });

      await batch.commit();

      return const Left(null);
    } on FirebaseException catch (e) {
      return Right(
        Failure(message: e.message!),
      );
    }
  }

  Future<void> addComplaintConversation(
      ComplaintConversation conversation) async {
    try {
      await _db
          .collection(FP.complaints(eid))
          .doc(conversation.complaintId)
          .collection('conversations')
          .doc(conversation.id)
          .set(conversation.toMap());
    } catch (e, stackTrace) {
      log(e.toString());
      log(stackTrace.toString());
    }
  }

  Future<void> deleteComplaintConversation(String complaintId, String messageId) async {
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
        notificationId: model.id
      );
    } catch (e) {

    }
  }

  Future<void> softDeleteComplaint(String complaintId, String uid) async {
    try {
      await _db
          .collection(FP.complaints(eid))
          .doc(complaintId)
          .update({
        'deleted_for_uids': FieldValue.arrayUnion([uid]),
      });
    } catch (e, stackTrace) {
      log(e.toString());
      log(stackTrace.toString());
      rethrow;
    }
  }
}
