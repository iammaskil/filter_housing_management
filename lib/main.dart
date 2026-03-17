import 'package:filter_housing_management_app/src/app.dart';
import 'package:filter_housing_management_app/src/common/utils/push_notification.dart';
import 'package:filter_housing_management_app/src/utils/internet_snackbar.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/constants/firebase_options.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  await AccessNotificationService.instance.initialize();

  runApp(
    const ProviderScope(
      child: NetworkOverlayWidget(child: FilterResidentApp()),
    ),
  );                                                 
}
