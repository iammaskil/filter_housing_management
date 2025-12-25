import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/modules/settings/state/seetings_state.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';
import '../../../common/widgets/app_text_form_field.dart';
import '../../../common/widgets/loading_widget.dart';
import '../../../utils/utils.dart';
import '../controller/settings_controller.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  final EstateUser user;
  const ChangePasswordScreen({
    super.key,
    required this.user,
  });

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  late TextEditingController _currentPassword;
  late TextEditingController _newPasswordController;
  late TextEditingController _newPasswordConfirmationController;
  final formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPasswordConfirmationController.dispose();
    _newPasswordController.dispose();

    super.dispose();
  }

  @override
  void initState() {
    _currentPassword = TextEditingController();
    _newPasswordController = TextEditingController();
    _newPasswordConfirmationController = TextEditingController();

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final settingsController = ref.watch(settingsControllerProvider.notifier);
    final settingsProvider = ref.watch(settingsControllerProvider);
    // final settingsPictureState = ref.watch(settingsPictureControllerProvider);

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: const Text(
              'Change Password',
            ),
          ),
          body: Column(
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
                            hint: 'Input Current password Here',
                            controller: _currentPassword,
                            validator: (value) {
                              if (value!.isEmpty ||
                                  value != widget.user.password) {
                                return 'Current password not correct';
                              }
                              return null;
                            },
                          ),
                          2.sH(),
                          AppTextFormField(
                            title: 'Password',
                            obscureText: true,
                            hint: 'Input New Password Here',
                            controller: _newPasswordController,
                            validator: (value) {
                              if (value!.length < 8) {
                                return 'Password should consist of about 8 characters';
                              } else if (value == widget.user.password) {
                                return 'You can not use the same password';
                              }
                              return null;
                            },
                          ),
                          2.sH(),
                          AppTextFormField(
                            title: 'Password Confirmation',
                            obscureText: true,
                            hint: 'Input New Password Here',
                            controller: _newPasswordConfirmationController,
                            validator: (value) {
                              if (value! != _newPasswordController.text) {
                                return 'Password do not match';
                              } else if (value == widget.user.password) {
                                return 'You can not use the same password';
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
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      settingsController.updateResidentInfo(
                          widget.user.copyWith(
                              password:
                                  _newPasswordConfirmationController.text),
                          context);
                    }
                    closeKeyboard(context);
                  },
                  child: const Text('Update'),
                ),
              ),
              3.sH()
            ],
          ),
        ),
        settingsProvider.loadingState == SettingsLoadingState.loading
            ? const LoadingWidget()
            : const SizedBox()
      ],
    );
  }
}
