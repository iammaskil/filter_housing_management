import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/services/device_session_service.dart';
import 'package:filter_housing_management_app/src/common/services/device_session_monitor.dart';
import 'package:filter_housing_management_app/src/modules/auth/repository/auth_repository.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/terms/repository/terms_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Where startup resolution / auth decision should send the user.
enum AppDestination { onboarding, login, welcomeTerms, dashboard, forceUpdate }

/// Decides target app location on cold start or post-login with full offline resilience.
///
/// Terms checking rule:
/// 1. Checks local SharedPreferences first (fast on-device check, works 100% offline).
/// 2. If local is null/false, checks Firestore user document (`user.acceptedTerms`).
/// 3. If Firestore confirms terms were accepted, saves to local storage so future
///    launches hit the local check immediately.
/// 4. If neither local nor Firestore confirms acceptance, routes to `/welcome-terms`.
/// 5. Offline Fallback: If network is offline and Firestore cache is unpopulated,
///    never traps on splash and avoids kicking authenticated users to login.

// Basic version comparison helper (e.g. '1.2.0' vs '1.1.0')
bool _isVersionLower(String current, String required) {
  try {
    // Remove 'v' or 'V' prefixes if any
    current = current.replaceAll(RegExp(r'[^0-9.]'), '');
    required = required.replaceAll(RegExp(r'[^0-9.]'), '');
    List<int> cParts = current.split('.').map(int.parse).toList();
    List<int> rParts = required.split('.').map(int.parse).toList();

    for (int i = 0; i < rParts.length; i++) {
      int c = i < cParts.length ? cParts[i] : 0;
      int r = rParts[i];
      if (c < r) return true;
      if (c > r) return false;
    }
  } catch (_) {}
  return false;
}

Future<AppDestination> resolveAppDestination(WidgetRef ref) async {
  try {
    // Check Force Update globally before anything else
    try {
      final doc = await FirebaseFirestore.instance
          .collection('system_settings')
          .doc('platform_support')
          .get();
      if (doc.exists && doc.data() != null) {
        final minVersion = doc.data()?['version'] as String?;
        if (minVersion != null && minVersion.isNotEmpty) {
          final packageInfo = await PackageInfo.fromPlatform();
          if (_isVersionLower(packageInfo.version, minVersion)) {
            return AppDestination.forceUpdate;
          }
        }
      }
    } catch (_) {
      // Ignore network errors here, let the app proceed offline
    }

    final prefs = await SharedPreferences.getInstance();
    final onboardingDone = prefs.getBool('onboarding_done') ?? false;

    if (!onboardingDone) {
      return AppDestination.onboarding;
    }

    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) {
      return AppDestination.login;
    }

    DocumentSnapshot<Map<String, dynamic>>? globalUserDoc;

    // 0. Active Device Session Integrity Check (Offline-safe)
    try {
      try {
        globalUserDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(firebaseUser.uid)
            .get(const GetOptions(source: Source.server));
      } catch (_) {
        globalUserDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(firebaseUser.uid)
            .get(const GetOptions(source: Source.cache));
      }
      if (globalUserDoc != null && globalUserDoc.exists) {
        final serverActiveDeviceId =
            globalUserDoc.data()?['active_device_id'] as String?;
        if (serverActiveDeviceId != null && serverActiveDeviceId.isNotEmpty) {
          final deviceService = ref.read(deviceSessionServiceProvider);
          final localDeviceId = await deviceService.getDeviceId();
          if (serverActiveDeviceId != localDeviceId) {
            // Session revoked: this device was superseded by another phone
            await ref
                .read(authRepositoryProvider)
                .signOut(clearServerActiveDevice: false);
            return AppDestination.login;
          } else {
            // Valid active device: start real-time session monitor
            ref.read(deviceSessionMonitorProvider).startMonitoring(
                  uid: firebaseUser.uid,
                  onSessionRevoked: () => ref
                      .read(authRepositoryProvider)
                      .signOut(clearServerActiveDevice: false),
                );
            OneSignal.login(firebaseUser.uid);
          }
        }
      }
    } catch (_) {
      // Offline fallback: allow local state without trapping
    }

    // 1. Fast local storage check (on-device, zero network required)
    final termsRepo = ref.read(termsRepositoryProvider);
    final isLocallyAccepted =
        await termsRepo.hasAcceptedLocally(firebaseUser.uid);

    if (isLocallyAccepted) {
      // Trigger background sync for user state without blocking splash
      try {
        ref.read(userProvider.notifier).getUser();
      } catch (_) {}
      return AppDestination.dashboard;
    }

    // 2. Local check is false/null -> check global Firestore document
    if (globalUserDoc != null && globalUserDoc.exists) {
      final acceptedTerms = globalUserDoc.data()?['accepted_terms'] as bool? ?? false;
      
      if (acceptedTerms) {
        await TermsRepository.saveLocalAcceptance(firebaseUser.uid);
        try {
          ref.read(userProvider.notifier).getUser();
        } catch (_) {}
        return AppDestination.dashboard;
      } else {
        return AppDestination.welcomeTerms;
      }
    }

    // 3. Offline fallback: User is authenticated in Firebase Auth, but Firestore data is unreachable
    // Default to dashboard so logged-in offline users aren't locked out to login screen
    try {
      ref.read(userProvider.notifier).getUser();
    } catch (_) {}
    return AppDestination.dashboard;
  } catch (_) {
    // Ultimate safety net: never trap user on splash screen
    final firebaseUser = FirebaseAuth.instance.currentUser;
    return firebaseUser != null
        ? AppDestination.dashboard
        : AppDestination.login;
  }
}
