import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../common/widgets/app_button.dart';
import '../../../common/widgets/app_text_form_field.dart';
import '../../../common/colors.dart';
import '../../../common/theme/text_style.dart';
import '../../../common/widgets/loading_widget.dart';
import '../../../utils/utils.dart';
import '../controller/auth_controller.dart';
import '../state/auth_state.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _phoneNumberController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _formkey = GlobalKey<FormState>();

  @override
  void dispose() {
    _phoneNumberController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authNotifier = ref.watch(authControllerProvider.notifier);
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: Stack(alignment: Alignment.center, children: [
          Container(
            decoration: BoxDecoration(
              gradient: AppColors.backgroundGradient,
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    physics: const BouncingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Form(
                                key: _formkey,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Welcome !',
                                      style: AppTextStyles.titleRegular.copyWith(fontSize: 22.rf),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Please login to continue on this app',
                                      style: AppTextStyles.subtitleRegular,
                                    ),
                                    const SizedBox(height: 24),
                                    AppTextFormField(
                                      title: 'Phone number',
                                      hint: 'Enter your phone number',
                                      controller: _phoneNumberController,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      validator: (value) {
                                        if (value == null || value.length < 10) {
                                          return 'Enter a valid number';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                    AppTextFormField(
                                      title: 'Password',
                                      hint: 'Enter your password',
                                      controller: _passwordController,
                                      obscureText: true,
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Password can not be empty';
                                        }
                                        return null;
                                      },
                                    ),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: TextButton(
                                          style: TextButton.styleFrom(
                                            minimumSize: const Size(48, 48),
                                          ),
                                          onPressed: () {
                                            context.push('/forgetPassword');
                                          },
                                          child: Text(
                                            'Forgot Password?',
                                            style: AppTextStyles.titleRegular.copyWith(color: AppColors.primary),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                  ],
                                ),
                              ),
                            ),
                            AppButton.solid(
                              text: 'Login',
                              isLoading: authState.loadingState ==
                                  AuthLoadingState.loading,
                              onPressed: () {
                                closeKeyboard(context);
                                if (_formkey.currentState!.validate()) {
                                  authNotifier.authenticate(
                                      context: context,
                                      phoneNumber: _phoneNumberController.text,
                                      password: _passwordController.text,
                                      ref: ref);
                                }
                              },
                            ),
                            const SizedBox(height: 36),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (authState.loadingState == AuthLoadingState.loading)
            const LoadingWidget()
        ]),
      ),
    );
  }
}
