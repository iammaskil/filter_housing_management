import 'package:filter_housing_management_app/src/app.dart';
import 'package:filter_housing_management_app/src/common/services/passcode_service.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_lock_guard.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter/services.dart';

import 'package:filter_housing_management_app/src/common/services/notifications/notification_hub.dart';

import 'src/constants/firebase_options.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

void main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Central Notification Hub initialization
  await NotificationHub.initialize();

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
      final service = ref.read(passcodeServiceProvider);
      final shouldLock = await service.shouldLockOnStartup();
      if (shouldLock && mounted) {
        ref.read(appLockProvider.notifier).state = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
