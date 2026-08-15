import 'package:filter_housing_management_app/src/app.dart';
import 'package:filter_housing_management_app/src/common/services/biometric_service.dart';
import 'package:filter_housing_management_app/src/common/utils/push_notification.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_lock_guard.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter/services.dart';

import 'src/constants/firebase_options.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import 'package:flutter_native_splash/flutter_native_splash.dart';

void main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await AccessNotificationService.instance.initialize();

  OneSignal.Debug.setLogLevel(OSLogLevel.verbose);
  OneSignal.initialize("4b4528f3-4738-4dc5-ba04-d2804944fb15");

  runApp(
    const ProviderScope(
      child: AppLockInit(child: FilterResidentApp()),
    ),
  );
}

class AppLockInit extends ConsumerStatefulWidget {
  final Widget child;
  const AppLockInit({super.key, required this.child});

  @override
  ConsumerState<AppLockInit> createState() => _AppLockInitState();
}

class _AppLockInitState extends ConsumerState<AppLockInit> {
  @override
  void initState() {
    super.initState();
    // Post-frame so ProviderScope is fully mounted before we write state
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final service = ref.read(biometricServiceProvider);
      final enabled = await service.isBiometricEnabled();
      if (enabled && mounted) {
        ref.read(appLockProvider.notifier).state = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
