// ignore_for_file: avoid_print
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/panic_model.dart';
import 'package:filter_housing_management_app/src/common/model/token_model.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

final panicRepositoryProvider = Provider((ref) => PanicRepository(ref.read));

class PanicRepository {
  final Reader _reader;

  PanicRepository(this._reader);

  FirebaseFirestore get _db => _reader(Dependency.database);

  String get _eId => _reader(userProvider).user.value!.estateId;

  Future<void> createPanic(
    PanicModel panic,
  ) async {
    try {
      showToastMessage('Sending Panic Alert...', false, duration: 60);

      // Get current user info
      final currentUser = _reader(userProvider).user.value;
      if (currentUser == null) {
        throw Exception('User not logged in');
      }

      // Send to API (API will save to Firestore)
      await sendPanicNotificationApi(panic);
    } catch (e) {
      print('Error creating panic: $e');
      showToastMessage('Failed to send panic alert: ${e.toString()}', false,
          duration: 5);
      rethrow;
    }
  }

  Future<String> sendPanicNotificationApi(PanicModel panic) async {
    try {
      final url = Uri.parse('https://panic-service.onrender.com/api/panic');

      final body = panic.toMap();
      final response = await http
          .post(url,
              body: json.encode(body),
              headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        return data['panicId'];
      } else {
        throw Exception(
            'Failed to send panic notification: ${response.statusCode}');
      }
    } on TimeoutException {
      throw Exception('Connection timed out. Alert could not be sent to server.');
    } on SocketException {
      throw Exception('No internet connection. Alert could not be sent.');
    } catch (e) {
      throw Exception('Error sending panic notification: $e');
    }
  }

  Future<void> sendOneSignalNotification({
    required List<String> targetUids,
    required String title,
    required String body,
    required String route,
  }) async {
    final Map<String, dynamic> notification = {
      "app_id": oneSignalAppId,
      "contents": {
        "en": body,
      },
      "headings": {
        "en": title,
      },
      "android_channel_id": "6551689c-5752-47db-a6db-a4182a311c10",
      "include_external_user_ids": targetUids.toSet().toList(),
      "data": {
        "route": route,
      },
    };

    try {
      final response = await http.post(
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

  Future<List<TokenModel>> getAllTokens() async {
    List<TokenModel> allTokens = [];
    try {
      final tokenList = await _db.collection(FP.tokens(_eId)).get();

      allTokens = [...tokenList.docs.map((e) => TokenModel.fromMap(e.data()))];
    } catch (E) {
      print(E);
    }
    print("${allTokens.length} -- Solo");
    return allTokens;
  }

  Future<List<EstateUser>> getAllUsers() async {
    List<EstateUser> estateUsers = [];

    try {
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
}

class PanicApiResponse {
  final bool success;
  final panicId;

  PanicApiResponse({required this.success, required this.panicId});

  factory PanicApiResponse.fromJson(Map<String, dynamic> json) {
    return PanicApiResponse(
      success: json['success'],
      panicId: json['panicId'],
    );
  }
}