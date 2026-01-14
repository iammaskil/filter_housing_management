// ignore_for_file: use_build_context_synchronously
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sizer/sizer.dart';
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
    controller.addListener(() {
      setState(() {
        currentPage = controller.page?.round() ?? 0;
      });
    });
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
        child: Stack(
          children: [
            Column(
              children: [
                4.sH(), // Top spacing
                Flexible(
                  child: PageView(
                    controller: controller,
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
                      // Add more pages here if you have additional illustrations
                      // _buildPage(
                      //   image: AppAssets.onboard_three,
                      //   title: 'Get Started Today',
                      //   description: 'Join your estate community and experience seamless management.',
                      // ),
                    ],
                  ),
                ),
                4.sH(),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6.w),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SmoothPageIndicator(
                        controller: controller,
                        count: 2, // Update if you add more pages
                        effect: ExpandingDotsEffect(
                          dotHeight: 8,
                          dotWidth: 12,
                          activeDotColor: AppColors.primary,
                          dotColor: AppColors.primary.withOpacity(0.3),
                          expansionFactor: 4,
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          if (currentPage < 1) {
                            // Update count if more pages
                            controller.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          } else {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool('onboarding_done', true);
                            context.go(AppRoutes.login);
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withOpacity(0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(
                            currentPage == 1
                                ? Icons.done
                                : Icons.chevron_right, // Update if more pages
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                8.sH(),
              ],
            ),
            // Skip button
            Positioned(
              top: 2.h,
              right: 6.w,
              child: TextButton(
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('onboarding_done', true);
                  context.go(AppRoutes.login);
                },
                child: Text(
                  'Skip',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 16.rf,
                    color: AppColors.greyText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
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
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 6.w),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    height: height * 0.5,
                    child: Image.asset(
                      image,
                      fit: BoxFit.contain,
                      width: double.infinity,
                    ),
                  ),
                  4.sH(),
                  Text(
                    title,
                    style: AppTextStyles.onboardingTitle.copyWith(
                      fontSize: 26.rf,
                      height: 1.3,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  3.sH(),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                    child: Text(
                      description,
                      style: AppTextStyles.estateInfoCardText.copyWith(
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
