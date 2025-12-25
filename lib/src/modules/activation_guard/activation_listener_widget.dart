import 'package:filter_housing_management_app/src/modules/activation_guard/activation_guard_provider.dart';
import 'package:filter_housing_management_app/src/modules/auth/repository/auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';



class ActivationGuard extends ConsumerWidget {
  final Widget child;

  const ActivationGuard({super.key, required this.child});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authRepository = ref.read(authRepositoryProvider);

    final activationState = ref.watch(activationStateProvider);

    if (activationState.value == false &&
        FirebaseAuth.instance.currentUser != null) {
      // Log out the user and navigate to the login screen
      print("🚀🚀");
      // signOut(ref, authRepository).then((value) => context.go(AppRoutes.login));

      // authNotifier.signOut(ref);
      // You can navigate to your login screen here using Navigator
    } else {
      print("✅✅");
    }

    // Return your main app content or loading screen
    return child;
  }
}
