import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../utils/utils.dart';

final adRepositoryProvider = Provider((ref) => AdRpository(ref.read));

class AdRpository {
  final Reader _reader;

  AdRpository(this._reader);

  FirebaseFirestore get _db => _reader(Dependency.database);

  String get _eId => _reader(userProvider).user.value!.estateId;

  Stream<QuerySnapshot> get adStream => _db.collection('ads').snapshots();

  String get estateId => _reader(userProvider).user.value!.estateId;
}
