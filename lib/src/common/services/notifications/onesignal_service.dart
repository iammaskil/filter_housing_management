import 'dart:convert';
import 'dart:developer';
import 'dart:io' show Platform;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/token/controller/token_controller.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:onesignal_flutter/onesignal_flutter.dart';

class OneSignalService {
  OneSignalService._();
  static final OneSignalService instance = OneSignalService._();

  bool _isInitialized = false;
  static bool isAppReady = false;
  Map<String, dynamic>? _pendingNotificationData;
  String? _currentlyActiveChallengeId;

  /// Sets the currently active challenge ID to prevent duplicate screen pushes
  void setActiveChallengeId(String? id) {
    _currentlyActiveChallengeId = id;
  }

  /// Clears the active challenge ID once handled or dismissed
  void clearActiveChallengeId(String id) {
    if (_currentlyActiveChallengeId == id) {
      _currentlyActiveChallengeId = null;
    }
  }

  /// Called after splash screen completes initial destination routing
  void onAppReady(BuildContext context) {
    isAppReady = true;
    if (_pendingNotificationData != null && context.mounted) {
      final pData = _pendingNotificationData;
      _pendingNotificationData = null;
      _handleNotificationData(context, pData);
    }
  }

  /// Initializes OneSignal and registers click/foreground display listeners
  Future<void> initialize() async {
    if (_isInitialized) return;

    OneSignal.Debug.setLogLevel(OSLogLevel.verbose);
    OneSignal.initialize(oneSignalAppId);
    await OneSignal.Notifications.requestPermission(true);

    _setupListeners();
    _isInitialized = true;

    // Automatically bind active user session to OneSignal on startup
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null && currentUser.uid.isNotEmpty) {
      login(currentUser.uid);
    }
  }

  void login(String uid) {
    OneSignal.login(uid);
    log("Logged into OneSignal as UID: $uid");
  }

  void logout() {
    OneSignal.logout();
    log("Logged out of OneSignal");
  }

  /// Syncs the current resident session with OneSignal and registers FCM push tokens
  Future<void> syncResidentSession({
    required WidgetRef ref,
    String? uid,
    String? estateId,
  }) async {
    final effectiveUid = uid ??
        ref.read(userProvider).user.value?.uid ??
        FirebaseAuth.instance.currentUser?.uid;
    if (effectiveUid == null || effectiveUid.isEmpty) return;

    login(effectiveUid);

    final effectiveEstateId = estateId ??
        ref.read(userProvider).user.value?.estateId;
    if (effectiveEstateId != null && effectiveEstateId.isNotEmpty) {
      try {
        await ref.read(estateProvider.notifier).getEstateById(effectiveEstateId);
      } catch (_) {}
    }

    // Register FCM Token
    if (!Platform.isIOS) {
      try {
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null) {
          ref.read(tokenControllerProvider).addTokenIfNotExists(
                uid: effectiveUid,
                fcmToken: token,
              );
          OneSignal.Notifications.clearAll();
        }
      } catch (e) {
        log("Error syncing FCM token in OneSignalService: $e");
      }

      // Check if there was a pending notification click on cold-start
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        if (_pendingNotificationData != null && isAppReady) {
          final pData = _pendingNotificationData;
          _pendingNotificationData = null;
          _handleNotificationData(context, pData);
        } else if (_pendingNotificationData == null) {
          // Check if there is an active pending challenge in Firestore for this user
          checkActivePendingChallenges(context, effectiveUid);
        }
      }
    }
  }

  /// Checks Firestore for any pending challenges targeted at this user
  Future<void> checkActivePendingChallenges(BuildContext context, String uid) async {
    try {
      final query = await FirebaseFirestore.instance
          .collection('login_challenges')
          .where('uid', isEqualTo: uid)
          .where('status', isEqualTo: 'pending')
          .where('expires_at', isGreaterThan: Timestamp.now())
          .limit(1)
          .get();

      if (query.docs.isNotEmpty && context.mounted) {
        final doc = query.docs.first;
        final data = doc.data();
        final challengeId = data['challenge_id'] as String? ?? doc.id;

        // Skip if this challenge is already active/open
        if (_currentlyActiveChallengeId == challengeId) {
          log("checkActivePendingChallenges: Challenge $challengeId is already active/open. Skipping.");
          return;
        }

        final requesterDeviceName = data['new_device_name'] as String? ??
            data['requester_device_name'] as String? ??
            'New Device';

        _currentlyActiveChallengeId = challengeId;
        context.push(
          AppRoutes.deviceApproval,
          extra: {
            'challengeId': challengeId,
            'requesterDeviceName': requesterDeviceName,
            'uid': uid,
          },
        );
      }
    } catch (e) {
      log("Error checking active pending challenges: $e");
    }
  }

  void _setupListeners() {
    // ── Foreground Notification Listener ──────────────────────────────────────
    OneSignal.Notifications.addForegroundWillDisplayListener((event) {
      final data = event.notification.additionalData;
      log("OneSignal Foreground Notification: ${event.notification.title} - data: $data");

      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted && isAppReady) {
        if (data != null) {
          final notifType = data['notification_type'] ?? data['type'];
          // Only automatically route if it's a device login challenge.
          // For all other notifications, the user must tap the heads-up banner to be routed.
          if (notifType == 'device_login_challenge') {
            _handleNotificationData(context, data);
          }
        }
      }

      // Always display in system tray / banner
      event.notification.display();
    });

    // ── Click Listener (When user taps notification) ──────────────────────────
    OneSignal.Notifications.addClickListener((event) {
      final data = event.notification.additionalData;
      log("OneSignal Notification Clicked: data = $data");

      final context = rootNavigatorKey.currentContext;
      if (!isAppReady || context == null || !context.mounted) {
        // Cold-start buffering: save notification data until Splash completes routing
        _pendingNotificationData = data;
        return;
      }

      _handleNotificationData(context, data);
    });
  }

  void _handleNotificationData(BuildContext context, Map<String, dynamic>? data) {
    if (data == null || !context.mounted) return;

    final notifType = data['notification_type'] ?? data['type'];
    if (notifType == 'device_login_challenge') {
      final challengeId = data['challenge_id'] as String?;
      final requesterDeviceName =
          data['requester_device_name'] as String? ?? 'New Device';
      final targetUid = data['uid'] as String? ?? '';

      if (challengeId != null && challengeId.isNotEmpty) {
        // Prevent duplicate push if already active/open
        if (_currentlyActiveChallengeId == challengeId) {
          log("_handleNotificationData: Challenge $challengeId is already active/open. Skipping duplicate push.");
          return;
        }

        _currentlyActiveChallengeId = challengeId;
        context.push(
          AppRoutes.deviceApproval,
          extra: {
            'challengeId': challengeId,
            'requesterDeviceName': requesterDeviceName,
            'uid': targetUid,
          },
        );
        return;
      }
    }

    final route = data['route'] as String?;
    if (route != null && route.isNotEmpty && route != '/device-challenge-approval') {
      try {
        context.push(route);
      } catch (e) {
        log("Route push failed for $route: $e, falling back to notification screen");
        try {
          context.push(AppRoutes.notifiaction);
        } catch (_) {}
      }
    }
  }

  /// Sends a direct device login challenge notification via OneSignal REST API
  Future<bool> sendChallengeNotification({
    required String targetUid,
    required String challengeId,
    required String requesterDeviceName,
  }) async {
    try {
      final body = {
        "app_id": oneSignalAppId,
        "target_channel": "push",
        "include_aliases": {
          "external_id": [targetUid],
        },
        "include_external_user_ids": [targetUid],
        "headings": {"en": "🔔 Security Alert: New Login Attempt"},
        "contents": {
          "en":
              "Someone is attempting to log into your account from $requesterDeviceName. Tap to approve or deny."
        },
        "data": {
          "notification_type": "device_login_challenge",
          "type": "device_login_challenge",
          "route": "/device-challenge-approval",
          "challenge_id": challengeId,
          "requester_device_name": requesterDeviceName,
          "uid": targetUid,
        },
        "priority": 10,
        "android_channel_id": "6551689c-5752-47db-a6db-a4182a311c10",
      };

      final response = await http.post(
        oneSignalUri,
        headers: headers,
        body: jsonEncode(body),
      );

      debugPrint("[OneSignal] Challenge Push Status: ${response.statusCode} - Body: ${response.body}");
      log("OneSignal Challenge Push Response: ${response.statusCode} - ${response.body}");
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("[OneSignal] Error sending OneSignal challenge push: $e");
      log("Error sending OneSignal challenge push: $e");
      return false;
    }
  }
}
