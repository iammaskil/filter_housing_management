// ignore_for_file: avoid_print
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/modules/settings/state/seetings_state.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../repository/settings_repository.dart';

final settingsControllerProvider =
    StateNotifierProvider<SettingsController, SettingsState>((ref) {
  final estateRepo = ref.read(settingRepositoryProvider);
  return SettingsController(estateRepo);
});
final passwordResetStateProvider =
    StateNotifierProvider<PasswordResetController, PasswordResetState>(
  (ref) => PasswordResetController(ref.read),
);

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

  Future<bool> requestAccountDeletion(BuildContext context) async {
    state = SettingsState(state.user, SettingsLoadingState.loading);
    final result = await _repository.requestAccountDeletion();
    state = SettingsState(state.user, SettingsLoadingState.idle);
    return result.fold(
      (failure) {
        showErrorSnack(context: context, errorMessage: failure.message);
        return false;
      },
      (_) => true,
    );
  }
}

class PasswordResetController extends StateNotifier<PasswordResetState> {
  final Reader _read;

  PasswordResetController(this._read) : super(PasswordResetState());

  Future<void> sendPasswordResetEmail(String email) async {
    state = state.copyWith(isLoading: true, error: null);

    final result = await _read(settingRepositoryProvider)
        .sendPasswordResetEmail(email: email);

    result.fold(
      (failure) {
        state = state.copyWith(
          isLoading: false,
          error: failure.message,
        );
      },
      (_) {
        state = state.copyWith(
          isLoading: false,
          isEmailSent: true,
        );
      },
    );
  }

  // reauhthenticate user before allowing password change
  Future<void> reauthenticateUser(
      BuildContext context, String currentPassword, String newPassword) async {
    state = state.copyWith(isLoading: true, error: null);
    print(state.isLoading);
    final result = await _read(settingRepositoryProvider)
        .reauthenticateUser(currentPassword, newPassword);
    result.fold(
      (failure) {
        showErrorSnack(context: context, errorMessage: failure.message);
        state = state.copyWith(
          isLoading: false,
          error: failure.message,
          isAuthenticated: false,
        );
      },
      (_) {
        print('Reauthentication successful');
        showSuccessSnack(context: context, message: 'Password changed successfully');
        state = state.copyWith(
          isLoading: false,
          isAuthenticated: true,
        );
      },
    );
  }

  void resetState() {
    state = PasswordResetState();
  }
}
