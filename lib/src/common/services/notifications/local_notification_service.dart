import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:filter_housing_management_app/firebase_options.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await LocalNotificationService.instance.initialize();
  await LocalNotificationService.instance.showAccessNotification(message);
}

class LocalNotificationService {
  LocalNotificationService._();
  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _highImportanceChannel =
      AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'Used for important notifications and alerts.',
    importance: Importance.max,
    playSound: true,
  );

  static const AndroidNotificationChannel _accessChannel =
      AndroidNotificationChannel(
    'access_channel',
    'Estate Access',
    description: 'Notifications for estate entry and exit.',
    importance: Importance.high,
    playSound: true,
    enableVibration: true,
  );

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(_highImportanceChannel);
    await androidPlugin?.createNotificationChannel(_accessChannel);

    // Request Android 13+ runtime notification permissions
    await androidPlugin?.requestNotificationsPermission();

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      ),
    );

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        _handleNotificationTap(details.payload);
      },
    );

    // Request FCM permissions
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Register top-level background FCM handler
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Foreground FCM messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      showAccessNotification(message);
    });

    // App opened from background tray notification
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationTap(jsonEncode(message.data));
    });

    // Cold-start notification launch
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleNotificationTap(jsonEncode(message.data));
        });
      }
    });

    _initialized = true;
  }

  void _handleNotificationTap(String? payload) {
    if (payload == null) return;
    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      final context = rootNavigatorKey.currentContext;
      if (context == null || !context.mounted) return;

      // Check for Gate Access Log navigation
      final notificationId = data['notificationId'] as String?;
      final direction = data['direction'] as String?;
      final estateId = data['estateId'] as String?;
      final residentId = data['residentId'] as String?;

      if (notificationId != null || direction != null) {
        context.push(
          '/access-log',
          extra: {
            'notification_id': notificationId,
            'direction': direction,
            'estate_id': estateId,
            'resident_id': residentId,
          },
        );
        return;
      }

      final route = data['route'] as String?;
      if (route != null && route.isNotEmpty) {
        context.push(route);
      }
    } catch (_) {}
  }

  /// Displays a local notification on the general channel (e.g. for payments & access card purchases)
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    await _notificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _highImportanceChannel.id,
          _highImportanceChannel.name,
          channelDescription: _highImportanceChannel.description,
          icon: '@mipmap/ic_launcher',
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: payload,
    );
  }

  /// Displays gate access notification from FCM hardware/server message
  Future<void> showAccessNotification(RemoteMessage message) async {
    final title = message.notification?.title ??
        message.data['title'] ??
        'Estate Access';
    final body = message.notification?.body ??
        message.data['body'] ??
        '';

    await _notificationsPlugin.show(
      message.hashCode,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _accessChannel.id,
          _accessChannel.name,
          channelDescription: _accessChannel.description,
          icon: '@mipmap/ic_launcher',
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  /// Fetches FCM device token
  Future<String?> getFcmToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      return token;
    } catch (e) {
      debugPrint('Error getting FCM token: $e');
      return null;
    }
  }
}
