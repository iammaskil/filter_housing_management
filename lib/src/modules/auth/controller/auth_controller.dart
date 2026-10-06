// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:filter_housing_management_app/src/common/services/device_session_service.dart';
import 'package:filter_housing_management_app/src/modules/splash/resolve_app_destination.dart';
import 'package:filter_housing_management_app/src/modules/terms/repository/terms_repository.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/token/controller/token_controller.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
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
import 'package:filter_housing_management_app/src/common/services/device_session_monitor.dart';
import 'package:filter_housing_management_app/src/common/services/notifications/onesignal_service.dart';
import 'package:filter_housing_management_app/src/common/services/biometric_service.dart';
import 'package:uuid/uuid.dart';

String _maskEmail(String email) {
  if (email.isEmpty || !email.contains('@')) return email;
  final parts = email.split('@');
  final name = parts[0];
  final domain = parts[1];
  if (name.length <= 2) return '${name[0]}***@$domain';
  return '${name.substring(0, 2)}***${name.substring(name.length - 1)}@$domain';
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  final authRepository = ref.read(authRepositoryProvider);
  final user = ref.read(userProvider.notifier);
  return AuthController(ref, authRepository, user);
});

class AuthController extends StateNotifier<AuthState> {
  final Ref _ref;
  final UserProvider _userProvider;
  final AuthRepository _authRepository;

  AuthController(this._ref, this._authRepository, this._userProvider)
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
      await result.fold(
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

          // ── Single-Device Challenge Check ────────────────────────────
          try {
            final deviceService = ref.read(deviceSessionServiceProvider);
            final deviceId = await deviceService.getDeviceId();
            final deviceName = await deviceService.getDeviceName();

            final userDoc = await FirebaseFirestore.instance
                .collection('users')
                .doc(residentResult.user.uid)
                .get();

            final activeDeviceId =
                userDoc.data()?['active_device_id'] as String?;
            final activeDeviceName =
                userDoc.data()?['active_device_name'] as String? ??
                    'Primary Phone';

            if (activeDeviceId != null &&
                activeDeviceId.isNotEmpty &&
                activeDeviceId != deviceId) {
              // Invalidate any previous pending challenges for this user
              try {
                final staleChallenges = await FirebaseFirestore.instance
                    .collection('login_challenges')
                    .where('uid', isEqualTo: residentResult.user.uid)
                    .where('status', isEqualTo: 'pending')
                    .get();
                for (var doc in staleChallenges.docs) {
                  await doc.reference.update({'status': 'cancelled'});
                }
              } catch (_) {}

              // Create login challenge in Firestore
              final challengeId = const Uuid().v4();
              final ipInfo = await _getIpAndLocation();
              await FirebaseFirestore.instance
                  .collection('login_challenges')
                  .doc(challengeId)
                  .set({
                'challenge_id': challengeId,
                'uid': residentResult.user.uid,
                'estate_id': residentResult.estate.estateId,
                'new_device_id': deviceId,
                'requester_device_id': deviceId,
                'new_device_name': deviceName,
                'requester_device_name': deviceName,
                'active_device_id': activeDeviceId,
                'active_device_name': activeDeviceName,
                'requester_ip': ipInfo['ip'],
                'requester_location': ipInfo['location'],
                'status': 'pending',
                'created_at': FieldValue.serverTimestamp(),
                'expires_at': Timestamp.fromDate(
                    DateTime.now().add(const Duration(minutes: 5))),
              });

              // Send OneSignal push notification to Device A
              await OneSignalService.instance.sendChallengeNotification(
                targetUid: residentResult.user.uid,
                challengeId: challengeId,
                requesterDeviceName: deviceName,
              );

              final rawEmail = userDoc.data()?['email'] as String? ??
                  residentResult.user.email ??
                  '';
              final maskedEmail = _maskEmail(rawEmail);

              // Clear premature Firebase Auth session from this unverified device
              await FirebaseAuth.instance.signOut();

              state = AuthState(
                const AsyncValue.loading(),
                AuthLoadingState.idle,
              );

              if (context.mounted) {
                context.push(
                  AppRoutes.deviceChallengeWait,
                  extra: {
                    'challengeId': challengeId,
                    'uid': residentResult.user.uid,
                    'estateId': residentResult.estate.estateId,
                    'activeDeviceName': activeDeviceName,
                    'maskedEmail': maskedEmail,
                  },
                );
              }
              return;
            } else {
              // Same device or first login: register this device
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(residentResult.user.uid)
                  .update({
                'active_device_id': deviceId,
                'active_device_name': deviceName,
                'last_active_at': FieldValue.serverTimestamp(),
              });
            }
          } catch (e) {
            print('[DEVICE CHECK ERROR] $e');
          }
          // ─────────────────────────────────────────────────────────────

          await _authRepository.saveToken(
              residentResult.estate.estateId, residentResult.user.uid);
          await _userProvider.getUser();

          // Resolve destination (Local first -> Firestore -> Sync to local)
          final destination = await resolveAppDestination(ref);

          // Invalidate all data providers so they rebuild fresh for this user
          _invalidateDataProviders();

          // Bind OneSignal to this device immediately on login
          OneSignal.login(residentResult.user.uid);

          // Start continuous real-time session monitor on this active device
          _ref.read(deviceSessionMonitorProvider).startMonitoring(
                uid: residentResult.user.uid,
                onSessionRevoked: () => signOut(),
              );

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
        (failure) async {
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
          state =
              AuthState(const AsyncValue.loading(), AuthLoadingState.loading);

          final repo = ref.read(filter_settings.settingRepositoryProvider);

          final restoreResult = await repo.restoreDeactivatedAccount(
            uid: uid,
            estateId: residentResult.estate.estateId,
          );
          restoreResult.fold(
            (failure) {
              showErrorSnack(context: context, errorMessage: failure.message);
              state =
                  AuthState(const AsyncValue.loading(), AuthLoadingState.idle);
            },
            (_) async {
              await _authRepository.saveToken(
                  residentResult.estate.estateId, uid);
              await _userProvider.getUser();

              final destination = await resolveAppDestination(ref);

              // Invalidate stale data providers for the restored account
              _invalidateDataProviders();
              // Re-bind OneSignal on account restore
              OneSignal.login(uid);
              // Re-start continuous session monitor
              _ref.read(deviceSessionMonitorProvider).startMonitoring(
                    uid: uid,
                    onSessionRevoked: () => signOut(),
                  );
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

  Future<void> signOut() async {
    final context = rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      LoadingWidget.show(context, message: 'Signing out');
    }

    final currentUser = _ref.read(userProvider).user.value;
    if (currentUser != null) {
      await TermsRepository.clearLocalAcceptance(currentUser.uid);
      await _ref.read(tokenControllerProvider).removeToken(uid: currentUser.uid);
    }

    _ref.read(deviceSessionMonitorProvider).stopMonitoring();
    await _authRepository.signOut();
    OneSignal.logout();

    await _ref.read(biometricServiceProvider).disableBiometrics();

    // Invalidate all data providers BEFORE clearing the user so any lingering
    // streams are torn down and will rebuild fresh on the next login.
    _invalidateDataProviders();

    _ref.read(userProvider.notifier).clearUser();

    if (context != null && context.mounted) {
      LoadingWidget.hide(context);
      context.go(AppRoutes.login);
    } else {
      final navContext = rootNavigatorKey.currentContext;
      if (navContext != null && navContext.mounted) {
        LoadingWidget.hide(navContext);
        navContext.go(AppRoutes.login);
      }
    }
  }

  /// Invalidates all user-scoped data providers so they rebuild fresh
  /// after a login or logout. This prevents stale data from a previous
  /// account appearing for the newly logged-in user.
  void _invalidateDataProviders() {
    // Unit providers
    _ref.invalidate(unitUserStreamProvider);
    _ref.invalidate(unitMembersProvider);
    _ref.invalidate(suggestedMembersProvider);
    _ref.invalidate(pendingInvitesProvider);
    _ref.invalidate(sentInvitesProvider);
    _ref.invalidate(principalPaymentStatusProvider);
    _ref.invalidate(principalUserProvider);
    // Payment providers
    _ref.invalidate(myPaymentStatusProvider);
    _ref.invalidate(effectivePaymentStatusProvider);
    _ref.invalidate(myRentConfigProvider);
    _ref.invalidate(principalRentConfigProvider);
    _ref.invalidate(estatePaymentConfigProvider);
    _ref.invalidate(myBillsProvider);
  }

  Future<Map<String, String>> _getIpAndLocation() async {
    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 2);
      final request = await client.getUrl(Uri.parse('https://ipapi.co/json/'));
      final response = await request.close();
      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final data = json.decode(body) as Map<String, dynamic>;
        final ip = data['ip'] as String? ?? 'Unknown IP';
        final city = data['city'] as String? ?? '';
        final region = data['region'] as String? ?? '';
        final country = data['country_name'] as String? ?? '';
        final location = [city, region, country].where((s) => s.isNotEmpty).join(', ');
        return {
          'ip': ip,
          'location': location.isEmpty ? 'Unknown Location' : location,
        };
      }
    } catch (_) {}
    return {'ip': 'Unknown IP', 'location': 'Unknown Location'};
  }
}
