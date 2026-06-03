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
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';

/// Streams whether the estate is still active.
/// Returns `null` (via AsyncLoading) until the user is loaded and the
/// Firestore snapshot arrives, so callers must handle the loading state.
final activationStateProvider = StreamProvider<bool>(
  (ref) {
    // Guard: if the user isn't loaded yet, return an empty stream so we don't
    // crash with a null-bang and inadvertently trigger a sign-out.
    final estateId = ref.watch(userProvider).user.valueOrNull?.estateId;
    if (estateId == null || estateId.isEmpty) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection(FP.estatesRoot)
        .doc(estateId)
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

  ActivationController(this._ref);

  /// Call this from a build() method. It checks the current activation state
  /// and signs out + redirects to login only when the estate is explicitly
  /// deactivated (value == false). Ignores the loading/null state so we never
  /// accidentally sign the user out during provider initialisation.
  void takeAction(AuthRepository authRepository, BuildContext context) {
    // Read (not watch) so we don't create an illegal watch inside a Provider.
    final activationState = _ref.read(activationStateProvider);

    // Only act when the stream has actually emitted false (estate deactivated).
    // Ignore AsyncLoading and AsyncError — those are transient states.
    if (activationState.valueOrNull == false) {
      print("🚀 WE DON LOG OUT — estate deactivated 🚀");
      signOut(authRepository).then((value) {
        if (context.mounted) context.go(AppRoutes.login);
      });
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
