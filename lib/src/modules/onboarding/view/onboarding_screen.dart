// ignore_for_file: use_build_context_synchronously
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final PageController controller;
  int currentPage = 0;

  @override
  void initState() {
    super.initState();
    controller = PageController();
  }

  Future<void> _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  void _advanceOrFinish() {
    if (currentPage < 1) {
      controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Stack(
              children: [
                Column(
                  children: [
                    const SizedBox(height: 24), // Top spacing
                    Flexible(
                      child: PageView(
                        controller: controller,
                        onPageChanged: (page) {
                          setState(() => currentPage = page);
                        },
                        children: [
                          _buildPage(
                            image: AppAssets.onboard_one,
                            title: 'Introducing Filter\nYour Best Buddy',
                            description:
                                'Take part in decision making and meetings in your estate from the comfort of your home.',
                          ),
                          _buildPage(
                            image: AppAssets.onboard_two,
                            title: 'Keeping Your Environment Safe',
                            description:
                                'Filter helps keep your environment safe from unwanted visitors with smart security features.',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SmoothPageIndicator(
                            controller: controller,
                            count: 2,
                            effect: ExpandingDotsEffect(
                              dotHeight: 8,
                              dotWidth: 12,
                              activeDotColor: AppColors.primary,
                              dotColor: AppColors.primary.withValues(alpha: 0.3),
                              expansionFactor: 4,
                            ),
                          ),
                          IconButton(
                            tooltip: currentPage == 1
                                ? 'Continue to login'
                                : 'Next onboarding page',
                            onPressed: _advanceOrFinish,
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              fixedSize: const Size(56, 56),
                              shape: const CircleBorder(),
                              padding: const EdgeInsets.all(14),
                            ),
                            icon: Icon(
                              currentPage == 1
                                  ? Icons.done
                                  : Icons.chevron_right,
                              size: 28,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),
                  ],
                ),
                // Skip button
                Positioned(
                  top: 16,
                  right: 24,
                  child: AppButton.text(
                    width: 80,
                    height: 40,
                    padding: EdgeInsets.zero,
                    onPressed: _finishOnboarding,
                    text: 'Skip',
                    textColor: AppColors.greyText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPage({
    required String image,
    required String title,
    required String description,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final imgHeight = (height * 0.45).clamp(160.0, 320.0);
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    height: imgHeight,
                    child: Image.asset(
                      image,
                      fit: BoxFit.contain,
                      width: double.infinity,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    title,
                    style: AppTextStyles.titleRegular.copyWith(fontSize: 22.rf).copyWith(
                      fontSize: 26.rf,
                      height: 1.3,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      description,
                      style: AppTextStyles.subtitleRegular.copyWith(
                        fontSize: 16.rf,
                        color: AppColors.greyText,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
