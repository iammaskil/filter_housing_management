import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';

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
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                children: [
                  const Spacer(flex: 1),

                  // Hero Illustration
                  const PasscodeSafeIllustration(),

                  const SizedBox(height: 32),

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

                  const SizedBox(height: 12),

                  // Subtitle description matching Telegram screenshot
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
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

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
