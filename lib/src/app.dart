import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oktoast/oktoast.dart';
import 'package:sizer/sizer.dart';

import 'common/theme/theme_data.dart';
import 'common/widgets/app_lock_guard.dart';
import 'common/widgets/maintenance_guard.dart';
import 'utils/internet_snackbar.dart';

class FilterResidentApp extends ConsumerStatefulWidget {
  const FilterResidentApp({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _FilterResidentAppState();
}

class _FilterResidentAppState extends ConsumerState<FilterResidentApp> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      FirebaseAuth.instance;
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OKToast(
      child: Sizer(
        builder: (context, orientation, deviceType) => MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: 'Filter Resident',
          theme: themeData(),
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: mq.textScaler.clamp(
                  minScaleFactor: 0.85,
                  maxScaleFactor: 1.25,
                ),
              ),
              child: AppLifecycleObserver(
                child: MaintenanceGuard(
                  child: LockGuard(
                    child: NetworkOverlayWidget(
                      child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () =>
                              FocusManager.instance.primaryFocus?.unfocus(),
                          child: child!),
                    ),
                  ),
                ),
              ),
            );
          },
          routerDelegate: router.routerDelegate,
          routeInformationParser: router.routeInformationParser,
          routeInformationProvider: router.routeInformationProvider,
        ),
      ),
    );
  }
}
