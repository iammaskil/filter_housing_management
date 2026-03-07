import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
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
  // str.FirebaseStorage get _storage => _reader(Dependency.storage);

  Stream<QuerySnapshot> get getUser => _db
      .collection('users')
      .where('uid', isEqualTo: _reader(userProvider).user.value?.uid)
      .snapshots();

  Future<Either<void, Failure>> updateEstate(EstateUser model) async {
    try {
      final result =
          await _db.collection('users').doc(model.uid).update(model.toMap());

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

  // Request account deletion
  Future<Either<Failure, void>> requestAccountDeletion() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return Left(Failure(message: 'No user logged in'));
      }

      final estateUser = _reader(userProvider).user.value!;

      await _db.collection('deletion_requests').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email,
        'estateId': estateUser.estateId,
        'name': estateUser.name,
        'requestedAt': FieldValue.serverTimestamp(),
        'status': 'pending',
        'scheduledDeletionAt':
            DateTime.now().add(const Duration(days: 30)).toIso8601String(),
      });

      return const Right(null);
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        print("${e.message}🔴");
      }
      return Left(
          Failure(message: e.message ?? 'Failed to submit deletion request'));
    } catch (e) {
      if (kDebugMode) {
        print("$e🔴");
      }
      return Left(Failure(message: 'Failed to submit deletion request'));
    }
  }
}
