import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oktoast/oktoast.dart';
import 'package:sizer/sizer.dart';

import 'common/theme/theme_data.dart';

class FilterResidentApp extends ConsumerStatefulWidget {
  const FilterResidentApp({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _FilterResidentAppState();
}

class _FilterResidentAppState extends ConsumerState<FilterResidentApp> {
  @override
  void initState() {
    // ref.read(pushNotificationRepositoryProvider).initOneSignal();
    //Remove this method to stop OneSignal Debugging

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return OKToast(
      child: Sizer(
        builder: (context, orientation, deviceType) => MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: 'Filter Resident',
          theme: themeData(),
          // clamp textScaleFactor so system values < 1 don't shrink UI
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            final safeScale =
                mq.textScaleFactor < 1.0 ? 1.0 : mq.textScaleFactor;
            return MediaQuery(
                data: mq.copyWith(textScaler: TextScaler.linear(safeScale)),
                child: child!);
          },
          routerDelegate: router.routerDelegate,
          routeInformationParser: router.routeInformationParser,
          routeInformationProvider: router.routeInformationProvider,
        ),
      ),
    );
  }
}
