// ignore_for_file: avoid_print
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/failure.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as reader;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';

final termsRepositoryProvider = Provider<TermsRepository>((ref) {
  return TermsRepository(ref.read);
});

class TermsRepository {
  final reader.Reader _reader;
  TermsRepository(this._reader);

  static const String currentTermsVersion = "2026-08-11";

  FirebaseFirestore get _db => _reader(Dependency.database);

  static String _prefKey(String userId) => 'accepted_terms_$userId';

  /// Checks whether terms acceptance is recorded in SharedPreferences locally.
  Future<bool> hasAcceptedLocally(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_prefKey(userId)) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Saves local terms acceptance key for a specific user.
  static Future<void> saveLocalAcceptance(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey(userId), true);
    } catch (e) {
      print('Error saving local terms acceptance: $e');
    }
  }

  /// Clears the local terms acceptance key for a specific user.
  static Future<void> clearLocalAcceptance(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefKey(userId));
    } catch (e) {
      print('Error clearing local terms acceptance: $e');
    }
  }

  /// Persists Terms & Privacy Policy acceptance in Cloud Firestore,
  /// writes an immutable audit trail entry, and updates local SharedPreferences.
  Future<Either<Unit, Failure>> acceptTerms({
    required String estateId,
    required String userId,
    required String userName,
    required String userType,
  }) async {
    try {
      final now = FieldValue.serverTimestamp();
      final updates = <String, dynamic>{
        'accepted_terms': true,
        'accepted_terms_at': now,
        'terms_version': currentTermsVersion,
        'welcome_completed': true,
      };


      // 1. Update resident's estate-scoped doc in /estates/{estateId}/users/{userId}
      if (estateId.isNotEmpty) {
        try {
          await _db
              .collection(FP.users(estateId))
              .doc(userId)
              .set(updates, SetOptions(merge: true));
        } catch (e) {
          print('Estate resident terms update note: $e');
        }
      }

      // 2. Mirror update to global users collection
      try {
        await _db
            .collection(FP.usersGlobal)
            .doc(userId)
            .set(updates, SetOptions(merge: true));
      } catch (e) {
        print('Global user doc terms update note: $e');
      }

      // 3. Write immutable compliance audit log
      try {
        await _db.collection(FP.auditLogs(estateId)).add({
          'action': 'TERMS_AND_PRIVACY_ACCEPTED',
          'user_id': userId,
          'user_name': userName,
          'user_type': userType,
          'terms_version': currentTermsVersion,
          'timestamp': now,
          'platform': 'mobile',
        });
      } catch (e) {
        print('Audit log write error: $e');
      }

      // 4. Save to local SharedPreferences for zero-latency startup
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey(userId), true);

      return const Left(unit);
    } catch (e) {
      return Right(Failure(message: 'Failed to record acceptance: ${e.toString()}'));
    }
  }
}
