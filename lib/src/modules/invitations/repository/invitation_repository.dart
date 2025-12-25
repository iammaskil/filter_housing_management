import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/failure.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as reader;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';

final invitationRepositoryProvider = Provider(
  (ref) => InvitationRepository(ref.read),
);

class InvitationRepository {
  final reader.Reader _reader;

  InvitationRepository(this._reader);

  FirebaseFirestore get _db => _reader(Dependency.database);

  Stream<QuerySnapshot> get invitationStream => _db
      .collection('invitations')
      .where(
        "user_id",
        isEqualTo: _reader(userProvider).user.value!.uid,
      )
      .snapshots();

  Stream<QuerySnapshot> get invitationCodes => _db
      .collection('invite_codes')
      .where(
        "resident_id",
        isEqualTo: _reader(userProvider).user.value!.uid,
      )
      .snapshots();

  Future<Either<void, Failure>> createMInvite(Invite multipleInvite) async {
    try {
      final result =
          await _db.collection('invitations').doc(multipleInvite.inviteId).set(
                multipleInvite.toMap(),
              );
      return Left(result);
    } on FirebaseException catch (e) {
      return Right(
        Failure(
          message: e.message!,
        ),
      );
    }
  }

  Future<Either<void, Failure>> updateInvite(Invite multipleInvite) async {
    try {
      final result = await _db
          .collection('invitations')
          .doc(multipleInvite.inviteId)
          .update(
            multipleInvite.toMap(),
          );
      return Left(result);
    } on FirebaseException catch (e) {
      return Right(
        Failure(
          message: e.message!,
        ),
      );
    }
  }

  Future<Either<String, Failure>> createInviteCode(
      InviteCode inviteCode) async {
    try {
      final code = await _generateUnique6DigitCode();
      final inviteCodeWithUnique =
          inviteCode.copyWith(code: code, id: const Uuid().v4());
      final result =
          await _db.collection('invite_codes').doc(inviteCodeWithUnique.id).set(
                inviteCodeWithUnique.toMap(),
              );
      return Left(inviteCodeWithUnique.code);
    } on FirebaseException catch (e) {
      return Right(
        Failure(
          message: e.message!,
        ),
      );
    }
  }

  Future<String> _generateUnique6DigitCode() async {
    final collection = FirebaseFirestore.instance.collection('invite_codes');

    // Generate a random 6-digit code.
    final code = _generateRandom6DigitCode();

    // Check if the code already exists in the firestore collection.
    final document = await collection.doc(code).get();
    if (document.exists && document['code'] == code) {
      // If the code already exists, generate a new code and try again.
      return _generateUnique6DigitCode();
    } else {
      return code;
    }
  }

  String _generateRandom6DigitCode() {
    final rng = Random();
    // Generate a random number between 100000 and 999999.
    final number = rng.nextInt(900000) + 100000;

    // Convert the number to a string of 6 digits.
    return number.toString().padLeft(6, '0');
  }
}
