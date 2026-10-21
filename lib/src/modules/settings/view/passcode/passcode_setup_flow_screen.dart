import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/services/passcode_service.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:oktoast/oktoast.dart';

import 'passcode_lock_settings_screen.dart';
import 'passcode_widgets.dart';

enum PasscodeStep {
  verifyCurrent, // only if changing passcode
  enterNew,
  confirmNew,
}

class PasscodeSetupFlowScreen extends ConsumerStatefulWidget {
  final bool isChangingPasscode;

  const PasscodeSetupFlowScreen({
    super.key,
    this.isChangingPasscode = false,
  });

  @override
  ConsumerState<PasscodeSetupFlowScreen> createState() =>
      _PasscodeSetupFlowScreenState();
}

class _PasscodeSetupFlowScreenState extends ConsumerState<PasscodeSetupFlowScreen>
    with SingleTickerProviderStateMixin {
  late PasscodeStep _currentStep;
  String _enteredPin = '';
  String _firstEnteredPin = '';
  bool _isError = false;
  String? _errorMessage;

  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _currentStep = widget.isChangingPasscode
        ? PasscodeStep.verifyCurrent
        : PasscodeStep.enterNew;

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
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
      _processFourDigits(_enteredPin);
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

  Future<void> _processFourDigits(String pin) async {
    final service = ref.read(passcodeServiceProvider);

    switch (_currentStep) {
      case PasscodeStep.verifyCurrent:
        final isValid = await service.verifyPasscode(pin);
        if (isValid) {
          setState(() {
            _currentStep = PasscodeStep.enterNew;
            _enteredPin = '';
          });
        } else {
          _triggerError('Incorrect passcode. Please try again.');
        }
        break;

      case PasscodeStep.enterNew:
        setState(() {
          _firstEnteredPin = pin;
          _enteredPin = '';
          _currentStep = PasscodeStep.confirmNew;
        });
        break;

      case PasscodeStep.confirmNew:
        if (pin == _firstEnteredPin) {
          await service.setPasscode(pin);
          showToast(
            widget.isChangingPasscode
                ? ' Passcode updated successfully '
                : ' Passcode enabled successfully ',
            position: ToastPosition.top,
            backgroundColor: AppColors.primary,
          );

          if (!mounted) return;
          if (widget.isChangingPasscode) {
            Navigator.pop(context, true);
          } else {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => const PasscodeLockSettingsScreen(),
              ),
            );
          }
        } else {
          _triggerError('Passcodes do not match. Try again.');
          // Reset back to enterNew step after a brief pause
          Future.delayed(const Duration(milliseconds: 650), () {
            if (mounted) {
              setState(() {
                _firstEnteredPin = '';
                _enteredPin = '';
                _currentStep = PasscodeStep.enterNew;
              });
            }
          });
        }
        break;
    }
  }

  void _triggerError(String message) {
    setState(() {
      _isError = true;
      _errorMessage = message;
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

  String get _title {
    switch (_currentStep) {
      case PasscodeStep.verifyCurrent:
        return 'Enter current passcode';
      case PasscodeStep.enterNew:
        return widget.isChangingPasscode
            ? 'Create a new passcode'
            : 'Create a passcode';
      case PasscodeStep.confirmNew:
        return 'Re-enter your passcode';
    }
  }

  String get _subtitle {
    switch (_currentStep) {
      case PasscodeStep.verifyCurrent:
        return 'Please enter your current 4-digit passcode to proceed.';
      case PasscodeStep.enterNew:
        return 'Please enter any 4 digits that you will use to unlock your app.';
      case PasscodeStep.confirmNew:
        return 'If you forget your passcode, you will need to log out of your account.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
        title: widget.isChangingPasscode ? 'CHANGE PASSCODE' : 'CREATE PASSCODE',
        subtitle: 'Security',
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                const SizedBox(height: 12),

                // Top Key Illustration
                const PasscodePadlockIllustration(size: 80),

                const SizedBox(height: 16),

                // Title
                Text(
                  _title,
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
                    _errorMessage ?? _subtitle,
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

                // 4 Dots Indicator with Shake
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
