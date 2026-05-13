import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/token_model.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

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
      final CollectionReference tokens = _db.collection(FP.tokens(eId));
      final query = await tokens.where('uid', isEqualTo: userId).get();
      final id = const Uuid().v4();
      if (query.docs.isEmpty) {
        await tokens
            .doc(id)
            .set(TokenModel(uid: userId, token: fcmToken, tokenId: id).toMap());
      } else {
        for (final doc in query.docs) {
          final existingToken =
              TokenModel.fromMap(doc.data() as Map<String, dynamic>);
          if (existingToken.token != fcmToken) {
            // Update the FCM token if it's different
            await doc.reference.update({'token': fcmToken});
          }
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
      final CollectionReference tokens = _db.collection(FP.tokens(eId));
      final query = await tokens.where('uid', isEqualTo: userId).get();
      for (final doc in query.docs) {
        await doc.reference.delete();
      }
    } on FirebaseException catch (e) {
      print(e);
    }
  }
}
