import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/terms/repository/terms_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where startup resolution / auth decision should send the user.
enum AppDestination { onboarding, login, welcomeTerms, dashboard }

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
Future<AppDestination> resolveAppDestination(WidgetRef ref) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final onboardingDone = prefs.getBool('onboarding_done') ?? false;

    if (!onboardingDone) {
      return AppDestination.onboarding;
    }

    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) {
      return AppDestination.login;
    }

    // 1. Fast local storage check (on-device, zero network required)
    final termsRepo = ref.read(termsRepositoryProvider);
    final isLocallyAccepted = await termsRepo.hasAcceptedLocally(firebaseUser.uid);

    if (isLocallyAccepted) {
      // Trigger background sync for user state without blocking splash
      try {
        ref.read(userProvider.notifier).getUser();
      } catch (_) {}
      return AppDestination.dashboard;
    }

    // 2. Local check is false/null -> check Firestore user state (cache or network)
    try {
      await ref.read(userProvider.notifier).getUser();

      final currentState = ref.read(userProvider);
      final userState = (currentState.user is AsyncLoading)
          ? await ref
              .read(userProvider.notifier)
              .stream
              .firstWhere((s) => s.user is! AsyncLoading)
              .timeout(
                const Duration(seconds: 5),
                onTimeout: () => ref.read(userProvider),
              )
          : currentState;

      final user = userState.user.value;

      if (user != null) {
        if (user.acceptedTerms) {
          await TermsRepository.saveLocalAcceptance(user.uid);
          return AppDestination.dashboard;
        } else {
          return AppDestination.welcomeTerms;
        }
      }
    } catch (_) {
      // Network error or timeout during Firestore check
    }

    // 3. Offline fallback: User is authenticated in Firebase Auth, but Firestore data is unreachable
    // Default to dashboard so logged-in offline users aren't locked out to login screen
    return AppDestination.dashboard;
  } catch (_) {
    // Ultimate safety net: never trap user on splash screen
    final firebaseUser = FirebaseAuth.instance.currentUser;
    return firebaseUser != null ? AppDestination.dashboard : AppDestination.login;
  }
}
