import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import '../../../common/widgets/app_button.dart';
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
  bool passwordHidden = true;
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
                          child: Form(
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
                                ),
                        ),
                        AppButton.solid(
                          text: 'Login',
                          isLoading: authState.loadingState == AuthLoadingState.loading,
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
