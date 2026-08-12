import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/terms/view/terms_of_service_screen.dart';
import 'package:filter_housing_management_app/src/modules/terms/view/welcome_animated_view.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Top-level screen for the `/welcome-terms` GoRoute.
///
/// Orchestrates the Welcome animation -> Terms of Service acceptance flow.
/// Upon acceptance, navigates directly to `/dashboard`.
class WelcomeTermsScreen extends ConsumerStatefulWidget {
  const WelcomeTermsScreen({super.key});

  @override
  ConsumerState<WelcomeTermsScreen> createState() => _WelcomeTermsScreenState();
}

class _WelcomeTermsScreenState extends ConsumerState<WelcomeTermsScreen> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToTerms() {
    _pageController.animateToPage(
      1,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProvider).user.value;
    final userName = user?.name ?? '';

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            WelcomeAnimatedView(
              userName: userName,
              onContinue: _goToTerms,
            ),
            TermsOfServiceScreen(
              isReadOnly: false,
              onAccepted: () {
                if (mounted) {
                  context.go(AppRoutes.dashboard);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
