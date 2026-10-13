import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/facility_rules_acceptance_screen.dart';
import 'package:filter_housing_management_app/src/modules/terms/view/terms_of_service_screen.dart';
import 'package:filter_housing_management_app/src/modules/terms/view/welcome_animated_view.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Top-level screen for the `/welcome-terms` GoRoute.
///
/// Orchestrates the Welcome animation -> Terms of Service acceptance -> Facility rules flow.
/// Upon full completion, navigates directly to `/dashboard`.
class WelcomeTermsScreen extends ConsumerStatefulWidget {
  const WelcomeTermsScreen({super.key});

  @override
  ConsumerState<WelcomeTermsScreen> createState() => _WelcomeTermsScreenState();
}

class _WelcomeTermsScreenState extends ConsumerState<WelcomeTermsScreen> {
  late final PageController _pageController;
  bool _isCheckingRules = false;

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

  Future<void> _handleTermsAccepted() async {
    if (_isCheckingRules) return;
    setState(() => _isCheckingRules = true);

    try {
      final user = ref.read(userProvider).user.value;
      if (user == null) {
        if (mounted) context.go(AppRoutes.dashboard);
        return;
      }

      Estate? estate = ref.read(estateProvider).estate.valueOrNull;
      if (estate == null && user.estateId.isNotEmpty) {
        try {
          estate = await ref
              .read(estateProvider.notifier)
              .getEstateById(user.estateId);
        } catch (_) {}
      }

      final updated = estate?.facilityRulesUpdatedAt;
      final accepted = user.acceptedFacilityRulesAt;
      final hasRules =
          estate != null && estate.facilityRules.isNotEmpty && updated != null;
      final needsRules =
          hasRules && (accepted == null || accepted.isBefore(updated));

      if (!mounted) return;

      if (needsRules) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FacilityRulesAcceptanceScreen(
              estate: estate!,
              user: user,
            ),
          ),
        );
      }
    } catch (_) {
      // Fallback: proceed to dashboard
    } finally {
      if (mounted) {
        setState(() => _isCheckingRules = false);
        context.go(AppRoutes.dashboard);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProvider).user.value;
    final userName = user?.name ?? '';

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Stack(
          children: [
            PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                WelcomeAnimatedView(
                  userName: userName,
                  onContinue: _goToTerms,
                ),
                TermsOfServiceScreen(
                  isReadOnly: false,
                  onAccepted: _handleTermsAccepted,
                ),
              ],
            ),
            if (_isCheckingRules)
              Container(
                color: Colors.black.withValues(alpha: 0.25),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Loading facility rules...',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
