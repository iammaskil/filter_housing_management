import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import '../../../common/colors.dart';
import '../../../common/theme/text_style.dart';
import '../../../common/widgets/loading_widget.dart';
import '../../../utils/utils.dart';
import '../controller/auth_controller.dart';
import '../state/auth_state.dart';
import 'package:filter_housing_management_app/src/common/services/biometric_service.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _phoneNumberController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool passwordHidden = true;
  final _formkey = GlobalKey<FormState>();

  @override
  void dispose() {
    _phoneNumberController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _biometricsEnabled = false;
  bool _showPasswordForm = true;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _attemptBiometricLogin();
    });
  }

  Future<void> _checkBiometrics() async {
    final service = ref.read(biometricServiceProvider);
    final enabled = await service.isBiometricEnabled();
    final creds = enabled ? await service.getStoredCredentials() : null;

    if (mounted) {
      setState(() {
        _biometricsEnabled = enabled && creds != null;
        _showPasswordForm = !_biometricsEnabled;
      });
    }
  }

  Future<void> _attemptBiometricLogin() async {
    final service = ref.read(biometricServiceProvider);
    final enabled = await service.isBiometricEnabled();
    if (!enabled) return;

    final creds = await service.getStoredCredentials();
    if (creds == null) {
      if (mounted) {
        showToastMessage('No biometric credentials found. Please login with password first.', true);
      }
      return;
    }

    final authenticated = await service.authenticate();
    if (authenticated && mounted) {
      ref.read(authControllerProvider.notifier).authenticate(
        context: context,
        phoneNumber: creds['phone']!,
        password: creds['password']!,
        ref: ref,
      );
    }
  }

  Widget _buildBiometricView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Welcome Back!', style: AppTextStyles.headings),
        1.sH(),
        Text('Use your biometrics to login quickly', style: AppTextStyles.subHeadings),
        5.sH(),
        InkWell(
          onTap: () => _attemptBiometricLogin(),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: EdgeInsets.all(4.w),
            child: Column(
              children: [
                Icon(Icons.fingerprint_rounded, size: 25.w, color: AppColors.teal),
                2.sH(),
                Text('Tap to login with Biometrics',
                    style: AppTextStyles.cardTitle.copyWith(color: AppColors.teal, fontSize: 16.rf)),
              ],
            ),
          ),
        ),
        3.sH(),
      ],
    );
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
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 8.w),
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _showPasswordForm
                              ? Form(
                                  key: _formkey,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Welcome !',
                                        style: AppTextStyles.headings,
                                      ),
                                      1.sH(),
                                      Text(
                                        'Please login to continue on this app',
                                        style: AppTextStyles.subHeadings,
                                      ),
                                      3.sH(),
                                      TextFormField(
                                        controller: _phoneNumberController,
                                        decoration: const InputDecoration(
                                          label: Text('Phone number'),
                                        ),
                                        validator: (value) {
                                          if (value!.length < 10) {
                                            return 'Enter a valid number';
                                          }
                                          return null;
                                        },
                                      ),
                                      2.5.sH(),
                                      TextFormField(
                                        controller: _passwordController,
                                        obscureText: passwordHidden,
                                        decoration: InputDecoration(
                                          suffixIcon: InkWell(
                                            onTap: () {
                                              setState(() {
                                                passwordHidden = !passwordHidden;
                                              });
                                            },
                                            child: Icon(
                                              passwordHidden == true
                                                  ? Icons.visibility
                                                  : Icons.visibility_off,
                                              size: 20,
                                            ),
                                          ),
                                          label: const Text('Password'),
                                        ),
                                        validator: (value) {
                                          if (value!.isEmpty) {
                                            return 'Password can not be empty';
                                          }
                                          return null;
                                        },
                                      ),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: Padding(
                                          padding: EdgeInsets.only(top: 1.h),
                                          child: TextButton(
                                            onPressed: () {
                                              context.push('/forgetPassword');
                                            },
                                            child: Text(
                                              'Forgot Password?',
                                              style: AppTextStyles.textButton,
                                            ),
                                          ),
                                        ),
                                      ),
                                      3.sH(),
                                    ],
                                  ),
                                )
                              : _buildBiometricView(),
                        ),
                        if (_showPasswordForm)
                          ElevatedButton(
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
                            child: const Text('Login'),
                          ),
                        if (_biometricsEnabled) ...[
                          3.sH(),
                          Center(
                            child: TextButton(
                              onPressed: () {
                                setState(() {
                                  _showPasswordForm = !_showPasswordForm;
                                });
                              },
                              child: Text(
                                _showPasswordForm
                                    ? 'Login with Biometrics instead'
                                    : 'Login with Password instead',
                                style: AppTextStyles.textButton.copyWith(color: AppColors.teal),
                              ),
                            ),
                          ),
                        ],
                        5.sH()
                      ],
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
