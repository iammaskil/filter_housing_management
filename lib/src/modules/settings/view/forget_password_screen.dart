import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/settings_controller.dart';
import 'package:filter_housing_management_app/src/modules/settings/state/seetings_state.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../common/widgets/app_text_form_field.dart';
import '../../../common/widgets/app_button.dart';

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
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: passwordResetState.isEmailSent
                ? _buildSuccessView(context, ref, passwordResetState, isLoginScreen)
                : _buildFormView(ref, passwordResetState, passwordResetController),
          ),
        ),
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
        showToastMessage(state.error!, true);
        // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
        ref.read(passwordResetStateProvider.notifier).state =
            state.copyWith(error: null);
      });
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 24),

                // ── Icon ──────────────────────────────────
                Center(
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.tealLight,
                    ),
                    child:
                        Icon(Icons.lock_reset, size: 38, color: AppColors.teal),
                  ),
                ),
                const SizedBox(height: 24),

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
                const SizedBox(height: 24),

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
                const SizedBox(height: 24),

                AppButton.solid(
                  text: 'Send Reset Link',
                  isLoading: state.isLoading,
                  onPressed: state.isLoading
                      ? null
                      : () {
                          if (formKey.currentState!.validate()) {
                            controller.sendPasswordResetEmail(
                              emailController.text.trim(),
                            );
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessView(
    BuildContext context,
    WidgetRef ref,
    PasswordResetState state,
    bool isLoginScreen,
  ) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Success Icon ──────────────────────────
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.tealLight,
              ),
              child: Icon(Icons.mark_email_read_rounded,
                  size: 38, color: AppColors.teal),
            ),
          ),
          const SizedBox(height: 24),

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
          const SizedBox(height: 16),

          Text(
            'We\'ve sent a password reset link to your email. Check your inbox and spam folder.',
            style: TextStyle(
              fontSize: 11.rf,
              color: AppColors.textSecondary,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          Text(
            'The link will expire in 1 hour.',
            style: TextStyle(
              fontSize: 10.rf,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),

          if (isLoginScreen)
            AppButton.solid(
              text: 'Back to Login',
              onPressed: () => Navigator.pop(context),
            ),
          const SizedBox(height: 12),

          Center(
            child: TextButton(
              onPressed: () {
                ref.read(passwordResetStateProvider.notifier).resetState();
              },
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
              ),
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
