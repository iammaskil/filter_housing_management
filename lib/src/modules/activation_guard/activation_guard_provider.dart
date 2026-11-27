// ignore_for_file: avoid_print
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/services/device_session_monitor.dart';
import 'package:filter_housing_management_app/src/common/services/device_session_service.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_lock_guard.dart';
import 'package:filter_housing_management_app/src/modules/auth/repository/auth_repository.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/token/controller/token_controller.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Streams whether the estate is still active.
final activationStateProvider = StreamProvider<bool>(
  (ref) {
    final estateId = ref.watch(userProvider).user.valueOrNull?.estateId;
    if (estateId == null || estateId.isEmpty) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection(FP.estatesRoot)
        .doc(estateId)
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.data()?['activated'] ?? false;
      },
    );
  },
);

/// Streams the user document to track the current active_device_id in realtime.
final userActiveDeviceStreamProvider = StreamProvider.autoDispose<String?>(
  (ref) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? ref.watch(userProvider).user.valueOrNull?.uid;
    if (uid == null || uid.isEmpty) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .where((snapshot) => !snapshot.metadata.isFromCache)
        .map((snapshot) {
      if (!snapshot.exists) return null;
      return snapshot.data()?['active_device_id'] as String?;
    });
  },
);

final activationControllerProvider = Provider((ref) {
  return ActivationController(ref);
});

class ActivationController {
  final ProviderRef<Object?> _ref;
  bool _isSigningOut = false;
  bool isTransferring = false;

  ActivationController(this._ref);

  /// Checks estate activation and single-device session integrity.
  /// Triggered from dashboard build and lifecycle resume.
  void takeAction(AuthRepository authRepository, BuildContext context) async {
    if (_isSigningOut || isTransferring) return;

    // 1. Estate activation guard
    final activationState = _ref.read(activationStateProvider);
    if (activationState.valueOrNull == false) {
      _isSigningOut = true;
      print("🚀 WE DON LOG OUT — estate deactivated 🚀");
      await signOut(authRepository);
      if (context.mounted) context.go(AppRoutes.login);
      return;
    }

    // 2. Single-Device binding guard (Real-time check)
    final serverActiveDeviceId = _ref.read(userActiveDeviceStreamProvider).valueOrNull;
    if (serverActiveDeviceId != null && serverActiveDeviceId.isNotEmpty) {
      final deviceService = _ref.read(deviceSessionServiceProvider);
      final localDeviceId = await deviceService.getDeviceId();

      if (serverActiveDeviceId != localDeviceId && !_isSigningOut && !isTransferring) {
        _isSigningOut = true;
        print("🔒 SESSION INVALIDATED: Active device changed to $serverActiveDeviceId (Local: $localDeviceId)");
        
        await signOut(authRepository);

        if (context.mounted) {
          showErrorSnack(
            context: context,
            errorMessage: 'Session expired. Your account was logged in on another device.',
          );
          context.go(AppRoutes.login);
        }
      }
    }
  }

  /// Startup and App Resume session validator
  Future<void> validateSessionOnResume(AuthRepository authRepository, BuildContext context) async {
    if (_isSigningOut || isTransferring) return;

    final user = _ref.read(userProvider).user.valueOrNull;
    if (user == null || user.uid.isEmpty) return;

    try {
      DocumentSnapshot<Map<String, dynamic>> userDoc;
      try {
        userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get(const GetOptions(source: Source.server));
      } catch (_) {
        userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get(const GetOptions(source: Source.cache));
      }
      if (!userDoc.exists) return;

      final serverActiveDeviceId = userDoc.data()?['active_device_id'] as String?;
      if (serverActiveDeviceId != null && serverActiveDeviceId.isNotEmpty) {
        final deviceService = _ref.read(deviceSessionServiceProvider);
        final localDeviceId = await deviceService.getDeviceId();

        if (serverActiveDeviceId != localDeviceId && !_isSigningOut && !isTransferring) {
          _isSigningOut = true;
          await signOut(authRepository);

          if (context.mounted) {
            showErrorSnack(
              context: context,
              errorMessage: 'Session expired. You logged in on another device.',
            );
            context.go(AppRoutes.login);
          }
        }
      }
    } catch (e) {
      print('[SESSION VALIDATION ERROR] $e');
    }
  }

  Future<void> signOut(AuthRepository authRepository) async {
    try {
      EstateUser? user = _ref.read(userProvider).user.value;
      if (user != null) {
        try {
          await _ref
              .read(tokenControllerProvider)
              .removeToken(uid: user.uid)
              .timeout(const Duration(seconds: 4));
        } catch (_) {}
      }

      try {
        _ref.read(deviceSessionMonitorProvider).stopMonitoring();
      } catch (_) {}

      await authRepository.signOut(clearServerActiveDevice: false);

      try {
        _ref.read(appLockProvider.notifier).state = false;
      } catch (_) {}
      _ref.invalidate(userActiveDeviceStreamProvider);
      _ref.read(userProvider.notifier).clearUser();
    } catch (e) {
      debugPrint('[SIGNOUT ERROR] $e');
    }
  }
}
