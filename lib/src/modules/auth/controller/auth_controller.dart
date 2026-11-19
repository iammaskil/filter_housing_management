// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:filter_housing_management_app/src/common/services/device_session_service.dart';
import 'package:filter_housing_management_app/src/modules/splash/resolve_app_destination.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/token/controller/token_controller.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import '../../../routes/app_routes.dart';
// import '../../../utils/app_snackbar.dart';
import '../repository/auth_repository.dart';
import '../state/auth_state.dart';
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
    try {
      final token = Platform.isIOS
          ? null
          : await FirebaseMessaging.instance
              .getToken()
              .timeout(const Duration(seconds: 4), onTimeout: () => null)
              .catchError((_) => null);
      final result = await _authRepository.authenticate(
        phoneNumber: phoneNumber,
        password: password,
      );

      await result.fold(
        (residentResult) async {
          // ── Single-Device Challenge Check ────────────────────────────
          try {
            final deviceService = ref.read(deviceSessionServiceProvider);
            final metadata = await deviceService.getDeviceMetadata();
            final deviceId = metadata.deviceId;
            final deviceName = metadata.deviceName;

            final userDoc = await FirebaseFirestore.instance
                .collection('users')
                .doc(residentResult.user.uid)
                .get()
                .timeout(const Duration(seconds: 6));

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
                    .get()
                    .timeout(const Duration(seconds: 5));
                for (var doc in staleChallenges.docs) {
                  await doc.reference.update({'status': 'cancelled'}).timeout(
                      const Duration(seconds: 4));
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
                'requester_platform': metadata.platform,
                'requester_brand': metadata.brand,
                'requester_os_version': metadata.osVersion,
                'requester_device_type': metadata.deviceType,
                'active_device_id': activeDeviceId,
                'active_device_name': activeDeviceName,
                'requester_ip': ipInfo['ip'],
                'requester_location': ipInfo['location'],
                'status': 'pending',
                'created_at': FieldValue.serverTimestamp(),
                'expires_at': Timestamp.fromDate(
                    DateTime.now().add(const Duration(minutes: 5))),
              }).timeout(const Duration(seconds: 6));

              // Send OneSignal push notification to Device A
              try {
                await OneSignalService.instance.sendChallengeNotification(
                  targetUid: residentResult.user.uid,
                  challengeId: challengeId,
                  requesterDeviceName: deviceName,
                );
              } catch (_) {}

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
              try {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(residentResult.user.uid)
                    .update({
                  'active_device_id': deviceId,
                  'active_device_name': deviceName,
                  'last_active_at': FieldValue.serverTimestamp(),
                }).timeout(const Duration(seconds: 6));
              } catch (_) {}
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
          try {
            OneSignal.login(residentResult.user.uid);
          } catch (_) {}

          // Start continuous real-time session monitor on this active device
          try {
            _ref.read(deviceSessionMonitorProvider).startMonitoring(
                  uid: residentResult.user.uid,
                  onSessionRevoked: () => signOut(force: true),
                );
          } catch (_) {}

          // Load estate into provider before registering the FCM token so
          // the token repository can read estateProvider without crashing.
          try {
            await ref
                .read(estateProvider.notifier)
                .getEstateById(residentResult.estate.estateId);
          } catch (_) {}

          if (token != null) {
            try {
              ref.read(tokenControllerProvider).addTokenIfNotExists(
                  uid: residentResult.user.uid, fcmToken: token);
            } catch (_) {}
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
          if (context.mounted) {
            showErrorSnack(context: context, errorMessage: failure.message);
          }
          state = AuthState(
            AsyncValue.error(failure.message, StackTrace.current),
            AuthLoadingState.idle,
          );
        },
      );
    } catch (e) {
      if (context.mounted) {
        showErrorSnack(
          context: context,
          errorMessage:
              'Connection timed out or network error. Please check your internet and try again.',
        );
      }
      state = AuthState(
        AsyncValue.error(e, StackTrace.current),
        AuthLoadingState.idle,
      );
    } finally {
      if (state.loadingState == AuthLoadingState.loading) {
        state = AuthState(state.estate, AuthLoadingState.idle);
      }
    }
  }

  Future<void> signOut({bool force = false}) async {
    final context = rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      LoadingWidget.show(context, message: 'Signing out');
    }

    var signedOut = false;
    try {
      if (!force && !await InternetConnectionChecker().hasConnection) {
        if (context != null && context.mounted) {
          showErrorSnack(
            context: context,
            errorMessage:
                'No internet connection. Please check your network and try again.',
          );
        }
        return;
      }

      final currentUser = _ref.read(userProvider).user.value;
      if (currentUser != null) {
        await _ref
            .read(tokenControllerProvider)
            .removeToken(uid: currentUser.uid)
            .timeout(const Duration(seconds: 4));
      }

      try {
        _ref.read(deviceSessionMonitorProvider).stopMonitoring();
      } catch (_) {}

      try {
        await _authRepository.signOut().timeout(const Duration(seconds: 5));
      } catch (error) {
        debugPrint('Sign out failed: $error');
        rethrow;
      }

      try {
        OneSignal.logout();
      } catch (_) {}

      try {
        await _ref
            .read(biometricServiceProvider)
            .disableBiometrics()
            .timeout(const Duration(seconds: 3), onTimeout: () {});
      } catch (_) {}

      // Invalidate all data providers BEFORE clearing the user so any lingering
      // streams are torn down and will rebuild fresh on the next login.
      _invalidateDataProviders();

      _ref.read(userProvider.notifier).clearUser();
      signedOut = true;
    } catch (error) {
      debugPrint('Unable to sign out: $error');
      if (context != null && context.mounted) {
        showErrorSnack(
          context: context,
          errorMessage:
              'Unable to sign out. Please check your connection and try again.',
        );
      }
    } finally {
      final navContext = rootNavigatorKey.currentContext ?? context;
      if (navContext != null && navContext.mounted) {
        LoadingWidget.hide(navContext);
        if (signedOut) navContext.go(AppRoutes.login);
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
    // 1. Primary: ipwho.is (fast, generous free tier, no API key needed)
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(milliseconds: 3500);
      final request = await client.getUrl(Uri.parse('https://ipwho.is/'));
      final response = await request.close();
      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final data = json.decode(body) as Map<String, dynamic>;
        if (data['success'] == true) {
          final ip = data['ip'] as String? ?? 'Unknown IP';
          final city = data['city'] as String? ?? '';
          final region = data['region'] as String? ?? '';
          final country = data['country'] as String? ?? '';
          final location =
              [city, region, country].where((s) => s.isNotEmpty).join(', ');
          return {
            'ip': ip,
            'location': location.isEmpty ? 'Unknown Location' : location,
          };
        }
      }
    } catch (_) {}

    // 2. Fallback: ip-api.com
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(milliseconds: 3500);
      final request = await client.getUrl(Uri.parse('http://ip-api.com/json/'));
      final response = await request.close();
      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final data = json.decode(body) as Map<String, dynamic>;
        if (data['status'] == 'success') {
          final ip = data['query'] as String? ?? 'Unknown IP';
          final city = data['city'] as String? ?? '';
          final region = data['regionName'] as String? ?? '';
          final country = data['country'] as String? ?? '';
          final location =
              [city, region, country].where((s) => s.isNotEmpty).join(', ');
          return {
            'ip': ip,
            'location': location.isEmpty ? 'Unknown Location' : location,
          };
        }
      }
    } catch (_) {}

    return {'ip': 'Unknown IP', 'location': 'Unknown Location'};
  }
}
