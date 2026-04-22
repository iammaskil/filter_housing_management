import 'package:permission_handler/permission_handler.dart';

class AppPermissionHandler {
  AppPermissionHandler._();

  /// Permissions for Residents (Push Notifications)
  static Future<void> requestResidentPermissions() async {
    await [
      Permission.notification,
    ].request();
  }
}
