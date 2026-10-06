// ignore_for_file: avoid_print
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/token_model.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final tokenRepositoryProvider = Provider((ref) => TokenRepository(ref.read));

class TokenRepository {
  final Reader _reader;
  TokenRepository(this._reader);

  FirebaseFirestore get _db => _reader(Dependency.database);

  String? get _eId => _reader(estateProvider).estate.valueOrNull?.estateId;

  Future<void> addTokenIfNotExists(String userId, String fcmToken) async {
    final eId = _eId;
    if (eId == null) return; // Estate not yet loaded
    try {
      final docRef = _db.collection(FP.tokens(eId)).doc(userId);
      final existing = await docRef.get();
      if (!existing.exists) {
        await docRef.set(TokenModel(
          uid: userId,
          token: fcmToken,
          tokenId: userId,
        ).toMap());
      } else {
        final data = existing.data();
        if (data != null && data['token'] != fcmToken) {
          await docRef.update({'token': fcmToken});
        }
      }
    } on FirebaseException catch (e) {
      print(e);
    }
  }

  Future<void> removeToken(String userId) async {
    final eId = _eId;
    if (eId == null) return; // Estate not yet loaded
    try {
      await _db.collection(FP.tokens(eId)).doc(userId).delete();
    } on FirebaseException catch (e) {
      print(e);
    }
  }
}
