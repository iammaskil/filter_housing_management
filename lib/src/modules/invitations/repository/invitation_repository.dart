import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/failure.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as reader;
import 'package:filter_housing_management_app/src/utils/safe_firestore.dart';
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

  String get _eId => _reader(userProvider).user.value!.estateId;

  Stream<QuerySnapshot> get invitationStream => _db
      .collection(FP.invitations(_eId))
      .where(
        "user_id",
        isEqualTo: _reader(userProvider).user.value!.uid,
      )
      .snapshots();

  Stream<QuerySnapshot> get invitationCodes => _db
      .collection(FP.inviteCodes(_eId))
      .where(
        "resident_id",
        isEqualTo: _reader(userProvider).user.value!.uid,
      )
      .snapshots();

  Future<Either<void, Failure>> createMInvite(Invite multipleInvite) async {
    try {
      await SafeFirestore.setDoc(
        _db,
        _db.collection(FP.invitations(_eId)).doc(multipleInvite.inviteId),
        multipleInvite.toMap(),
      );
      return const Left(null);
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message));
    } on FirebaseException catch (e) {
      return Right(
        Failure(
          message: e.message ?? 'Failed to create invitation',
        ),
      );
    }
  }

  /// Atomically creates the invitation document and the access code document
  /// in a single transaction so that an invitation is never created without an access code.
  Future<Either<InviteCode, Failure>> createInviteWithCode({
    required Invite invite,
    required InviteCode inviteCodeTemplate,
  }) async {
    try {
      final code = await _generateUnique6DigitCode();
      final inviteCode = inviteCodeTemplate.copyWith(
        code: code,
        id: const Uuid().v4(),
        inviteId: invite.inviteId,
      );

      final inviteRef =
          _db.collection(FP.invitations(_eId)).doc(invite.inviteId);
      final codeRef =
          _db.collection(FP.inviteCodes(_eId)).doc(inviteCode.id);

      await SafeFirestore.write(_db, (tx) async {
        tx.set(inviteRef, invite.toMap());
        tx.set(codeRef, inviteCode.toMap());
      });

      return Left(inviteCode);
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message));
    } on FirebaseException catch (e) {
      return Right(
        Failure(message: e.message ?? 'Failed to create invitation'),
      );
    } catch (e) {
      return Right(Failure(message: e.toString()));
    }
  }

  Future<Either<void, Failure>> updateInvite(Invite multipleInvite) async {
    try {
      await SafeFirestore.updateDoc(
        _db,
        _db.collection(FP.invitations(_eId)).doc(multipleInvite.inviteId),
        multipleInvite.toMap(),
      );
      return const Left(null);
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message));
    } on FirebaseException catch (e) {
      return Right(
        Failure(
          message: e.message ?? 'Failed to update invitation',
        ),
      );
    }
  }

  Future<Either<void, Failure>> deleteInvitation(String inviteId) async {
    try {
      await SafeFirestore.deleteDoc(
        _db,
        _db.collection(FP.invitations(_eId)).doc(inviteId),
      );
      return const Left(null);
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message));
    } on FirebaseException catch (e) {
      return Right(Failure(message: e.message ?? 'Failed to delete invitation'));
    }
  }

  /// Sets still_valid = false on every InviteCode linked to [inviteId].
  Future<void> invalidateInviteCode(String inviteId) async {
    try {
      final snap = await _db
          .collection(FP.inviteCodes(_eId))
          .where('invite_id', isEqualTo: inviteId)
          .get();
      if (snap.docs.isNotEmpty) {
        await SafeFirestore.write(_db, (tx) async {
          for (final doc in snap.docs) {
            tx.update(doc.reference, {'still_valid': false});
          }
        });
      }
    } catch (_) {}
  }

  // Future<Either<String, Failure>> createInviteCode(
  //     InviteCode inviteCode) async {
  //   try {
  //     final code = await _generateUnique6DigitCode();
  //     final inviteCodeWithUnique =
  //         inviteCode.copyWith(code: code, id: const Uuid().v4());
  //     await SafeFirestore.setDoc(
  //       _db,
  //       _db.collection(FP.inviteCodes(_eId)).doc(inviteCodeWithUnique.id),
  //       inviteCodeWithUnique.toMap(),
  //     );
  //     return Left(inviteCodeWithUnique.code);
  //   } on NetworkException catch (e) {
  //     return Right(Failure(message: e.message));
  //   } on FirebaseException catch (e) {
  //     return Right(
  //       Failure(
  //         message: e.message ?? 'Failed to generate invite code',
  //       ),
  //     );
  //   }
  // }

  Future<String> _generateUnique6DigitCode() async {
    final collection =
        FirebaseFirestore.instance.collection(FP.inviteCodes(_eId));

    // Generate a random 6-digit code.
    final code = _generateRandom6DigitCode();

    // Check if the code already exists in the firestore collection.
    final query =
        await collection.where('code', isEqualTo: code).limit(1).get();
    if (query.docs.isNotEmpty) {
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

  Future<Either<void, Failure>> updateAllowExitScan(
      String inviteId, bool allow) async {
    try {
      await SafeFirestore.updateDoc(
        _db,
        _db.collection(FP.invitations(_eId)).doc(inviteId),
        {'allow_exit_scan': allow},
      );
      return const Left(null);
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message));
    } on FirebaseException catch (e) {
      return Right(Failure(message: e.message ?? 'Update failed'));
    }
  }

  /// Resident-initiated exit: marks the guest as exited without a gate scan.
  /// For one-time invites, sets [outTime] and [isForceExited] on the root doc.
  /// For multiple invites, updates the specific guest entry inside [guests].
  Future<Either<void, Failure>> forceExitGuest(
    Invite invite, {
    String? guestId,
  }) async {
    try {
      final now = DateTime.now();
      final isMultiple = invite.type == InviteType.multiple;

      if (isMultiple && guestId != null) {
        final updatedGuests = (invite.guests ?? []).map((g) {
          if (g.id == guestId) {
            return g.copyWith(
              outTime: now,
              isForceExited: true,
            );
          }
          return g;
        }).toList();
        await SafeFirestore.updateDoc(
          _db,
          _db.collection(FP.invitations(_eId)).doc(invite.inviteId),
          {'guests': updatedGuests.map((g) => g.toMap()).toList()},
        );
      } else {
        await SafeFirestore.updateDoc(
          _db,
          _db.collection(FP.invitations(_eId)).doc(invite.inviteId),
          {
            'out_time': Timestamp.fromDate(now),
            'is_force_exited': true,
            'allow_exit_scan': false,
          },
        );
      }
      return const Left(null);
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message));
    } on FirebaseException catch (e) {
      return Right(Failure(message: e.message ?? 'Update failed'));
    }
  }
}
