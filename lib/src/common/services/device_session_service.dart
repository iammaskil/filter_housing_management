import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

final deviceSessionServiceProvider = Provider<DeviceSessionService>((ref) {
  return DeviceSessionService();
});

class DeviceMetadata {
  final String deviceId;
  final String deviceName;
  final String platform; // 'ios', 'android', 'macos', 'windows', 'other'
  final String brand;
  final String osVersion;
  final String deviceType; // 'phone', 'tablet', 'desktop'

  const DeviceMetadata({
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    required this.brand,
    required this.osVersion,
    required this.deviceType,
  });

  Map<String, dynamic> toMap() => {
        'requester_device_id': deviceId,
        'requester_device_name': deviceName,
        'requester_platform': platform,
        'requester_brand': brand,
        'requester_os_version': osVersion,
        'requester_device_type': deviceType,
      };
}

class DeviceSessionService {
  static const String _deviceIdKey = 'app_local_device_session_id';
  static final DeviceInfoPlugin _deviceInfoPlugin = DeviceInfoPlugin();

  static const Map<String, String> _appleModelMap = {
    // iPhone 16 series
    'iPhone17,1': 'iPhone 16 Pro',
    'iPhone17,2': 'iPhone 16 Pro Max',
    'iPhone17,3': 'iPhone 16',
    'iPhone17,4': 'iPhone 16 Plus',
    // iPhone 15 series
    'iPhone16,1': 'iPhone 15 Pro',
    'iPhone16,2': 'iPhone 15 Pro Max',
    'iPhone15,4': 'iPhone 15',
    'iPhone15,5': 'iPhone 15 Plus',
    // iPhone 14 series
    'iPhone15,2': 'iPhone 14 Pro',
    'iPhone15,3': 'iPhone 14 Pro Max',
    'iPhone14,7': 'iPhone 14',
    'iPhone14,8': 'iPhone 14 Plus',
    // iPhone 13 series
    'iPhone14,2': 'iPhone 13 Pro',
    'iPhone14,3': 'iPhone 13 Pro Max',
    'iPhone14,4': 'iPhone 13 mini',
    'iPhone14,5': 'iPhone 13',
    // iPhone 12 series
    'iPhone13,1': 'iPhone 12 mini',
    'iPhone13,2': 'iPhone 12',
    'iPhone13,3': 'iPhone 12 Pro',
    'iPhone13,4': 'iPhone 12 Pro Max',
    // iPhone 11 series
    'iPhone12,1': 'iPhone 11',
    'iPhone12,3': 'iPhone 11 Pro',
    'iPhone12,5': 'iPhone 11 Pro Max',
    // iPhone SE
    'iPhone12,8': 'iPhone SE (2nd gen)',
    'iPhone14,6': 'iPhone SE (3rd gen)',
    // iPhone X / XS / XR
    'iPhone11,2': 'iPhone XS',
    'iPhone11,4': 'iPhone XS Max',
    'iPhone11,6': 'iPhone XS Max',
    'iPhone11,8': 'iPhone XR',
    'iPhone10,3': 'iPhone X',
    'iPhone10,6': 'iPhone X',
    'iPhone10,1': 'iPhone 8',
    'iPhone10,4': 'iPhone 8',
    'iPhone10,2': 'iPhone 8 Plus',
    'iPhone10,5': 'iPhone 8 Plus',
  };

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
    final metadata = await getDeviceMetadata();
    return metadata.deviceName;
  }

  /// Returns complete structured metadata about the current device.
  Future<DeviceMetadata> getDeviceMetadata() async {
    final deviceId = await getDeviceId();
    try {
      if (Platform.isAndroid) {
        final info = await _deviceInfoPlugin.androidInfo;
        final mfg = info.manufacturer.trim();
        final model = info.model.trim();
        final cleanMfg = mfg.isNotEmpty ? mfg[0].toUpperCase() + mfg.substring(1) : 'Android';
        final cleanModel = model.toLowerCase().startsWith(mfg.toLowerCase())
            ? model
            : '$cleanMfg $model';
        final isTablet = cleanModel.toLowerCase().contains('tablet') ||
            cleanModel.toLowerCase().contains('tab') ||
            cleanModel.toLowerCase().contains('pad');
        return DeviceMetadata(
          deviceId: deviceId,
          deviceName: cleanModel,
          platform: 'android',
          brand: cleanMfg,
          osVersion: 'Android ${info.version.release}',
          deviceType: isTablet ? 'tablet' : 'phone',
        );
      } else if (Platform.isIOS) {
        final info = await _deviceInfoPlugin.iosInfo;
        final machine = info.utsname.machine;
        final friendlyName = _appleModelMap[machine] ??
            (info.model.isNotEmpty
                ? (machine.startsWith('iPad') ? 'iPad' : info.model)
                : (info.name.isNotEmpty ? info.name : 'iPhone'));
        final isIpad = machine.startsWith('iPad') || info.model.toLowerCase().contains('ipad');
        return DeviceMetadata(
          deviceId: deviceId,
          deviceName: friendlyName,
          platform: 'ios',
          brand: 'Apple',
          osVersion: 'iOS ${info.systemVersion}',
          deviceType: isIpad ? 'tablet' : 'phone',
        );
      }
    } catch (_) {}

    return DeviceMetadata(
      deviceId: deviceId,
      deviceName: 'Mobile Device',
      platform: Platform.isIOS ? 'ios' : (Platform.isAndroid ? 'android' : 'other'),
      brand: Platform.isIOS ? 'Apple' : 'Android',
      osVersion: '',
      deviceType: 'phone',
    );
  }
}
