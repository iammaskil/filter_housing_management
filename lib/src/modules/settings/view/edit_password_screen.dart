import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/settings_controller.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/forget_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';

import '../../../common/widgets/app_text_form_field.dart';
import '../../../common/widgets/loading_widget.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  late TextEditingController _currentPasswordController;
  late TextEditingController _newPasswordController;
  late TextEditingController _confirmPasswordController;
  final formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _confirmPasswordController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final passWordResetState = ref.watch(passwordResetStateProvider);
    final passWordResetController =
        ref.read(passwordResetStateProvider.notifier);
    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.bgBase,
          appBar: CustomAppBar(
            title: 'CHANGE PASSWORD',
            subtitle: 'Account Security',
          ),
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding:
                        EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                    child: Form(
                      key: formKey,
                      child: Column(
                        children: [
                          ScreenNote(
                            icon: Icons.lock_outline_rounded,
                            iconColor: AppColors.teal,
                            backgroundColor: AppColors.tealLight,
                            text:
                                'Update your password regularly to keep your account secure.',
                          ),
                          SizedBox(height: 3.h),
                          AppTextFormField(
                            obscureText: true,
                            title: 'Current Password',
                            hint: 'Enter your current password',
                            controller: _currentPasswordController,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your current password';
                              }
                              return null;
                            },
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const ForgotPasswordScreen(
                                      isLoginScreen: false,
                                    ),
                                  ),
                                );
                              },
                              child: Text(
                                'Forgot Password?',
                                style: TextStyle(
                                  fontSize: 10.rf,
                                  color: AppColors.teal,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          AppTextFormField(
                            title: 'New Password',
                            obscureText: true,
                            hint: 'Enter your new password',
                            controller: _newPasswordController,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter a new password';
                              }
                              if (value.length < 6) {
                                return 'Password must be at least 6 characters';
                              }
                              if (value == _currentPasswordController.text) {
                                return 'New password must be different from current password';
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 2.h),
                          AppTextFormField(
                            title: 'Confirm New Password',
                            obscureText: true,
                            hint: 'Confirm your new password',
                            controller: _confirmPasswordController,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please confirm your password';
                              }
                              if (value != _newPasswordController.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 2.h),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── Sticky Bottom Action ─────────────────────────────
                Container(
                  padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 4.h),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                        top: BorderSide(color: AppColors.border)),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 6.5.h,
                    child: ElevatedButton(
                      onPressed: passWordResetState.isLoading
                          ? null
                          : () async {
                              if (formKey.currentState!.validate()) {
                                await passWordResetController
                                    .reauthenticateUser(
                                  context,
                                  _currentPasswordController.text.trim(),
                                  _newPasswordController.text.trim(),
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
                        'Update Password',
                        style: TextStyle(
                            fontSize: 13.rf,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (passWordResetState.isLoading) const LoadingWidget(),
      ],
    );
  }
}
