// ignore_for_file: avoid_print
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/failure.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:filter_housing_management_app/src/common/services/device_session_service.dart';
import 'package:filter_housing_management_app/src/modules/terms/repository/terms_repository.dart';
import 'package:flutter/foundation.dart';
import '../../../common/providers.dart';
import '../../../common/firestore_paths.dart';
import '../../../utils/utils.dart' as reader;

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => AuthRepository(ref.read));

class ResidentResult {
  final Estate estate;
  final EstateUser user;
  final Failure? failure;
  final String? email;
  ResidentResult(
      {required this.estate, required this.user, this.failure, this.email});
}

/// Signals that a resident's account is deactivated and awaiting deletion.
/// If [canRestore] is true, the logged-in user themselves deactivated their
/// account and can restore it in the prompt. If false, their principal
/// deactivated the household and only the principal can restore it.
class DeactivatedResult {
  final EstateUser user;
  final bool canRestore;
  DeactivatedResult({required this.user, required this.canRestore});
}

class AuthRepository {
  const AuthRepository(this._reader);

  static Provider<AuthRepository> get provider => authRepositoryProvider;

  final reader.Reader _reader;

  FirebaseAuth get _auth => _reader(Dependency.auth);
  FirebaseFirestore get _db => _reader(Dependency.database);

  Future<Either<Estate, Failure>> getEstate({required String estateId}) async {
    try {
      final docList = await _db.collection(FP.estatesRoot).get();

      final estateList =
          docList.docs.map((estate) => Estate.fromMap(estate.data())).toList();

      final estate = estateList.firstWhere(
        (estate) => estate.estateId == estateId,
      );
      return Left(estate);
    } catch (e) {
      print(Failure(message: e.toString()));
      return Right(Failure(message: e.toString()));
    }
  }

  Future<List<Estate>?> getEstateList() async {
    try {
      final docList = await _db.collection(FP.estatesRoot).get();

      final estateList =
          docList.docs.map((estate) => Estate.fromMap(estate.data())).toList();
      return estateList;
    } catch (e) {
      print('ESTATE ERROR : $e');

      return null;
    }
  }

  Future<Either<List<EstateUser>, Failure>> getUsersList() async {
    try {
      final docList = await _db
          .collection(FP.usersGlobal)
          .where('user_type', isEqualTo: 'user')
          .get();

      final estateList =
          docList.docs.map((user) => EstateUser.fromMap(user.data())).toList();
      return Left(estateList);
    } catch (e) {
      print(Failure(message: e.toString()));
      return Right(
        Failure(
          message: e.toString(),
        ),
      );
    }
  }

  Future<Either<ResidentResult, Failure>> validateUser({
    required String phoneNumber,
    required String password,
  }) async {
    try {
      final estates = await getEstateList();
      final userResult = await getUsersList();

      if (estates == null) return Right(Failure(message: 'An error occurred'));

      // Find user by phone
      final users = userResult.fold((u) => u, (_) => <EstateUser>[]);
      EstateUser? user;
      try {
        user = users.firstWhere((u) => u.phoneNumber == phoneNumber);
      } catch (_) {
        return Right(Failure(message: 'Wrong phone number'));
      }

      final email = user.email;
      if (email == null) {
        return Right(Failure(message: 'Email not found for user'));
      }

      // ── Deactivation check ─────────────────────────────────────────────
      if (user.isDeactivated) {
        bool canRestore;
        if (!user.isMember) {
          // Principal or standalone — they triggered it themselves
          canRestore = true;
        } else {
          // Member — check if their principal also deactivated
          final principalDoc = await _db
              .collection(FP.users(user.estateId))
              .doc(user.principalResidentId)
              .get();
          final principalDeactivated = principalDoc.exists &&
              (principalDoc.data()!['is_deactivated'] as bool? ?? false);
          canRestore = !principalDeactivated;
        }
        final estate = estates.firstWhere((e) => e.estateId == user!.estateId);
        return Left(ResidentResult(
          estate: estate,
          user: user,
          email: email,
          failure: Failure(
            message: canRestore
                ? 'account_deactivated_restorable'
                : 'account_deactivated_principal',
          ),
        ));
      }
      // ──────────────────────────────────────────────────────────────────

      final estate = estates.firstWhere((e) => e.estateId == user!.estateId);
      if (estate.activated) {
        return Left(ResidentResult(
            estate: estate, user: user, email: email, failure: null));
      } else {
        return Right(Failure(message: 'Estate has been deactivated'));
      }
    } catch (e) {
      if (e is StateError) return Right(Failure(message: 'Wrong phone number'));
      return Right(Failure(message: e.toString()));
    }
  }

  Future<Either<ResidentResult, Failure>> authenticate({
    required String phoneNumber,
    required String password,
  }) async {
    try {
      final userResult =
          await validateUser(phoneNumber: phoneNumber, password: password);

      return userResult.fold((residentResult) async {
        final email = residentResult.email!;

        try {
          final credential = await _auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
          final estateResult =
              await getEstate(estateId: residentResult.estate.estateId);

          if (credential.user != null) {
            return Left(
              ResidentResult(
                estate: estateResult.fold(
                  (estate) => estate,
                  (failure) => throw Exception('Estate not found'),
                ),
                user: residentResult.user,
                failure: null,
              ),
            );
          }
        } catch (e) {
          if (e is FirebaseAuthException) {
            if (e.code == 'wrong-password') {
              return Right(Failure(message: 'Wrong password'));
            }
          }
          return Right(Failure(message: 'Authentication failed'));
        }

        return Right(Failure(message: 'Authentication failed'));
      }, (failure) {
        return Right(Failure(message: failure.message));
      });
    } catch (e) {
      return Right(Failure(message: e.toString()));
    }
  }

  Future<void> saveToken(String estateId, String userId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('estate_id', estateId);
    await prefs.setString('user_id', userId);
  }

  Future<void> removeToken() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    // Attempt to delete token from backend before removing from prefs
    final estateId = prefs.getString('estate_id');
    final userId = prefs.getString('user_id');
    if (estateId != null && userId != null) {
      try {
        await _db.collection(FP.tokens(estateId)).doc(userId).delete();
      } catch (_) {}
    }

    if (userId != null) {
      await TermsRepository.clearLocalAcceptance(userId);
    }

    await prefs.remove('estate_id');
    await prefs.remove('user_id');
  }

  /// check the list of numbers if it's there
  /// phone number available +
  /// get the user type user
  /// check the password if it mayches any estate password
  /// if(phoneNumberExists && userType.isUser){
  ///   if(passwordMatchAnEstate){
  ///   authenticate as estate management admin
  /// }
  /// }else if {phoneNumberEcists && userType.isSecurity}}
  /// {
  /// if(passwordMatchAnUser){
  /// authenticate as estateMan
  /// }
  /// }

  Future<void> signOut({bool clearServerActiveDevice = true}) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id') ?? _auth.currentUser?.uid;
      if (userId != null && clearServerActiveDevice) {
        try {
          final deviceService = DeviceSessionService();
          final localDeviceId = await deviceService.getDeviceId();
          final userDoc = await _db.collection('users').doc(userId).get();
          final serverActiveDeviceId =
              userDoc.data()?['active_device_id'] as String?;

          // ONLY clear in Firestore if this device is the one currently recorded as active!
          if (serverActiveDeviceId != null &&
              serverActiveDeviceId == localDeviceId) {
            await _db.collection('users').doc(userId).update({
              'active_device_id': null,
              'active_device_name': null,
            });
            debugPrint('✅ Cleared active device in Firestore for user $userId');
          } else {
            debugPrint(
                'ℹ️ Skipped clearing active device: local ($localDeviceId) != server ($serverActiveDeviceId)');
          }
        } catch (e) {
          debugPrint('Error clearing active device in Firestore users: $e');
        }
      }
      OneSignal.logout();
    } catch (e) {
      debugPrint('Error during auth repository sign out: $e');
    }

    await removeToken();
    return _auth.signOut();
  }
}
