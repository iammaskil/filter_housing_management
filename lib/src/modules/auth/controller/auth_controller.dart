import 'package:filter_housing_management_app/src/modules/splash/resolve_app_destination.dart';
import 'package:filter_housing_management_app/src/modules/terms/repository/terms_repository.dart';
import 'package:filter_housing_management_app/src/modules/terms/provider/terms_providers.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/token/controller/token_controller.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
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
import 'package:filter_housing_management_app/src/modules/settings/repository/settings_repository.dart'
    as filter_settings;
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/common/services/biometric_service.dart';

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
        (residentResult) async {
          // ── Deactivation intercept ────────────────────────────────────
          final sentinelMsg = residentResult.failure?.message;
          if (sentinelMsg == 'account_deactivated_restorable') {
            state =
                AuthState(const AsyncValue.loading(), AuthLoadingState.idle);
            if (context.mounted) {
              _showRestoreDialog(
                  context, ref, residentResult.user.uid, token, residentResult);
            }
            return;
          } else if (sentinelMsg == 'account_deactivated_principal') {
            state = AuthState(
              AsyncValue.error('Deactivated by principal', StackTrace.current),
              AuthLoadingState.idle,
            );
            if (context.mounted) {
              _showBlockedDialog(context);
            }
            return;
          }
          // ─────────────────────────────────────────────────────────────

          await _authRepository.saveToken(
              residentResult.estate.estateId, residentResult.user.uid);
          await _userProvider.getUser();

          // Resolve destination (Local first -> Firestore -> Sync to local)
          final destination = await resolveAppDestination(ref);

          // Invalidate all data providers so they rebuild fresh for this user
          _invalidateDataProviders(ref);

          // Bind OneSignal to this device immediately on login so push
          // notifications always go to the latest phone, not a stale old device.
          OneSignal.login(residentResult.user.uid);

          // Load estate into provider before registering the FCM token so
          // the token repository can read estateProvider without crashing.
          await ref
              .read(estateProvider.notifier)
              .getEstateById(residentResult.estate.estateId);

          if (token != null) {
            ref.read(tokenControllerProvider).addTokenIfNotExists(
                uid: residentResult.user.uid, fcmToken: token);
          }

          if (context.mounted) {
            switch (destination) {
              case AppDestination.welcomeTerms:
                context.go(AppRoutes.welcomeTerms);
                break;
              default:
                context.go(AppRoutes.dashboard);
                break;
            }
          }

          state = AuthState(
            AsyncValue.data(residentResult.estate),
            AuthLoadingState.idle,
          );
        },
        (failure) {
          showErrorSnack(context: context, errorMessage: failure.message);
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
  }

  void _showRestoreDialog(BuildContext context, WidgetRef ref, String uid,
      String? token, dynamic residentResult) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ManagerActionConfirmDialog(
        title: 'ACCOUNT DEACTIVATED',
        subtitle: 'Account Restoration',
        description:
            'Your account is currently deactivated and scheduled for permanent deletion.\n\nDo you want to restore your account now to continue logging in?',
        confirmText: 'Restore Account',
        cancelText: 'Cancel',
        headerBgColor: const Color(0xFFFFF8E1),
        iconBoxColor: const Color(0xFFFFECB3),
        iconColor: const Color(0xFFFFA000),
        iconData: Icons.history_rounded,
        confirmBtnColor: AppColors.teal,
        onConfirm: () async {
          Navigator.pop(ctx);
          state = AuthState(
              const AsyncValue.loading(), AuthLoadingState.loading);

          final repo = ref.read(filter_settings.settingRepositoryProvider);

          final restoreResult = await repo.restoreDeactivatedAccount(
            uid: uid,
            estateId: residentResult.estate.estateId,
          );
          restoreResult.fold(
            (failure) {
              showErrorSnack(
                  context: context, errorMessage: failure.message);
              state = AuthState(
                  const AsyncValue.loading(), AuthLoadingState.idle);
            },
            (_) async {
              await _authRepository.saveToken(
                  residentResult.estate.estateId, uid);
              await _userProvider.getUser();

              final destination = await resolveAppDestination(ref);

              // Invalidate stale data providers for the restored account
              _invalidateDataProviders(ref);
              // Re-bind OneSignal on account restore
              OneSignal.login(uid);
              // Load estate before registering the FCM token.
              await ref
                  .read(estateProvider.notifier)
                  .getEstateById(residentResult.estate.estateId);

              if (token != null) {
                ref
                    .read(tokenControllerProvider)
                    .addTokenIfNotExists(uid: uid, fcmToken: token);
              }
              if (context.mounted) {
                switch (destination) {
                  case AppDestination.welcomeTerms:
                    context.go(AppRoutes.welcomeTerms);
                    break;
                  default:
                    context.go(AppRoutes.dashboard);
                    break;
                }
              }
              state = AuthState(AsyncValue.data(residentResult.estate),
                  AuthLoadingState.idle);
            },
          );
        },
      ),
    );
  }

  void _showBlockedDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => ManagerActionConfirmDialog(
        title: 'ACCOUNT UNAVAILABLE',
        subtitle: 'Deactivated by Principal',
        description:
            'Your account is currently deactivated because the principal resident in your unit has requested account deletion.\n\nPlease ask the principal resident to log in and restore the unit account.',
        confirmText: 'OK',
        cancelText: 'Close',
        headerBgColor: const Color(0xFFFFF5F5),
        iconBoxColor: Colors.red.shade100,
        iconColor: Colors.red.shade700,
        iconData: Icons.block_rounded,
        confirmBtnColor: AppColors.teal,
        onConfirm: () => Navigator.pop(ctx),
      ),
    );
  }

  Future<void> signOut(dynamic ref) async {
    // state = AuthState(const AsyncValue.loading(), AuthLoadingState.loading);
    final context = rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      LoadingWidget.show(context, message: 'Signing out');
    }

    final currentUser = ref.read(userProvider).user.value;
    if (currentUser != null) {
      await TermsRepository.clearLocalAcceptance(currentUser.uid);
      await ref
          .read(tokenControllerProvider)
          .removeToken(uid: currentUser.uid);
    }

    await _authRepository.signOut();
    OneSignal.logout();

    await ref.read(biometricServiceProvider).disableBiometrics();

    // Invalidate all data providers BEFORE clearing the user so any lingering
    // streams are torn down and will rebuild fresh on the next login.
    _invalidateDataProviders(ref);

    ref.read(userProvider.notifier).clearUser();
    // state = AuthState(const AsyncValue.loading(), AuthLoadingState.idle);
    if (context != null && context.mounted) {
      LoadingWidget.hide(context);
    }
  }

  /// Invalidates all user-scoped data providers so they rebuild fresh
  /// after a login or logout. This prevents stale data from a previous
  /// account appearing for the newly logged-in user.
  void _invalidateDataProviders(dynamic ref) {
    // Unit providers
    ref.invalidate(unitUserStreamProvider);
    ref.invalidate(unitMembersProvider);
    ref.invalidate(suggestedMembersProvider);
    ref.invalidate(pendingInvitesProvider);
    ref.invalidate(sentInvitesProvider);
    ref.invalidate(principalPaymentStatusProvider);
    ref.invalidate(principalUserProvider);
    // Payment providers
    ref.invalidate(myPaymentStatusProvider);
    ref.invalidate(effectivePaymentStatusProvider);
    ref.invalidate(myRentConfigProvider);
    ref.invalidate(principalRentConfigProvider);
    ref.invalidate(estatePaymentConfigProvider);
    ref.invalidate(myBillsProvider);
  }
}
