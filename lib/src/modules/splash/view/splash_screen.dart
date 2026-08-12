import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/splash/resolve_app_destination.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sizer/sizer.dart';

/// First screen shown on app launch. Performs startup resolution
/// (onboarding, auth, terms check) before executing a single context.go navigation.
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

    Future.delayed(const Duration(seconds: 3), () {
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
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: AppColors.backgroundGradient,
        ),
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 6.w),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Reduced Logo Icon
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.asset(
                    AppAssets.appLogo,
                    width: 85,
                    height: 85,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.home_work_rounded,
                      size: 48,
                      color: AppColors.primary,
                    ),
                  ),
                ),

                SizedBox(height: 1.5.h),

                // Big bold title
                Text(
                  'FILTER',
                  style: GoogleFonts.poppins(
                    fontSize: 26.rf,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    letterSpacing: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),

                // Subtitle writeup
                Text(
                  'For your convenience',
                  style: GoogleFonts.poppins(
                    fontSize: 13.5.rf,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
