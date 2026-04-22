import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/modules/token/controller/token_controller.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'dart:io' show Platform;

class OneSignalService {
  Map<String, bool> notificationFlags = {};

  void init(BuildContext context, WidgetRef ref) async {
    OneSignal.Debug.setLogLevel(OSLogLevel.verbose);

    OneSignal.initialize("4b4528f3-4738-4dc5-ba04-d2804944fb15");

// The promptForPushNotificationsWithUserResponse function will show the iOS or Android push notification prompt. We recommend removing the following code and instead using an In-App Message to prompt for notification permission
    // OneSignal.Notifications.requestPermission(true);

    String? token =
        Platform.isIOS ? null : await FirebaseMessaging.instance.getToken();

    if (token != null) {
      OneSignal.login(token);

      ref.read(tokenControllerProvider).addTokenIfNotExists(
            uid: ref.read(userProvider).user.value!.uid,
            fcmToken: token,
          );
      log("token: $token");

      OneSignal.Notifications.clearAll();
    }

    if (OneSignal.Notifications.permission) {
      OneSignal.Notifications.addForegroundWillDisplayListener((event) {
        notificationFlags[event.notification.notificationId] = false;
      });

      OneSignal.Notifications.addClickListener((event) {
        // print("✅✅✅✅✅✅✅✅✅✅✅✅✅✅✅✅✅✅✅✅✅✅✅✅✅");
        // if (notificationFlags.containsKey(event.notification.notificationId) &&
        //     !notificationFlags[event.notification.notificationId]!) {
        //   notificationFlags[event.notification.notificationId] = true;
        ref.read(notificationControllerProvider).addToUserViewedList(
            notificationId:
                event.notification.additionalData?['notification_id']);
        context.push(event.notification.additionalData?['route']);
        // } else {
        //   NotificationService.onMessageOpenedApp(context, event);
        // }
      });
    } else {
      print("Notification permission not granted");
    }
  }
}
