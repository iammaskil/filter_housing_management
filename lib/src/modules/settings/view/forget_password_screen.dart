import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/settings_controller.dart';
import 'package:filter_housing_management_app/src/modules/settings/state/seetings_state.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';
import '../../../common/widgets/app_text_form_field.dart';
import '../../../common/widgets/loading_widget.dart';

class ForgotPasswordScreen extends ConsumerWidget {
  final bool isLoginScreen;
  const ForgotPasswordScreen({super.key, required this.isLoginScreen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passwordResetState = ref.watch(passwordResetStateProvider);
    final passwordResetController =
        ref.read(passwordResetStateProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
        title: 'FORGOT PASSWORD',
        subtitle: 'Account Recovery',
      ),
      body: passwordResetState.isEmailSent
          ? _buildSuccessView(ref, passwordResetState, isLoginScreen)
          : _buildFormView(ref, passwordResetState, passwordResetController),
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
        showToastMessage(state.error!, true);
        // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
        ref.read(passwordResetStateProvider.notifier).state =
            state.copyWith(error: null);
      });
    }

    return Stack(
      children: [
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ScreenNote(
                  icon: Icons.lock_reset_rounded,
                  iconColor: AppColors.teal,
                  backgroundColor: AppColors.tealLight,
                  text:
                      'Enter your email address and we\'ll send you a link to reset your password.',
                ),
                SizedBox(height: 3.h),

                // ── Icon ──────────────────────────────────
                Center(
                  child: Container(
                    width: 20.w,
                    height: 20.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.tealLight,
                    ),
                    child:
                        Icon(Icons.lock_reset, size: 10.w, color: AppColors.teal),
                  ),
                ),
                SizedBox(height: 3.h),

                Text(
                  'Reset Your Password',
                  style: TextStyle(
                    fontSize: 17.rf,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 3.h),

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
                SizedBox(height: 3.h),

                SizedBox(
                  width: double.infinity,
                  height: 6.5.h,
                  child: ElevatedButton(
                    onPressed: state.isLoading
                        ? null
                        : () {
                            if (formKey.currentState!.validate()) {
                              controller.sendPasswordResetEmail(
                                emailController.text.trim(),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      'Send Reset Link',
                      style: TextStyle(
                          fontSize: 13.rf,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2),
                    ),
                  ),
                ),
              ],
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
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 4.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Success Icon ──────────────────────────
          Center(
            child: Container(
              width: 22.w,
              height: 22.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.tealLight,
              ),
              child: Icon(Icons.mark_email_read_rounded,
                  size: 10.w, color: AppColors.teal),
            ),
          ),
          SizedBox(height: 3.h),

          Text(
            'Check Your Email',
            style: TextStyle(
              fontSize: 17.rf,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 2.h),

          Text(
            'We\'ve sent a password reset link to your email. Check your inbox and spam folder.',
            style: TextStyle(
              fontSize: 11.rf,
              color: AppColors.textSecondary,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 1.h),

          Text(
            'The link will expire in 1 hour.',
            style: TextStyle(
              fontSize: 10.rf,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 4.h),

          if (isLoginScreen)
            SizedBox(
              width: double.infinity,
              height: 6.5.h,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ref.context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  'Back to Login',
                  style: TextStyle(
                      fontSize: 13.rf,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2),
                ),
              ),
            ),
          SizedBox(height: 1.5.h),

          Center(
            child: TextButton(
              onPressed: () {
                ref.read(passwordResetStateProvider.notifier).resetState();
              },
              child: Text(
                'Try Another Email',
                style: TextStyle(
                  fontSize: 11.rf,
                  color: AppColors.teal,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
