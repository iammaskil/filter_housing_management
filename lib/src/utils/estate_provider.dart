import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:filter_housing_management_app/src/utils/estate_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

final estateProvider = StateNotifierProvider<EstateProvider, EstateState>(
  (ref) => EstateProvider(),
);
class EstateProvider extends StateNotifier<EstateState>  {

  EstateProvider() : super(EstateState.initial());

  final FirebaseFirestore  _db = FirebaseFirestore.instance;

  Future<Estate>getEstateById(String estateId) async {
    try {
      final doc = await _db.collection('estate').doc(estateId).get();
      final estate = Estate.fromMap(doc.data()!);
      state = state.copyWith(estate: AsyncValue.data(estate));
      return estate;
    } catch (e, st) {
      state = state.copyWith(estate: AsyncValue.error(e, st));
      rethrow;
    }
  }
}