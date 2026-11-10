// ignore_for_file: avoid_print
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/email_change_request.dart';
import 'package:filter_housing_management_app/src/utils/safe_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

final emailChangeStreamProvider =
    StreamProvider.family<EmailChangeRequest?, String>((ref, uid) {
  if (uid.isEmpty) return Stream.value(null);
  return FirebaseFirestore.instance
      .collection(FP.emailChangeRequests)
      .doc(uid)
      .snapshots()
      .map((doc) {
    if (!doc.exists || doc.data() == null) return null;
    return EmailChangeRequest.fromMap(doc.data()!, doc.id);
  });
});

final emailChangeControllerProvider =
    StateNotifierProvider<EmailChangeController, bool>((ref) {
  return EmailChangeController();
});

class EmailChangeController extends StateNotifier<bool> {
  EmailChangeController() : super(false);

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<Either<void, String>> submitEmailChangeRequest({
    required String uid,
    required String estateId,
    required String estateName,
    required String userName,
    required String userPhone,
    required String currentEmail,
    required String newEmail,
    required String reason,
  }) async {
    state = true;
    try {
      final trimmedNewEmail = newEmail.trim().toLowerCase();
      final trimmedCurrentEmail = currentEmail.trim().toLowerCase();

      if (trimmedNewEmail == trimmedCurrentEmail) {
        state = false;
        return const Right('New email cannot be identical to your current email.');
      }

      final requestData = {
        'id': uid,
        'uid': uid,
        'estate_id': estateId,
        'estate_name': estateName,
        'user_name': userName,
        'user_phone': userPhone,
        'current_email': currentEmail.trim(),
        'new_email': trimmedNewEmail,
        'reason': reason.trim(),
        'status': 'pending',
        'user_type': 'user',
        'submitted_at': FieldValue.serverTimestamp(),
        'rejection_reason': null,
        'reviewed_at': null,
        'reviewed_by': null,
      };

      // 2. Post notice for Super Admin
      List<String> adminUids = [];
      try {
        final adminQuery = await _db
            .collection('users')
            .where('user_type', isEqualTo: 'admin')
            .get();
        adminUids = adminQuery.docs.map((doc) => doc.id).toList();
      } catch (e) {
        print('Failed to query admin UIDs: $e');
      }

      final noticeId = 'email_req_$uid';
      final noticeData = {
        'id': noticeId,
        'title': 'Resident Email Change Request',
        'details':
            '$userName ($currentEmail) from $estateName has requested to change their email to $trimmedNewEmail.',
        'notification_type': 'email_change_request',
        'target_uid': adminUids,
        'users_viewed': <String>[],
        'estate_id': estateId,
        'source': 'resident',
        'target_id': uid,
        'status': 'pending',
        'user_name': userName,
        'user_phone': userPhone,
        'current_email': currentEmail.trim(),
        'old_email': currentEmail.trim(),
        'new_email': trimmedNewEmail,
        'reason': reason.trim(),
        'created_date': FieldValue.serverTimestamp(),
      };

      // 3. Atomically save request doc and admin notice doc with server timeout
      final reqRef = _db.collection(FP.emailChangeRequests).doc(uid);
      final noticeRef = _db.collection(FP.adminNotices).doc(noticeId);

      await SafeFirestore.write(_db, (tx) async {
        tx.set(reqRef, requestData, SetOptions(merge: true));
        tx.set(noticeRef, noticeData, SetOptions(merge: true));
      });

      state = false;
      return const Left(null);
    } catch (e) {
      state = false;
      return Right('Failed to submit request: $e');
    }
  }

  Future<Either<void, String>> cancelEmailChangeRequest(String uid) async {
    state = true;
    try {
      final noticeId = 'email_req_$uid';
      await SafeFirestore.write(_db, (tx) async {
        tx.delete(_db.collection(FP.emailChangeRequests).doc(uid));
        tx.delete(_db.collection(FP.adminNotices).doc(noticeId));
      });
      state = false;
      return const Left(null);
    } catch (e) {
      state = false;
      return Right('Failed to cancel request: $e');
    }
  }
}
