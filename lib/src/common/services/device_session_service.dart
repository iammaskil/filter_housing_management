import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

final deviceSessionServiceProvider = Provider<DeviceSessionService>((ref) {
  return DeviceSessionService();
});

class DeviceSessionService {
  static const String _deviceIdKey = 'app_local_device_session_id';
  static final DeviceInfoPlugin _deviceInfoPlugin = DeviceInfoPlugin();

  Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? deviceId = prefs.getString(_deviceIdKey);

    if (deviceId != null && deviceId.isNotEmpty) {
      return deviceId;
    }

    // Try to get stable hardware/OS ID so the device is recognized even if app data is wiped
    try {
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfoPlugin.androidInfo;
        deviceId = androidInfo.id; // Stable ANDROID_ID
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfoPlugin.iosInfo;
        deviceId = iosInfo.identifierForVendor; // Stable IDFV
      }
    } catch (_) {}

    // Fallback to random UUID if hardware ID is unavailable
    if (deviceId == null || deviceId.isEmpty) {
      deviceId = const Uuid().v4();
    }

    await prefs.setString(_deviceIdKey, deviceId);
    return deviceId;
  }

  /// Returns a user-friendly name of the physical device model.
  Future<String> getDeviceName() async {
    try {
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfoPlugin.androidInfo;
        final manufacturer = androidInfo.manufacturer;
        final model = androidInfo.model;
        if (model.toLowerCase().startsWith(manufacturer.toLowerCase())) {
          return model;
        }
        return '$manufacturer $model';
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfoPlugin.iosInfo;
        return iosInfo.name.isNotEmpty ? iosInfo.name : iosInfo.utsname.machine;
      }
    } catch (_) {}
    return 'Mobile Device';
  }
}
