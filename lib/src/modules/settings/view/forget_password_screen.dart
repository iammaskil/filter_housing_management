import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/settings_controller.dart';
import 'package:filter_housing_management_app/src/modules/settings/state/seetings_state.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:path/path.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import '../../../common/widgets/app_text_form_field.dart';
import '../../../common/widgets/loading_widget.dart';
import '../../../utils/extentions.dart';

class ForgotPasswordScreen extends ConsumerWidget {
  final bool isLoginScreen;
  const ForgotPasswordScreen({super.key, required this.isLoginScreen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passwordResetState = ref.watch(passwordResetStateProvider);
    final passwordResetController =
        ref.read(passwordResetStateProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Forgot Password',
          style: AppTextStyles.appBarTitle.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: passwordResetState.isEmailSent
          ? _buildSuccessView(
              ref,
              passwordResetState,
              isLoginScreen,
            )
          : _buildFormView(
              ref,
              passwordResetState,
              passwordResetController,
            ),
    );
  }

  Widget _buildFormView(
    WidgetRef ref,
    PasswordResetState state,
    PasswordResetController controller,
  ) {
    final emailController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    // Show error toast when there's an error
    if (state.error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Use your global toast here
        showToastMessage(state.error!, true);
        // Clear error after showing
        ref.read(passwordResetStateProvider.notifier).state =
            state.copyWith(error: null);
      });
    }

    return Stack(
      children: [
        SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.0.w),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  4.sH(),
                  Icon(
                    Icons.lock_reset,
                    size: 80,
                    color: Theme.of(ref.context).primaryColor,
                  ),
                  3.sH(),
                  Text(
                    'Reset Your Password',
                    style: AppTextStyles.headings.copyWith(
                      fontSize: (20 * AppTextStyles.fontScale).rf,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  2.sH(),
                  Text(
                    'Enter your email address and we\'ll send you a link to reset your password.',
                    style: AppTextStyles.smallLabel.copyWith(
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  4.sH(),
                  AppTextFormField(
                    title: 'Email Address',
                    hint: 'Enter your email',
                    controller: emailController,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your email';
                      }
                      final emailRegex =
                          RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                      if (!emailRegex.hasMatch(value)) {
                        return 'Please enter a valid email';
                      }
                      return null;
                    },
                  ),
                  3.sH(),
                  ElevatedButton(
                    onPressed: state.isLoading
                        ? null
                        : () {
                            if (formKey.currentState!.validate()) {
                              controller.sendPasswordResetEmail(
                                emailController.text.trim(),
                              );
                            }
                          },
                    child: const Text('Send Reset Link'),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (state.isLoading) const LoadingWidget(),
      ],
    );
  }

  Widget _buildSuccessView(
    WidgetRef ref,
    PasswordResetState state,
    bool isLoginScreen,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.0.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.mark_email_read,
            size: 100,
            color: Colors.green,
          ),
          3.sH(),
          Text(
            'Check Your Email/Spam Folder',
            style: AppTextStyles.headings.copyWith(
              fontSize: (19 * AppTextStyles.fontScale).rf,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          2.sH(),
          Text(
            'We\'ve sent a password reset link to:',
            style: AppTextStyles.smallLabel.copyWith(
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          3.sH(),
          Text(
            'Click the link in the email to reset your password. The link will expire in 1 hour.',
            style: AppTextStyles.smallLabel.copyWith(
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          4.sH(),
          isLoginScreen
              ? ElevatedButton(
                  onPressed: () => Navigator.pop(ref.context),
                  child: const Text('Back to Login'),
                )
              : SizedBox.shrink(),
          2.sH(),
          TextButton(
            onPressed: () {
              ref.read(passwordResetStateProvider.notifier).resetState();
            },
            child: Text(
              'Try Another Email',
              style: AppTextStyles.textButton.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
