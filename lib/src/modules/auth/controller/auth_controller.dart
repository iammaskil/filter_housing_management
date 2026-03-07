// ignore_for_file: use_build_context_synchronously
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/token/controller/token_controller.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import '../../../routes/app_routes.dart';
// import '../../../utils/app_snackbar.dart';
import '../repository/auth_repository.dart';
import '../state/auth_state.dart';

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  final authRepository = ref.read(authRepositoryProvider);
  final user = ref.read(userProvider.notifier);
  return AuthController(authRepository, user);
});

class AuthController extends StateNotifier<AuthState> {
  final UserProvider _userProvider;
  final AuthRepository _authRepository;

  AuthController(this._authRepository, this._userProvider)
      : super(AuthState(const AsyncValue.loading(), AuthLoadingState.idle)) {
    // initializeCurrentUser();
  }

  // Future<void> initializeCurrentUser() async {
  //   state = AuthState(const AsyncValue.loading(), AuthLoadingState.loading);
  //   final currentUser = await _authRepository.get();
  //   state = AuthState(AsyncValue.data(currentUser), AuthLoadingState.idle);
  // }

  Future<void> authenticate(
      {required String phoneNumber,
      required String password,
      required BuildContext context,
      required WidgetRef ref}) async {
    state = AuthState(const AsyncValue.loading(), AuthLoadingState.loading);
    final token =
        Platform.isIOS ? null : await FirebaseMessaging.instance.getToken();
    final result = await _authRepository.authenticate(
      phoneNumber: phoneNumber,
      password: password,
    );

    try {
      result.fold(
        (result) async {
          await _authRepository.saveToken(
              result.estate.estateId, result.user.uid);
          await _userProvider.getUser();

          if (token != null) {
            ref
                .read(tokenControllerProvider)
                .addTokenIfNotExists(uid: result.user.uid, fcmToken: token);
          }

          if (context.mounted) {
            context.go(AppRoutes.dashboard);
          }

          state = AuthState(
            AsyncValue.data(result.estate),
            AuthLoadingState.idle,
          );
        },
        (failure) {
          showToastMessage(failure.message, true);
          state = AuthState(
            AsyncValue.error(failure.message, StackTrace.current),
            AuthLoadingState.idle,
          );
        },
      );
    } catch (e) {
      state = AuthState(
        AsyncValue.error(e, StackTrace.current),
        AuthLoadingState.idle,
      );
    }

    // try {
    //   if (result. == null) {
    //     _userProvider.getUser();

    //     final token = await FirebaseMessaging.instance.getToken();

    //     if (token != null) {
    //       ref.read(tokenControllerProvider).addTokenIfNotExists(
    //           uid: result.user!.uid, fcmToken: token);
    //     }
    //     context.go(AppRoutes.dashboard);

    //     _authRepository.saveToken(
    //       result.estate!.estateId,
    //       result.user!.uid,
    //     );

    //     state =
    //         AuthState(AsyncValue.data(result.estate!), AuthLoadingState.idle);
    //   } else {
    //     showErrorSnack(context: context, errorMessage: result.failure!.message);
    //     state = AuthState(
    //         AsyncValue.error(result.failure!.message, StackTrace.current),
    //         AuthLoadingState.idle);
    //   }
    // } catch (E) {
    //   print(E);
    //   state = AuthState(
    //       AsyncValue.error(E, StackTrace.current), AuthLoadingState.idle);
    // }
  }

  Future<void> signOut(WidgetRef ref) async {
    state = AuthState(const AsyncValue.loading(), AuthLoadingState.loading);
    await ref
        .read(tokenControllerProvider)
        .removeToken(uid: ref.read(userProvider).user.value!.uid);
    await _authRepository.signOut();
    OneSignal.logout();

    // Clear the user provider state back to loading.
    // This triggers all reactive StreamProviders (bills, access cards, etc.)
    // to cleanly disconnect their Firestore streams since they now watch userProvider.
    ref.read(userProvider.notifier).clearUser();
    // ref.invalidate()

    state = AuthState(const AsyncValue.loading(), AuthLoadingState.idle);
  }
}
