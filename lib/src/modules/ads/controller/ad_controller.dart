import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/ads_model.dart';
import 'package:filter_housing_management_app/src/modules/ads/repository/ad_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final adControlllerProvider = Provider((ref) {
  final repository = ref.read(adRepositoryProvider);

  return AdController(repository);
});

class AdController {
  final AdRpository _repository;

  AdController(this._repository);

  Stream<QuerySnapshot> get adStream => _repository.adStream;

  List<AdsModel> sortList(List<AdsModel> ads) {
    final list = ads
        .where((element) => element.estateIds.contains(_repository.estateId))
        .toList();

    return list;
  }
}

