import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:firebase_storage/firebase_storage.dart' as str;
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

  FirebaseFirestore get _db => _reader(Dependency.database);
  str.FirebaseStorage get _storage => _reader(Dependency.storage);

  Stream<QuerySnapshot> get getUser => _db
      .collection('users')
      .where('uid', isEqualTo: _reader(userProvider).user.value!.uid)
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
}
