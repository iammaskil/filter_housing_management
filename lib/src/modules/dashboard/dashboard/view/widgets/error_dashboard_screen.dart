import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  CupertinoIcons.xmark_octagon,
                  color: AppColors.error,
                  size: 40,
                ),
                const SizedBox(height: 16),
                Text(
                  'An error occurred fetching estate details',
                  style: AppTextStyles.titleRegular,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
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
      ),
    );
  }
}
