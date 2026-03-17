import 'dart:convert';

import 'package:filter_housing_management_app/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';


// ─── Top-level background handler (must be top-level, not a method) ───────────
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await AccessNotificationService.instance.setupNotifications();
  await AccessNotificationService.instance.showAccessNotification(message);
}

// ─── Navigator key — set this on your MaterialApp.router or GoRouter ──────────
// In your app setup do:
//   MaterialApp.router(
//     routerConfig: yourGoRouter,
//     navigatorKey: accessNotificationNavigatorKey,   ← add this
//   )
final GlobalKey<NavigatorState> accessNotificationNavigatorKey =
    GlobalKey<NavigatorState>();

class AccessNotificationService {
  AccessNotificationService._internal();
  static final AccessNotificationService instance =
      AccessNotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  // ── Public init — call once in main() after Firebase.initializeApp() ────────
  Future<void> initialize() async {
    await _requestPermissions();
    await setupNotifications();
    await _setupMessageHandlers();
  }

  // ── Permission request ───────────────────────────────────────────────────────
  Future<void> _requestPermissions() async {
    await _messaging.requestPermission(
      alert: true,
      sound: true,
      badge: true,
    );
  }

  // ── Notification channel setup ───────────────────────────────────────────────
  // Called from both initialize() and the background handler
  Future<void> setupNotifications() async {
    if (_initialized) return;

    const accessChannel = AndroidNotificationChannel(
      'access_channel',
      'Estate Access',
      description: 'Notifications for estate entry and exit',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    final androidPlugin =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(accessChannel);

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        _handleNotificationTap(details.payload);
      },
    );

    _initialized = true;
  }

  // ── Message handlers ─────────────────────────────────────────────────────────
  Future<void> _setupMessageHandlers() async {
    // Foreground messages
    FirebaseMessaging.onMessage.listen((message) async {
      await showAccessNotification(message);
    });

    // App opened from notification (was in background)
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleNotificationTap(jsonEncode(message.data));
    });

    // App launched from a notification (was terminated)
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      // Delay navigation until GoRouter is ready
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleNotificationTap(jsonEncode(initialMessage.data));
      });
    }

    // Register top-level background handler
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  // ── Show the local notification ──────────────────────────────────────────────
  Future<void> showAccessNotification(RemoteMessage message) async {
    final title = message.notification?.title ??
        message.data['title'] ??
        'Estate Access';
    final body = message.notification?.body ??
        message.data['body'] ??
        '';

    await _localNotifications.show(
      message.hashCode,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'access_channel',
          'Estate Access',
          channelDescription: 'Notifications for estate entry and exit',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  // ── Handle tap — navigate using GoRouter ─────────────────────────────────────
  void _handleNotificationTap(String? payload) {
    if (payload == null) return;

    final data = jsonDecode(payload) as Map<String, dynamic>;
    final notificationId = data['notificationId'] as String?;
    final direction = data['direction'] as String?;   // 'entry' or 'exit'
    final estateId = data['estateId'] as String?;
    final residentId = data['residentId'] as String?;

    // Navigate to your access log screen via GoRouter
    // Uses the navigator key since we may be outside widget tree
    //
    // Replace '/access-log' with your actual GoRouter route path.
    // The extra map is passed as GoRouter's `extra` parameter —
    // receive it in your screen with:
    //   final args = GoRouterState.of(context).extra as Map<String, dynamic>;
    final context = accessNotificationNavigatorKey.currentContext;
    if (context == null) {
      debugPrint('⚠️ AccessNotificationService: navigator context is null');
      return;
    }

    // Using context.go() replaces the stack (good for bottom nav apps)
    // Switch to context.push() if you want to push on top of current screen
    // ignore: use_build_context_synchronously
    GoRouter.of(context).push(
      '/access-log',
      extra: {
        'notification_id': notificationId,
        'direction': direction,
        'estate_id': estateId,
        'resident_id': residentId,
      },
    );
  }

  // ── Get FCM token (call this after login to store in Firestore if needed) ────
  Future<String?> getFcmToken() async {
    try {
      final token = await _messaging.getToken();
      debugPrint('FCM Token: $token');
      return token;
    } catch (e) {
      debugPrint('❌ Error getting FCM token: $e');
      return null;
    }
  }

  // ── Token refresh listener — call in initialize() if you store tokens ────────
  void listenForTokenRefresh(Future<void> Function(String token) onRefresh) {
    _messaging.onTokenRefresh.listen((newToken) async {
      debugPrint('🔄 FCM token refreshed');
      await onRefresh(newToken);
    });
  }
}