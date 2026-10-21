import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/services/passcode_service.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/activation_guard/activation_guard_provider.dart';
import 'package:filter_housing_management_app/src/modules/auth/controller/auth_controller.dart';
import 'package:filter_housing_management_app/src/modules/auth/repository/auth_repository.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/passcode/passcode_widgets.dart';

final appLockProvider = StateProvider<bool>((ref) => false);

// ── Lifecycle observer ────────────────────────────────────────────────────────

class AppLifecycleObserver extends ConsumerStatefulWidget {
  final Widget child;
  const AppLifecycleObserver({super.key, required this.child});

  @override
  ConsumerState<AppLifecycleObserver> createState() =>
      _AppLifecycleObserverState();
}

class _AppLifecycleObserverState extends ConsumerState<AppLifecycleObserver>
    with WidgetsBindingObserver {
  DateTime? _pausedTimestamp;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    final lockService = ref.read(passcodeServiceProvider);
    final isEnabled = await lockService.isPasscodeEnabled();

    // `paused` = user pressed home / switched apps / screen turned off
    if (state == AppLifecycleState.paused) {
      if (isEnabled) {
        _pausedTimestamp = DateTime.now();
        final duration = await lockService.getAutoLockSeconds();
        if (duration == 0) {
          // Immediately
          ref.read(appLockProvider.notifier).state = true;
        }
      }
    }

    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        ref.read(activationControllerProvider).validateSessionOnResume(
              ref.read(authRepositoryProvider),
              context,
            );
      }

      if (isEnabled && _pausedTimestamp != null) {
        final duration = await lockService.getAutoLockSeconds();
        // If duration > 0, check if elapsed time exceeds the duration
        if (duration > 0) {
          final elapsed =
              DateTime.now().difference(_pausedTimestamp!).inSeconds;
          if (elapsed >= duration) {
            ref.read(appLockProvider.notifier).state = true;
          }
        }
        _pausedTimestamp = null;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // ── Realtime Global Single-Device Watcher ──────────────────────────────
    ref.listen<AsyncValue<String?>>(userActiveDeviceStreamProvider,
        (previous, next) {
      if (next.hasValue && next.value != null && mounted) {
        ref.read(activationControllerProvider).takeAction(
              ref.read(authRepositoryProvider),
              context,
            );
      }
    });

    return widget.child;
  }
}

// ── Lock guard ────────────────────────────────────────────────────────────────

class LockGuard extends ConsumerWidget {
  final Widget child;
  const LockGuard({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLocked = ref.watch(appLockProvider);

    return Stack(
      children: [
        child,
        if (isLocked)
          const Positioned.fill(
            child: _AppLockScreen(),
          ),
      ],
    );
  }
}

// ── Passcode Lock Screen ──────────────────────────────────────────────────────

class _AppLockScreen extends ConsumerStatefulWidget {
  const _AppLockScreen();

  @override
  ConsumerState<_AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<_AppLockScreen>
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

    _initBiometrics();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _initBiometrics() async {
    final service = ref.read(passcodeServiceProvider);
    final isBioEnabled = await service.isBiometricUnlockEnabled();
    final canBio = await service.canUseBiometrics();

    if (mounted && isBioEnabled && canBio) {
      setState(() => _hasBiometrics = true);
      // Auto prompt biometrics on lock screen display
      WidgetsBinding.instance.addPostFrameCallback((_) => _authenticateBiometrics());
    }
  }

  Future<void> _authenticateBiometrics() async {
    final service = ref.read(passcodeServiceProvider);
    final success = await service.authenticateBiometrics(
      reason: 'Authenticate to unlock Filter Resident',
    );
    if (success && mounted) {
      _unlockApp();
    }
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
      _unlockApp();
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

  void _unlockApp() {
    ref.read(appLockProvider.notifier).state = false;
  }

  void _showForgotPasscodeDialog() {
    showDialog(
      context: context,
      builder: (dialogCtx) => Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              'Forgot Passcode?',
              style: TextStyle(
                fontSize: 14.rf,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            content: Text(
              'To unlock your app, you will need to log out and sign in again with your email and password.',
              style: TextStyle(
                fontSize: 11.rf,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(dialogCtx);
                  _unlockApp();
                  await ref.read(authControllerProvider.notifier).signOut();
                },
                child: Text(
                  'Log Out',
                  style: TextStyle(
                    color: AppColors.statusBlocked,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: Material(
        color: AppColors.bgBase.withValues(alpha: 0.94),
        child: SafeArea(
          child: Align(
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  const SizedBox(height: 24),

                  // App Name Brand
                  Text(
                    'FILTER RESIDENT',
                    style: TextStyle(
                      fontSize: 11.rf,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      letterSpacing: 3.5,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Lock Icon Illustration
                  const PasscodePadlockIllustration(size: 72),

                  const SizedBox(height: 12),

                  Text(
                    'Enter your passcode',
                    style: TextStyle(
                      fontSize: 15.rf,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    _errorMessage ?? 'App is locked. Enter your 4 digits.',
                    style: TextStyle(
                      fontSize: 10.rf,
                      fontWeight: _isError ? FontWeight.w600 : FontWeight.w400,
                      color: _isError
                          ? AppColors.statusBlocked
                          : AppColors.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 4 Dot Indicator with Shake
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

                  const SizedBox(height: 8),

                  // Forgot Passcode Button
                  TextButton(
                    onPressed: _showForgotPasscodeDialog,
                    child: Text(
                      'Forgot Passcode?',
                      style: TextStyle(
                        fontSize: 10.5.rf,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}