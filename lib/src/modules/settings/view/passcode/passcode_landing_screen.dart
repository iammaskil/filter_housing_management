import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:sizer/sizer.dart';

import 'passcode_setup_flow_screen.dart';
import 'passcode_widgets.dart';

class PasscodeLandingScreen extends StatelessWidget {
  const PasscodeLandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: const CustomAppBar(
        title: 'PASSCODE LOCK',
        subtitle: 'Security',
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
          child: Column(
            children: [
              const Spacer(flex: 1),

              // Hero Illustration
              const PasscodeSafeIllustration(),

              SizedBox(height: 4.h),

              // Title
              Text(
                'Passcode Lock',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18.rf,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),

              SizedBox(height: 1.5.h),

              // Subtitle description matching Telegram screenshot
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w),
                child: Text(
                  'When a passcode is set, your app is protected whenever you leave it. You can unlock with your 4-digit passcode or fingerprint.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.rf,
                    color: AppColors.textSecondary,
                    height: 1.55,
                  ),
                ),
              ),

              const Spacer(flex: 2),

              // Enable Passcode Action
              AppButton.solid(
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => const PasscodeSetupFlowScreen(),
                    ),
                  );
                },
                text: 'Enable Passcode',
                backgroundColor: AppColors.primary,
                borderRadius: 14,
                height: 52,
              ),

              SizedBox(height: 2.h),
            ],
          ),
        ),
      ),
    );
  }
}
