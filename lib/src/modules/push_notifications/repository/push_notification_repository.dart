import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/token_model.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart';

final pushNotificationRepositoryProvider = Provider(
  (ref) => PushNotificationRepository(ref.read),
);

class PushNotificationRepository {
  final Reader _reader;

  PushNotificationRepository(this._reader);

  FirebaseFirestore get _db => _reader(Dependency.database);

  String get _eId => _reader(userProvider).user.value!.estateId;

  Future<List<TokenModel>> getAllTokens() async {
    List<TokenModel> allTokens = [];
    try {
      final tokenList = await _db.collection(FP.tokens(_eId)).get();

      allTokens = [
        ...tokenList.docs.map((e) => TokenModel.fromMap(e.data()))
      ];
    } catch (E) {
      print(E);
    }
    print("${allTokens.length} -- Solo");
    return allTokens;
  }

  Future<List<EstateUser>> getAllUsers() async {
    List<EstateUser> estateUsers = [];

    try {
      print(_reader(userProvider).user.value!.estateId);
      final estateUserList = await _db
          .collection(FP.usersGlobal)
          .where("estate_id",
              isEqualTo: _reader(userProvider).user.value!.estateId)
          .get();

      estateUsers = [
        ...estateUserList.docs.map((e) => EstateUser.fromMap(e.data()))
      ];
    } catch (E) {
      print(E);
    }

    return estateUsers;
  }

  Future<void> sendOneSignalNotification(
      {required List<String> targetUids,
      required String title,
      required String body,
      required String notificationId,
      required String route}) async {
    const String oneSignalApiKey =
        "MzE3ODFiYjEtMDMwMC00ZmQ4LThkOTMtN2MyYmMwYjEwMDhm";
    const String oneSignalAppId = "4b4528f3-4738-4dc5-ba04-d2804944fb15";

    final Map<String, dynamic> notification = {
      "app_id": oneSignalAppId,
      "contents": {
        "en": body,
      },
      "headings": {
        "en": title,
      },
      "include_external_user_ids": targetUids,
      "android_channel_id": "6551689c-5752-47db-a6db-a4182a311c10",
      "data": {
        "route": route,
        'notification_id': notificationId
      },
    };

    final Map<String, String> headers = {
      "Content-Type": "application/json",
      "Authorization": "Basic $oneSignalApiKey",
    };

    final Uri oneSignalUri =
        Uri.parse("https://onesignal.com/api/v1/notifications");

    try {
      final response = await post(
        oneSignalUri,
        headers: headers,
        body: json.encode(notification),
      );

      if (response.statusCode == 200) {
        print("Notification sent successfully");
        print(response.body);
      } else {
        print("Failed to send notification: ${response.statusCode}");
        print(response.body);
      }
    } catch (e) {
      print("Error sending notification: $e");
    }
  }
}
