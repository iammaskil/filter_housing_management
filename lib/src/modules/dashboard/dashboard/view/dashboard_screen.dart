// ignore_for_file: public_member_api_docs, sort_constructors_first, use_build_context_synchronously
import 'package:filter_housing_management_app/src/modules/dashboard/dashboard/view/widgets/dashboard_loaded_screen.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../estate/provider/user_provider.dart';
import 'widgets/error_dashboard_screen.dart';
import 'widgets/loading_dashboard.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estateState = ref.watch(userProvider);
   

  

    return estateState.user.when(
      data: (data) => const DashboardLoadedScreen(),
      error: (error, stackTrace) => const ErrorDashboardScreen(),
      loading: () => loadingHomePage(),
    );
  }
}
