import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/estate.dart';
import 'package:filter_housing_management_app/src/utils/estate_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final estateProvider = StateNotifierProvider<EstateProvider, EstateState>(
  (ref) => EstateProvider(),
);

class EstateProvider extends StateNotifier<EstateState> {
  EstateProvider() : super(EstateState.initial());

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subscription;

  Future<Estate> getEstateById(String estateId) async {
    listenToEstate(estateId);
    try {
      final doc = await _db.collection(FP.estatesRoot).doc(estateId).get();
      if (!doc.exists || doc.data() == null) {
        throw Exception('Estate not found');
      }
      final estate = Estate.fromMap(doc.data()!);
      state = state.copyWith(estate: AsyncValue.data(estate));
      return estate;
    } catch (e, st) {
      state = state.copyWith(estate: AsyncValue.error(e, st));
      rethrow;
    }
  }

  void listenToEstate(String estateId) {
    _subscription?.cancel();
    _subscription = _db
        .collection(FP.estatesRoot)
        .doc(estateId)
        .snapshots()
        .listen(
      (snapshot) {
        if (snapshot.exists && snapshot.data() != null) {
          final estate = Estate.fromMap(snapshot.data()!);
          state = state.copyWith(estate: AsyncValue.data(estate));
        }
      },
      onError: (error, stackTrace) {
        state = state.copyWith(estate: AsyncValue.error(error, stackTrace));
        // Automatic reconnection retry
        Future.delayed(const Duration(seconds: 5), () {
          listenToEstate(estateId);
        });
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}