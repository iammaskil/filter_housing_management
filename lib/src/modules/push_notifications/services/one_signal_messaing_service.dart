import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/modules/token/controller/token_controller.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'dart:io' show Platform;

class OneSignalService {
  void init(BuildContext context, WidgetRef ref) async {
    await Future.delayed(const Duration(milliseconds: 500));

    await OneSignal.Notifications.requestPermission(true);

    final uid = ref.read(userProvider).user.value?.uid;
    final user = ref.read(userProvider).user.value;
    if(user != null && user.estateId.isNotEmpty){
      await ref.read(estateProvider.notifier).getEstateById(user.estateId);
    }
    if (uid != null && uid.isNotEmpty) {
      OneSignal.login(uid);
      log("Logged in to OneSignal as resident: $uid");
    }

    String? token;

    if (Platform.isAndroid) {
      token = await FirebaseMessaging.instance.getToken();
      log("Android FCM Token: $token");
    } else if (Platform.isIOS) {
      try {
        String? apnsToken = await FirebaseMessaging.instance.getAPNSToken();
        if (apnsToken != null) {
          token = await FirebaseMessaging.instance.getToken();
          log("iOS FCM Token: $token");
        } else {
          log("APNS token not available");
        }
      } catch (e) {
        log("Error getting iOS token: $e");
      }
    }

    if (token != null) {
      final uid = ref.read(userProvider).user.value!.uid;

      ref.read(tokenControllerProvider).addTokenIfNotExists(
            uid: uid,
            fcmToken: token,
          );

      log("FCM Token: $token");
      OneSignal.Notifications.clearAll();
    }

    // Register listeners regardless of current permission state
    OneSignal.Notifications.addForegroundWillDisplayListener((event) {
      log("Foreground notification received: ${event.notification.notificationId}");
      event.notification.display(); // ✅ actually display the notification
    });

    OneSignal.Notifications.addClickListener((event) {
      log("Notification clicked: ${event.notification.additionalData}");

      final notificationId = event.notification.additionalData?['notification_id'];
      final route = event.notification.additionalData?['route'];

      if (notificationId != null) {
        ref
            .read(notificationControllerProvider)
            .addToUserViewedList(notificationId: notificationId);
      }

      if (route != null && context.mounted) {
        context.push(route);
      }
    });
  }

  
}