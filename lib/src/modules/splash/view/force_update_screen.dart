import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

class ForceUpdateScreen extends StatelessWidget {
  const ForceUpdateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      body: SafeArea(
        child: Align(
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      color: AppColors.teal.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.system_update_rounded, color: AppColors.teal, size: 40),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Update Required',
                    style: AppTextStyles.titleRegular.copyWith(fontSize: 22.rf),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'A new version of the Filter App is available. To continue using the app, please update to the latest version to enjoy new features and security improvements.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.subtitleRegular.copyWith(height: 1.5),
                  ),
                  const Spacer(flex: 3),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () {
                        // In a production scenario, you would link to the specific App Store / Play Store URL
                        // Or use an in-app update plugin.
                        final appId = Platform.isIOS ? 'idYOUR_APP_ID' : 'com.filterapps.housing';
                        final url = Platform.isIOS
                            ? 'https://apps.apple.com/app/$appId'
                            : 'market://details?id=$appId';
                        launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Update Now',
                        style: AppTextStyles.titleRegular.copyWith(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
