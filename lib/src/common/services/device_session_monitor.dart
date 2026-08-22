import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:filter_housing_management_app/src/common/services/device_session_service.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';

final deviceSessionMonitorProvider = Provider<DeviceSessionMonitor>((ref) {
  return DeviceSessionMonitor(ref);
});

class DeviceSessionMonitor {
  final Ref _ref;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subscription;

  DeviceSessionMonitor(this._ref);

  void startMonitoring({
    required String uid,
    required Future<void> Function() onSessionRevoked,
  }) async {
    stopMonitoring();

    final deviceService = _ref.read(deviceSessionServiceProvider);
    final localDeviceId = await deviceService.getDeviceId();

    _subscription = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen((snapshot) async {
      if (!snapshot.exists || snapshot.metadata.isFromCache) return;
      final data = snapshot.data();
      if (data == null) return;

      final serverActiveDeviceId = data['active_device_id'] as String?;
      final serverActiveDeviceName =
          data['active_device_name'] as String? ?? 'another device';

      if (serverActiveDeviceId != null &&
          serverActiveDeviceId.isNotEmpty &&
          serverActiveDeviceId != localDeviceId) {
        stopMonitoring();

        final context = rootNavigatorKey.currentContext;
        if (context != null && context.mounted) {
          showErrorSnack(
            context: context,
            errorMessage:
                'Your account was logged into on $serverActiveDeviceName. You have been signed out.',
          );
        }

        await onSessionRevoked();
      }
    });
  }

  void stopMonitoring() {
    _subscription?.cancel();
    _subscription = null;
  }
}
