import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

class NotificationService {
  const NotificationService._();

  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
    'high_importance_channel',
    'high_importance_channel',
    description: 'description',
    importance: Importance.max,
    playSound: true,
  );

  static NotificationDetails _notificationDetails() {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _androidChannel.id,
        _androidChannel.name,
        channelDescription: _androidChannel.description,
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  static Future<void> initializeNotification() async {
    const AndroidInitializationSettings androidInitializationSettings =
        AndroidInitializationSettings('notification_icon');

    await _notificationsPlugin.initialize(
      const InitializationSettings(
        android: androidInitializationSettings,
        iOS: DarwinInitializationSettings(),
      ),
    );
  }

  static void onMessage(OSNotificationWillDisplayEvent event) {
    _notificationsPlugin.show(
      event.notification.hashCode,
      event.notification.title,
      event.notification.body,
      _notificationDetails(),
    );
  }

  static void onMessageOpenedApp(
      BuildContext context, OSNotificationClickEvent event) {
    context.push(event.notification.additionalData?['route']).then((value) {
      return;
    });
  }

  /// Shows a local notification on the device.
  static Future<void> showLocalNotification({
    required String title,
    required String body,
  }) async {
    await _notificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      _notificationDetails(),
    );
  }
}
