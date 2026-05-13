import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/polls.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as reader;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import '../../../common/model/failure.dart';
import '../../../common/providers.dart';
import 'package:firebase_storage/firebase_storage.dart' as str;

final pollRepositoryProvider =
    Provider<PollRepository>((ref) => PollRepository(ref.read));

class PollRepository {
  PollRepository(this._reader);

  final reader.Reader _reader;

  FirebaseFirestore get _db => _reader(Dependency.database);

  String get _eId => _reader(userProvider).user.value!.estateId;
  str.FirebaseStorage get _storage => _reader(Dependency.storage);

  Stream<QuerySnapshot> get getPolls => _db
      .collection(FP.polls(_eId))
      .where('estate_id', isEqualTo: _reader(userProvider).user.value!.estateId)
      .snapshots();

  Future<void> addUserToViewedUsersList(String pollId, String userId) async {
    try {
      final pollReference = _db.collection(FP.polls(_eId)).doc(pollId);

      final pollSnapshot = await pollReference.get();
      final data = pollSnapshot.data() as Map<String, dynamic>;

      List<dynamic> usersViewedList = (data['users_viewed']);

      // Check if the user ID is not already in the "users_viewed" list
      if (!usersViewedList.contains(userId)) {
        // Add the user ID to the list
        usersViewedList.add(userId);

        // Update the document with the new "users_viewed" list
        await pollReference.update({'users_viewed': usersViewedList});
      }
    } catch (e) {
      print('Error adding user to viewed users list: $e');
    }
  }


  Future<Either<void, Failure>> createPoll(Poll poll) async {
    try {
      final result = await _db.collection(FP.polls(_eId)).doc(poll.id).set(
            poll.toMap(),
          );
      return Left(result);
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        print("${e.message}🔴");
      }
      return Right(Failure(message: e.message!));
    }
  }

  Future<Either<void, Failure>> updatePoll(Poll poll) async {
    try {
      final result =
          await _db.collection(FP.polls(_eId)).doc(poll.id).update(poll.toMap());

      return Left(result);
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        print("${e.message}🔴");
      }
      return Right(Failure(message: e.message!));
    }
  }

  Future<Either<String, Failure>> uploadImage(File file, Poll poll) async {
    try {
      final snaphot =
          await _storage.ref().child('polls/${poll.id}').putFile(file);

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
}
