import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/services/notifications/onesignal_service.dart';
import 'package:filter_housing_management_app/src/modules/splash/resolve_app_destination.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// First screen shown on app launch. Performs startup resolution
/// (onboarding, auth, terms check) behind native splash before context.go navigation.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolveAndNavigate());
  }

  Future<void> _resolveAndNavigate() async {
    AppDestination destination;
    try {
      destination = await resolveAppDestination(ref);
    } catch (_) {
      final firebaseUser = FirebaseAuth.instance.currentUser;
      destination = firebaseUser != null
          ? AppDestination.dashboard
          : AppDestination.login;
    }

    if (!mounted) return;

    switch (destination) {
      case AppDestination.onboarding:
        context.go(AppRoutes.onboarding);
        break;
      case AppDestination.login:
        context.go(AppRoutes.login);
        break;
      case AppDestination.welcomeTerms:
        context.go(AppRoutes.welcomeTerms);
        break;
      case AppDestination.dashboard:
        context.go(AppRoutes.dashboard);
        break;
      case AppDestination.forceUpdate:
        context.go(AppRoutes.forceUpdate);
        break;
    }

    // Dismiss preserved native splash screen after destination routing!
    FlutterNativeSplash.remove();

    // Replay any buffered cold-start notification navigation now that the base route is mounted
    OneSignalService.instance.onAppReady(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: const SizedBox.shrink(),
    );
  }
}
