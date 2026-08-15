import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';
import 'package:flutter/material.dart';

/// Displays the custom modal informing the resident that online payments
/// are temporarily paused while settlement account verification is underway.
Future<void> showPaymentsPausedDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => ManagerActionConfirmDialog(
      title: 'Payments Paused',
      subtitle: 'Settlement Verification In Progress',
      description:
          'Online payments for this estate are temporarily paused while settlement account details are being verified. Please contact estate management for assistance.',
      confirmText: 'I Understand',
      cancelText: 'Close',
      iconData: Icons.pause_circle_outline_rounded,
      headerBgColor: const Color(0xFFFFF8E1),
      iconBoxColor: const Color(0xFFFFECB3),
      iconColor: const Color(0xFFF57F17),
      confirmBtnColor: AppColors.primary,
    ),
  );
}
