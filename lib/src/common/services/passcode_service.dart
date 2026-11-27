import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

final passcodeServiceProvider = Provider<PasscodeService>((ref) {
  return PasscodeService();
});

class PasscodeService {
  final LocalAuthentication _auth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  static const String _keyPasscode = 'app_lock_passcode_pin';
  static const String _keyPasscodeEnabled = 'app_lock_passcode_enabled';
  static const String _keyBiometricEnabled = 'app_lock_biometric_enabled';
  static const String _keyAutoLockSeconds = 'app_lock_autolock_seconds';
  static const String _keyBackgroundedAt = 'app_lock_backgrounded_at';

  /// Default auto-lock duration in seconds (1 minute)
  static const int defaultAutoLockSeconds = 60;

  // ── PASSCODE MANAGEMENT ────────────────────────────────────────────────────

  /// Check if a passcode has been created and enabled
  Future<bool> isPasscodeEnabled() async {
    final enabled = await _secureStorage.read(key: _keyPasscodeEnabled);
    if (enabled != 'true') return false;
    final pin = await _secureStorage.read(key: _keyPasscode);
    return pin != null && pin.length == 4;
  }

  /// Sets or updates the 4-digit passcode
  Future<void> setPasscode(String pin) async {
    if (pin.length != 4) {
      throw ArgumentError('Passcode must be exactly 4 digits');
    }
    await _secureStorage.write(key: _keyPasscode, value: pin);
    await _secureStorage.write(key: _keyPasscodeEnabled, value: 'true');
    await clearBackgroundedAt();

    // If auto-lock duration is not set yet, initialize to default (60 seconds)
    final existingDuration =
        await _secureStorage.read(key: _keyAutoLockSeconds);
    if (existingDuration == null) {
      await setAutoLockSeconds(defaultAutoLockSeconds);
    }

    // Default biometric unlock to enabled if hardware is available
    final existingBio = await _secureStorage.read(key: _keyBiometricEnabled);
    if (existingBio == null) {
      final canBio = await canUseBiometrics();
      await _secureStorage.write(
          key: _keyBiometricEnabled, value: canBio ? 'true' : 'false');
    }
  }

  /// Verifies entered PIN against stored passcode
  Future<bool> verifyPasscode(String pin) async {
    final storedPin = await _secureStorage.read(key: _keyPasscode);
    return storedPin != null && storedPin == pin;
  }

  /// Completely disables passcode lock
  Future<void> disablePasscode() async {
    await _secureStorage.delete(key: _keyPasscode);
    await _secureStorage.delete(key: _keyPasscodeEnabled);
    await _secureStorage.delete(key: _keyBiometricEnabled);
    await _secureStorage.delete(key: _keyAutoLockSeconds);
    await _secureStorage.delete(key: _keyBackgroundedAt);
  }

  // ── BIOMETRIC UNLOCK ───────────────────────────────────────────────────────

  /// Checks if device has biometric hardware and enrolled credentials
  Future<bool> canUseBiometrics() async {
    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool canAuthenticate =
          canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
      return canAuthenticate;
    } on PlatformException catch (_) {
      return false;
    }
  }

  /// Check if biometric unlock is enabled
  Future<bool> isBiometricUnlockEnabled() async {
    final bioEnabled = await _secureStorage.read(key: _keyBiometricEnabled);
    return bioEnabled == 'true';
  }

  /// Set biometric unlock preference
  Future<void> setBiometricUnlockEnabled(bool enabled) async {
    await _secureStorage.write(
        key: _keyBiometricEnabled, value: enabled ? 'true' : 'false');
  }

  /// Prompt system biometric dialog for unlock
  Future<bool> authenticateBiometrics({
    String reason = 'Authenticate to unlock app',
  }) async {
    final canUse = await canUseBiometrics();
    if (!canUse) return false;

    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
    } on PlatformException catch (_) {
      return false;
    }
  }

  // ── AUTO-LOCK DURATION ─────────────────────────────────────────────────────

  /// Returns auto-lock threshold in seconds:
  /// -1 = Disabled
  ///  0 = Immediately
  /// 60 = 1 minute
  /// 300 = 5 minutes
  /// 900 = 15 minutes
  /// 3600 = 1 hour
  Future<int> getAutoLockSeconds() async {
    final val = await _secureStorage.read(key: _keyAutoLockSeconds);
    if (val == null) return defaultAutoLockSeconds;
    return int.tryParse(val) ?? defaultAutoLockSeconds;
  }

  /// Saves the chosen auto-lock threshold
  Future<void> setAutoLockSeconds(int seconds) async {
    await _secureStorage.write(
        key: _keyAutoLockSeconds, value: seconds.toString());
    await clearBackgroundedAt();
  }

  Future<void> saveBackgroundedAt(DateTime timestamp) async {
    await _secureStorage.write(
      key: _keyBackgroundedAt,
      value: timestamp.toUtc().millisecondsSinceEpoch.toString(),
    );
  }

  Future<void> clearBackgroundedAt() async {
    await _secureStorage.delete(key: _keyBackgroundedAt);
  }

  Future<DateTime?> getBackgroundedAt() async {
    final value = await _secureStorage.read(key: _keyBackgroundedAt);
    final milliseconds = int.tryParse(value ?? '');
    if (milliseconds == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
  }

  Future<bool> shouldLockOnStartup() async {
    if (FirebaseAuth.instance.currentUser == null) return false;
    if (!await isPasscodeEnabled()) return false;
    final duration = await getAutoLockSeconds();
    if (duration == -1) {
      await clearBackgroundedAt();
      return false;
    }
    if (duration == 0) return true;

    final backgroundedAt = await getBackgroundedAt();
    final shouldLock = shouldLockAfterBackground(
      lockAfterSeconds: duration,
      backgroundedAt: backgroundedAt,
      now: DateTime.now().toUtc(),
    );
    if (!shouldLock) await clearBackgroundedAt();
    return shouldLock;
  }

  static bool shouldLockAfterBackground({
    required int lockAfterSeconds,
    required DateTime? backgroundedAt,
    required DateTime now,
  }) {
    if (lockAfterSeconds == 0) return true;
    if (lockAfterSeconds < 0 || backgroundedAt == null) return false;
    return now.difference(backgroundedAt).inSeconds >= lockAfterSeconds;
  }

  /// Formatted label for UI
  static String getAutoLockLabel(int seconds) {
    switch (seconds) {
      case -1:
        return 'Disabled';
      case 0:
        return 'Immediately';
      case 60:
        return 'in 1 minute';
      case 300:
        return 'in 5 minutes';
      case 900:
        return 'in 15 minutes';
      case 3600:
        return 'in 1 hour';
      default:
        if (seconds < 60) return 'in $seconds seconds';
        final mins = seconds ~/ 60;
        return 'in $mins minute${mins > 1 ? 's' : ''}';
    }
  }
}
