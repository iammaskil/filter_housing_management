import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';
import '../../../../../common/colors.dart';
import '../../../../../common/theme/text_style.dart';
import '../../../../../common/widgets/app_button.dart';
import '../../../../estate/provider/user_provider.dart';

class ErrorDashboardScreen extends ConsumerWidget {
  const ErrorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userNotifier = ref.watch(userProvider.notifier);

    return Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 5.5.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
                            Icon(
                CupertinoIcons.xmark_octagon,
                color: AppColors.error,
                size: 40,
              ),
              2.sH(),
              Text(
                'An error occured fething estate details details',
                style: AppTextStyles.cardTitle,
                textAlign: TextAlign.center,
              ),
              2.sH(),
              AppButton.solid(
                text: 'Try again',
                onPressed: () {
                  userNotifier.getUser();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
