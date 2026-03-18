import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final biometricServiceProvider = Provider<BiometricService>((ref) {
  return BiometricService();
});

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  static const String _keyPhone = 'biometric_phone';
  static const String _keyPassword = 'biometric_password';
  static const String _keyEnabled = 'biometric_enabled';

  /// Checks if the device has biometric hardware and is enrolled
  Future<bool> canUseBiometrics() async {
    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool canAuthenticate = canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
      return canAuthenticate;
    } on PlatformException catch (_) {
      return false;
    }
  }

  /// Authenticate with local biometrics
  Future<bool> authenticate() async {
    final canUse = await canUseBiometrics();
    if (!canUse) return false;

    try {
      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: 'Please authenticate to log in',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      return didAuthenticate;
    } on PlatformException catch (_) {
      return false;
    }
  }

  /// Read stored credentials if biometrics are enabled
  Future<Map<String, String>?> getStoredCredentials() async {
    final isEnabled = await _secureStorage.read(key: _keyEnabled);
    if (isEnabled == 'true') {
      final phone = await _secureStorage.read(key: _keyPhone);
      final password = await _secureStorage.read(key: _keyPassword);
      if (phone != null && password != null) {
        return {'phone': phone, 'password': password};
      }
    }
    return null;
  }

  /// Enable biometric login and save credentials
  Future<void> saveCredentials(String phone, String password) async {
    await _secureStorage.write(key: _keyPhone, value: phone);
    await _secureStorage.write(key: _keyPassword, value: password);
  }

  Future<bool> enableBiometrics() async {
    final success = await authenticate();
    if (success) {
      await _secureStorage.write(key: _keyEnabled, value: 'true');
      return true;
    }
    return false;
  }

  /// Disable biometric login and remove credentials
  Future<void> disableBiometrics() async {
    await _secureStorage.delete(key: _keyPhone);
    await _secureStorage.delete(key: _keyPassword);
    await _secureStorage.delete(key: _keyEnabled);
  }

  /// Check if biometrics is currently enabled by the user
  Future<bool> isBiometricEnabled() async {
    final isEnabled = await _secureStorage.read(key: _keyEnabled);
    return isEnabled == 'true';
  }
}
