import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/modules/auth/repository/auth_repository.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/token/controller/token_controller.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

final activationStateProvider = StreamProvider<bool>(
  (ref) {
    return FirebaseFirestore.instance
        .collection('estate')
        .doc(ref.read(userProvider).user.value!.estateId)
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.data()?['activated'] ?? false;
      },
    );
  },
);

final activationControllerProvider = Provider((ref) {

  return ActivationController(ref);
});

class ActivationController {
  final ProviderRef<Object?> _ref;

  ActivationController(this._ref, );

  void takeAction(AuthRepository authRepository,BuildContext context) {
    final activationState = _ref.watch(activationStateProvider);

    if (activationState.value == false) {
      print("🚀 WE DON LOG OUT 🚀");
      signOut( authRepository).then((value) => context.go(AppRoutes.login));
    } else {
      print("✅  EVERY WHERE GOOD  ✅ ");
    }
  }

  Future<void> signOut(AuthRepository authRepository) async {
    EstateUser? user = _ref.read(userProvider).user.value;
    if (user != null) {
      await _ref.read(tokenControllerProvider).removeToken(uid: user.uid);
    }
    await authRepository.signOut();
    OneSignal.logout();
  }
}
