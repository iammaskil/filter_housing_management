import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/modules/settings/state/seetings_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../repository/settings_repository.dart';

final settingsControllerProvider =
    StateNotifierProvider<SettingsController, SettingsState>((ref) {
  final estateRepo = ref.read(settingRepositoryProvider);
  return SettingsController(estateRepo);
});

class SettingsController extends StateNotifier<SettingsState> {
  final SettingsRepository _repository;

  SettingsController(this._repository)
      : super(
          SettingsState(
            const AsyncValue.loading(),
            SettingsLoadingState.idle,
          ),
        );

  Stream<QuerySnapshot> get residentStream => _repository.getUser;

  Future<void> updateResidentInfo(
      EstateUser estate, BuildContext context) async {
    state =
        SettingsState(const AsyncValue.loading(), SettingsLoadingState.loading);
    final result = await _repository.updateEstate(estate);
    state = SettingsState(
      result.fold(
        (_) {
          context.pop();
          return AsyncValue.data(estate);
        },
        (failure) => AsyncValue.error(failure.message, StackTrace.current),
      ),
      SettingsLoadingState.idle,
    );
  }

 

  void updateResidentValue(EstateUser user) {
    state = SettingsState(
      AsyncValue.data(user),
      SettingsLoadingState.idle,
    );
  }
}
