import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/services/passcode_service.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';

import 'passcode_lock_settings_screen.dart';
import 'passcode_widgets.dart';

class PasscodeVerifyGateScreen extends ConsumerStatefulWidget {
  const PasscodeVerifyGateScreen({super.key});

  @override
  ConsumerState<PasscodeVerifyGateScreen> createState() =>
      _PasscodeVerifyGateScreenState();
}

class _PasscodeVerifyGateScreenState
    extends ConsumerState<PasscodeVerifyGateScreen>
    with SingleTickerProviderStateMixin {
  String _enteredPin = '';
  bool _isError = false;
  String? _errorMessage;
  bool _hasBiometrics = false;

  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final service = ref.read(passcodeServiceProvider);
    final bioEnabled = await service.isBiometricUnlockEnabled();
    final canBio = await service.canUseBiometrics();
    if (mounted && bioEnabled && canBio) {
      setState(() => _hasBiometrics = true);
      // Auto prompt biometrics on screen open
      WidgetsBinding.instance.addPostFrameCallback((_) => _authenticateBiometrics());
    }
  }

  Future<void> _authenticateBiometrics() async {
    final service = ref.read(passcodeServiceProvider);
    final success = await service.authenticateBiometrics(
      reason: 'Authenticate to access Passcode settings',
    );
    if (success && mounted) {
      _unlockSuccess();
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void _onDigitPressed(String digit) {
    if (_enteredPin.length >= 4) return;
    setState(() {
      _isError = false;
      _errorMessage = null;
      _enteredPin += digit;
    });

    if (_enteredPin.length == 4) {
      _verifyPin(_enteredPin);
    }
  }

  void _onDeletePressed() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _isError = false;
        _errorMessage = null;
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      });
    }
  }

  Future<void> _verifyPin(String pin) async {
    final service = ref.read(passcodeServiceProvider);
    final isValid = await service.verifyPasscode(pin);
    if (isValid && mounted) {
      _unlockSuccess();
    } else {
      setState(() {
        _isError = true;
        _errorMessage = 'Incorrect passcode. Try again.';
      });
      _shakeController.forward(from: 0.0);
      Future.delayed(const Duration(milliseconds: 450), () {
        if (mounted) {
          setState(() {
            _enteredPin = '';
          });
        }
      });
    }
  }

  void _unlockSuccess() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const PasscodeLockSettingsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: const CustomAppBar(
        title: 'PASSCODE LOCK',
        subtitle: 'Security Challenge',
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                const SizedBox(height: 16),

                // Top Key/Lock Illustration
                const PasscodePadlockIllustration(size: 80),

                const SizedBox(height: 16),

                // Title
                Text(
                  'Enter your passcode',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15.rf,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 8),

                // Subtitle
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    _errorMessage ??
                        'Please enter your 4-digit passcode to modify lock settings.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.rf,
                      color: _isError ? AppColors.statusBlocked : AppColors.textSecondary,
                      height: 1.45,
                      fontWeight: _isError ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // 4 Dots Indicator
                PasscodeDotIndicator(
                  length: _enteredPin.length,
                  isError: _isError,
                  shakeAnimation: _shakeController,
                ),

                const Spacer(),

                // Numeric Keypad
                PasscodeNumericKeypad(
                  onDigitPressed: _onDigitPressed,
                  onDeletePressed: _onDeletePressed,
                  showBiometric: _hasBiometrics,
                  onBiometricPressed: _authenticateBiometrics,
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
