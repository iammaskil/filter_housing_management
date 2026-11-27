import 'dart:async';
import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/services/passcode_service.dart';
import 'package:filter_housing_management_app/src/modules/activation_guard/activation_guard_provider.dart';
import 'package:filter_housing_management_app/src/modules/auth/repository/auth_repository.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/passcode/passcode_widgets.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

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
  Future<void> _lifecycleUpdates = Future<void>.value();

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
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleUpdates =
        _lifecycleUpdates.then((_) => _handleLifecycleState(state));
    unawaited(_lifecycleUpdates);
  }

  Future<void> _handleLifecycleState(AppLifecycleState state) async {
    if (!mounted) return;
    if (FirebaseAuth.instance.currentUser == null) {
      _pausedTimestamp = null;
      if (ref.read(appLockProvider)) {
        ref.read(appLockProvider.notifier).state = false;
      }
      return;
    }
    final lockService = ref.read(passcodeServiceProvider);
    final isEnabled = await lockService.isPasscodeEnabled();

    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      if (isEnabled) {
        _pausedTimestamp ??= DateTime.now().toUtc();
        final duration = await lockService.getAutoLockSeconds();
        if (duration == -1) {
          await lockService.clearBackgroundedAt();
          _pausedTimestamp = null;
        } else {
          await lockService.saveBackgroundedAt(_pausedTimestamp!);
          if (duration == 0) {
            ref.read(appLockProvider.notifier).state = true;
          }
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

      if (_pausedTimestamp != null) {
        final duration = await lockService.getAutoLockSeconds();
        final shouldLock = isEnabled &&
            PasscodeService.shouldLockAfterBackground(
              lockAfterSeconds: duration,
              backgroundedAt: _pausedTimestamp,
              now: DateTime.now().toUtc(),
            );
        if (shouldLock) {
          ref.read(appLockProvider.notifier).state = true;
        } else {
          await lockService.clearBackgroundedAt();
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
      await _unlockApp();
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
      await _unlockApp();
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

  Future<void> _unlockApp() async {
    await ref.read(passcodeServiceProvider).clearBackgroundedAt();
    if (mounted) {
      ref.read(appLockProvider.notifier).state = false;
    }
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
                    style: AppTextStyles.titleRegular.copyWith(color: AppColors.primary, letterSpacing: 3.5),
                  ),

                  const SizedBox(height: 16),

                  // Lock Icon Illustration
                  const PasscodePadlockIllustration(size: 72),

                  const SizedBox(height: 12),

                  Text(
                    'Enter your passcode',
                    style: AppTextStyles.titleRegular.copyWith(fontSize: 15.rf),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    _errorMessage ?? 'App is locked. Enter your 4 digits.',
                    style: AppTextStyles.subtitleRegular,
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

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
