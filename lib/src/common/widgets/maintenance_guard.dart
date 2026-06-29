import 'package:filter_housing_management_app/src/modules/settings/controller/system_maintenance_controller.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/system_maintenance_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MaintenanceGuard extends ConsumerWidget {
  final Widget child;

  const MaintenanceGuard({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maintenanceAsync = ref.watch(systemMaintenanceProvider);

    return maintenanceAsync.when(
      data: (state) {
        if (state.isEnabled) {
          return SystemMaintenanceScreen(
            endTime: state.endTime,
            message: state.message,
          );
        }
        return child;
      },
      error: (error, stackTrace) => child,
      loading: () => child, // Seamless startup flow without flashing loading indicators
    );
  }
}
