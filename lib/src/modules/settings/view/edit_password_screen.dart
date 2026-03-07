import 'package:filter_housing_management_app/src/modules/settings/controller/settings_controller.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/forget_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';

import '../../../common/theme/text_style.dart';
import '../../../common/colors.dart';
import '../../../common/widgets/app_text_form_field.dart';
import '../../../common/widgets/loading_widget.dart';
import '../../../utils/extentions.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({
    super.key,
  });

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  late TextEditingController _currentPasswordController;
  late TextEditingController _newPasswordController;
  late TextEditingController _confirmPasswordController;
  final formKey = GlobalKey<FormState>();
  // final bool _isLoading = false;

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
          appBar: AppBar(
            title: Text('Change Password', style: AppTextStyles.appBarTitle),
          ),
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8.0.w),
                      child: Form(
                        key: formKey,
                        child: Column(
                          children: [
                            2.sH(),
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
                                  style: AppTextStyles.smallLabel.copyWith(
                                    color: AppColors.primary,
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
                            2.sH(),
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
                            2.sH(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                2.sH(),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.0.w),
                  child: ElevatedButton(
                    onPressed: passWordResetState.isLoading
                        ? null
                        : () async {
                            if (formKey.currentState!.validate()) {
                              await passWordResetController.reauthenticateUser(
                                _currentPasswordController.text.trim(),
                                _newPasswordController.text.trim(),
                              );
                            }
                          },
                    child: const Text('Update Password'),
                  ),
                ),
                3.sH()
              ],
            ),
          ),
        ),
        if (passWordResetState.isLoading) const LoadingWidget(),
      ],
    );
  }
}
