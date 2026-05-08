import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/token_model.dart';
import 'package:filter_housing_management_app/src/modules/push_notifications/repository/push_notification_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final pushNotificationProvider = Provider(
  (ref) {
    final repository = ref.read(pushNotificationRepositoryProvider);
    return PushNotificationController(repository);
  },
);

class PushNotificationController {
  final PushNotificationRepository _repository;
  PushNotificationController(this._repository);

  Future<void> sendPanicAlarm() async {
    List<EstateUser> userList = await _repository.getAllUsers();
    List<TokenModel> tokenList = await _repository.getAllTokens();

    List<String> residentUids = userList
        .where((element) => element.userType == UserType.user)
        .map((element) => element.uid)
        .toList();

    List<String> listOfUids = tokenList
        .where((element) => residentUids.contains(element.uid))
        .map((element) => element.uid)
        .toSet()
        .toList();
  }
}

