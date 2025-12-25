// ignore_for_file: use_build_context_synchronously

import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sizer/sizer.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = PageController();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            3.sH(),
            Expanded(
                child: PageView(
              controller: controller,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5.w),
                  child: Column(
                    children: [
                      Expanded(
                        child: SizedBox(
                          width: double.infinity,
                          child: Image.asset(
                            AppAssets.onboard_one,
                            fit: BoxFit.fill,
                          ),
                        ),
                      ),
                      4.sH(),
                      Text(
                        'Introducing Filter your best buddy ',
                        style: AppTextStyles.onboardingTitle,
                      ),
                      1.5.sH(),
                      Text(
                        'Take part in decision making and meetings in your estate in the comfort of your home ',
                        style: AppTextStyles.estateInfoCardText.copyWith(
                          color: AppColors.greyText,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5.w),
                  child: Column(
                    children: [
                      Expanded(
                        child: SizedBox(
                          width: double.infinity,
                          child: Image.asset(
                            AppAssets.onboard_two,
                            fit: BoxFit.fill,
                          ),
                        ),
                      ),
                      4.sH(),
                      Text(
                        'Keeping Your Environment Safe',
                        style: AppTextStyles.onboardingTitle,
                      ),
                      1.5.sH(),
                      Text(
                        'Filter is here to help you keep your environment safe from unwanted visitors',
                        style: AppTextStyles.estateInfoCardText.copyWith(
                          color: AppColors.greyText,
                        ),
                      ),
                    ],
                  ),
                )
              ],
            )),
            3.sH(),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 5.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SmoothPageIndicator(
                    effect: ExpandingDotsEffect(
                      dotHeight: 7,
                      dotWidth: 10,
                      activeDotColor: AppColors.primary,
                    ),
                    controller: controller,
                    count: 2,
                  ),
                  GestureDetector(
                    onTap: () async {
                      if (controller.page! < 1) {
                        controller.nextPage(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeIn);
                      } else {
                        final SharedPreferences prefs =
                            await SharedPreferences.getInstance();
                        context.go(AppRoutes.login);
                        prefs.setBool('onboarding_done', true);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.chevron_right,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  )
                ],
              ),
            ),
            6.sH(),
          ],
        ),
      ),
    );
  }
}
