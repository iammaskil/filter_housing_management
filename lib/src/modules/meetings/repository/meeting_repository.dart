// ignore_for_file: avoid_print
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/failure.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/safe_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../common/model/meeting_model.dart';
import '../../../utils/utils.dart' as reader;

final meetingRepositoryProvider = Provider<MeetingRepository>(
  (ref) => MeetingRepository(ref.read),
);

class MeetingRepository {
  const MeetingRepository(this._reader);
  final reader.Reader _reader;

  FirebaseFirestore get _db => _reader(Dependency.database);

  String get _eId => _reader(userProvider).user.value!.estateId;

  Stream<QuerySnapshot> getMeetings() {
    return _db
        .collection(FP.meetings(_eId))
        .where("estate_id",
            isEqualTo: _reader(userProvider).user.value!.estateId)
        .snapshots();
  }

  Future<Either<void, Failure>> createMeeting(Meeting meeting) async {
    try {
      await SafeFirestore.setDoc(
        _db,
        _db.collection(FP.meetings(_eId)).doc(meeting.meetingId),
        meeting.toMap(),
      );

      return const Left(null);
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message));
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        print("${e.message}🔴");
      }
      return Right(Failure(message: e.message ?? 'Failed to schedule meeting'));
    }
  }
}
