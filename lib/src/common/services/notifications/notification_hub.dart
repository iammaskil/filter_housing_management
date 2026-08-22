import 'package:filter_housing_management_app/src/common/services/notifications/local_notification_service.dart';
import 'package:filter_housing_management_app/src/common/services/notifications/onesignal_service.dart';

class NotificationHub {
  NotificationHub._();

  static bool _isInitialized = false;

  /// Single entry point to initialize all notification systems on app startup
  static Future<void> initialize() async {
    if (_isInitialized) return;

    // 1. Initialize Local Notification Channels & FCM Listeners
    await LocalNotificationService.instance.initialize();

    // 2. Initialize OneSignal & Push Listeners
    await OneSignalService.instance.initialize();

    _isInitialized = true;
  }
}
