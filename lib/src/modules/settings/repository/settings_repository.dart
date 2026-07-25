import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
// import 'package:firebase_storage/firebase_storage.dart' as str;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import '../../../common/model/failure.dart';
import '../../../common/providers.dart';
import '../../../utils/utils.dart' as reader;

final settingRepositoryProvider =
    Provider<SettingsRepository>((ref) => SettingsRepository(ref.read));

class SettingsRepository {
  SettingsRepository(this._reader);

  final reader.Reader _reader;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  FirebaseFirestore get _db => _reader(Dependency.database);

  String? get _eId => _reader(userProvider).user.value?.estateId;

  /// Returns the estate ID, throwing only if definitely needed for a write operation.
  String get _eIdRequired {
    final id = _eId;
    if (id == null) throw Exception('Estate ID is null — user not yet loaded');
    return id;
  }

  Stream<QuerySnapshot> get getUser {
    final estateId = _eId;
    final uid = _reader(userProvider).user.value?.uid;
    if (estateId == null || uid == null) return const Stream.empty();
    return _db
        .collection(FP.users(estateId))
        .where('uid', isEqualTo: uid)
        .snapshots();
  }

  Future<Either<void, Failure>> updateEstate(EstateUser model) async {
    try {
      final result =
      await _db.collection(FP.users(_eIdRequired)).doc(model.uid).update(model.toMap());

      return Left(result);
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        print("${e.message}🔴");
      }
      return Right(Failure(message: e.message!));
    }
  }

  // Send password reset email
  Future<Either<Failure, void>> sendPasswordResetEmail({
    required String email,
  }) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return const Right(null);
    } on FirebaseAuthException catch (e) {
      String errorMessage;

      switch (e.code) {
        case 'user-not-found':
          errorMessage = 'No user found for that email.';
        case 'invalid-email':
          errorMessage = 'Invalid email address';
        case 'too-many-requests':
          errorMessage = 'Too many requests. Please try again later.';
        default:
          errorMessage = e.message ?? 'Failed to send reset email';
      }

      return Left(Failure(message: errorMessage));
    } catch (e) {
      if (kDebugMode) {
        print("$e🔴");
      }
      return Left(Failure(message: 'Failed to send reset email'));
    }
  }

  // reauthenticate user
  Future<Either<Failure, void>> reauthenticateUser(
      String currentPassword, String newPassword) async {
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) {
        return Left(Failure(message: 'No user logged in'));
      }

      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await updatePassword(newPassword);
      return const Right(null);
    } on FirebaseAuthException catch (e) {
      String errorMessage;

      switch (e.code) {
        case 'wrong-password':
          errorMessage = 'Current password is incorrect';
        case 'user-mismatch':
          errorMessage = 'Authentication error. Please try again.';
        case 'invalid-credential':
          errorMessage = 'Invalid credentials. Please check your password.';
        default:
          errorMessage = e.message ?? 'Authentication failed';
      }

      return Left(Failure(message: errorMessage));
    } catch (e) {
      if (kDebugMode) {
        print("$e🔴");
      }
      return Left(
          Failure(message: 'An error occurred during reauthentication'));
    }
  }

  // update password
  Future<Either<Failure, void>> updatePassword(String newPassword) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return Left(Failure(message: 'No user logged in'));
      }

      await user.updatePassword(newPassword);
      return const Right(null);
    } on FirebaseAuthException catch (e) {
      String errorMessage;

      switch (e.code) {
        case 'weak-password':
          errorMessage = 'The password provided is too weak.';
        case 'requires-recent-login':
          errorMessage = 'Please reauthenticate and try again.';
        default:
          errorMessage = e.message ?? 'Failed to update password';
      }

      return Left(Failure(message: errorMessage));
    } catch (e) {
      if (kDebugMode) {
        print("$e🔴");
      }
      return Left(Failure(message: 'Failed to update password'));
    }
  }

  // Request account deletion (30-day grace period, resident-initiated)
  Future<Either<Failure, void>> requestAccountDeletion() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return Left(Failure(message: 'No user logged in'));

      final estateUser = _reader(userProvider).user.value!;

      // Check for unpaid payments or rent before deactivation
      final paymentDoc = await _db.collection(FP.residentPayments(_eIdRequired)).doc(user.uid).get();
      if (paymentDoc.exists && paymentDoc.data() != null) {
        final status = paymentDoc.data()!['payment_status'] as String?;
        if (status == 'unpaid' || status == 'restricted' || status == 'overdue') {
          return Left(Failure(message: 'Please settle your outstanding estate dues before requesting account deletion.'));
        }
      }

      final rentDoc = await _db.collection(FP.residentRent(_eIdRequired)).doc(user.uid).get();
      if (rentDoc.exists && rentDoc.data() != null) {
        final status = rentDoc.data()!['payment_status'] as String?;
        if (status == 'unpaid' || status == 'restricted' || status == 'overdue') {
          return Left(Failure(message: 'Please settle your outstanding rent dues before requesting account deletion.'));
        }
      }

      // Check for unpaid one-time or optional bills
      try {
        final billsSnap = await _db.collection(FP.oneTimeBills(_eIdRequired)).get();
        for (final doc in billsSnap.docs) {
          final bill = OneTimeBill.fromMap(doc.data());
          if (bill.isActive &&
              bill.appliesToResident(
                  residentId: user.uid, streetName: estateUser.blockOrStreetName) &&
              !bill.isPaidByResident(user.uid)) {
            return Left(Failure(
                message:
                    'Please settle your outstanding bill ("${bill.title}") before requesting account deletion.'));
          }
        }
      } catch (e) {
        if (kDebugMode) print('Error checking bills: $e🔴');
      }

      final batch = _db.batch();
      final now = Timestamp.now();

      // 1. Mark this resident as deactivated
      batch.update(_db.collection(FP.users(_eIdRequired)).doc(user.uid), {
        'is_deactivated': true,
        'deactivated_at': now,
      });

      // 2. Block their active cards
      final myCards = await _db
          .collection(FP.activeCards)
          .where('user_id', isEqualTo: user.uid)
          .get();
      for (final card in myCards.docs) {
        batch.update(card.reference, {'is_blocked': true});
      }

      // 3. If principal, deactivate and block all member accounts + cards
      if (estateUser.isPrincipal && estateUser.unitMembers != null) {
        for (final memberId in estateUser.unitMembers!) {
          batch.update(_db.collection(FP.users(_eIdRequired)).doc(memberId), {
            'is_deactivated': true,
            'deactivated_at': now,
          });
          final memberCards = await _db
              .collection(FP.activeCards)
              .where('user_id', isEqualTo: memberId)
              .get();
          for (final card in memberCards.docs) {
            batch.update(card.reference, {'is_blocked': true});
          }
        }
      }

      await batch.commit();
      await _auth.signOut();
      return const Right(null);
    } on FirebaseException catch (e) {
      if (kDebugMode) print('${e.message}🔴');
      return Left(Failure(message: e.message ?? 'Failed to submit deletion request'));
    } catch (e) {
      if (kDebugMode) print('$e🔴');
      return Left(Failure(message: 'Failed to submit deletion request'));
    }
  }

  // Restore a deactivated account (resident logs back in within 30 days)
  Future<Either<Failure, void>> restoreDeactivatedAccount({
    required String uid,
    String? estateId,
  }) async {
    try {
      final targetEstateId = estateId ?? _eId;
      if (targetEstateId == null || targetEstateId.isEmpty) {
        return Left(Failure(message: 'Estate ID not provided for account restoration.'));
      }

      final batch = _db.batch();
      final userDoc =
          await _db.collection(FP.users(targetEstateId)).doc(uid).get();
      if (!userDoc.exists) return Left(Failure(message: 'Account does not exist'));

      final estateUser = EstateUser.fromMap(userDoc.data()!);

      // 1. Restore this resident
      batch.update(_db.collection(FP.users(targetEstateId)).doc(uid), {
        'is_deactivated': false,
        'deactivated_at': null,
      });

      // 2. Unblock their active cards
      final myCards = await _db
          .collection(FP.activeCards)
          .where('user_id', isEqualTo: uid)
          .get();
      for (final card in myCards.docs) {
        batch.update(card.reference, {'is_blocked': false});
      }

      // 3. If principal, restore all members + cards
      if (estateUser.isPrincipal && estateUser.unitMembers != null) {
        for (final memberId in estateUser.unitMembers!) {
          batch.update(_db.collection(FP.users(targetEstateId)).doc(memberId), {
            'is_deactivated': false,
            'deactivated_at': null,
          });
          final memberCards = await _db
              .collection(FP.activeCards)
              .where('user_id', isEqualTo: memberId)
              .get();
          for (final card in memberCards.docs) {
            batch.update(card.reference, {'is_blocked': false});
          }
        }
      }

      await batch.commit();
      return const Right(null);
    } on FirebaseException catch (e) {
      if (kDebugMode) print('${e.message}🔴');
      return Left(Failure(message: e.message ?? 'Failed to restore account'));
    } catch (e) {
      if (kDebugMode) print('$e🔴');
      return Left(Failure(message: 'Failed to restore account'));
    }
  }
}

