import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';

import 'package:filter_housing_management_app/src/modules/payments/widgets/live_countdown_badge.dart';

/// Displays a payment status card on the dashboard.
class PaymentStatusCard extends ConsumerWidget {
  const PaymentStatusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentStatusAsync = ref.watch(effectivePaymentStatusProvider);
    final computedStatus = ref.watch(paymentStatusTypeProvider);
    final graceEndDate = ref.watch(closestGraceEndDateProvider);

    // Check if the estate is using automated payments
    // NOTE: Requires importing user_provider.dart or estate_provider.dart if not already
    // Actually, estate_provider is usually available. We'll import it at the top.
    final isAutomatedPayments =
        ref.watch(estateProvider).estate.valueOrNull?.isAutomatedPayments ??
            true;

    return paymentStatusAsync.when(
      data: (status) => _buildCard(
          context, status, computedStatus, graceEndDate, isAutomatedPayments),
      loading: () => _buildLoadingCard(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildCard(
      BuildContext context,
      ResidentPaymentStatus? status,
      PaymentStatusType? computedStatus,
      DateTime? graceEndDate,
      bool isAutomatedPayments) {
    // Use computedStatus as the authoritative value — it handles:
    //   • Manual estates with no payment doc (defaults to restricted)
    //   • Time-based grace/restriction for automated estates
    // If both are null, hide the card (user data not yet loaded).
    final effectiveStatus = computedStatus ?? status?.status;
    if (effectiveStatus == null) return const SizedBox.shrink();
    Color statusColor;
    IconData statusIcon;
    String statusText;
    String actionText;

    switch (effectiveStatus) {
      case PaymentStatusType.active:
        statusColor = AppColors.primary;
        statusIcon = Icons.check_circle;
        statusText = 'Active';
        actionText = 'View details';
        break;
      case PaymentStatusType.grace:
        statusColor = Colors.orange;
        statusIcon = Icons.schedule;
        final daysLeft = graceEndDate != null
            ? graceEndDate.difference(DateTime.now()).inDays
            : 0;
            
        if (daysLeft == 0 && graceEndDate != null) {
          // Special case for 0 days left: Show live countdown instead of standard text chip
          return LiveCountdownBadge(
            targetDate: graceEndDate,
            badgeColor: statusColor,
            backgroundColor: statusColor.withValues(alpha: 0.1),
            isCompact: true,
            suffix: ' Grace',
          );
        }
        
        statusText = '${daysLeft}D Grace';
        actionText = 'Pay now';
        break;
      case PaymentStatusType.restricted:
        statusColor = Colors.red;
        statusIcon = Icons.warning;
        statusText = 'Restricted';
        actionText = isAutomatedPayments ? 'Resolve' : 'Contact manager';
        break;
      case PaymentStatusType.suspended:
        statusColor = Colors.blueGrey;
        statusIcon = Icons.hourglass_top_rounded;
        statusText = 'Pending Plan';
        actionText = 'Contact manager';
        break;
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: statusColor.withValues(alpha: 0.2)),
      ),
      child: Center(
          child: Text(
        statusText,
        style: AppTextStyles.caption.copyWith(
          color: statusColor,
          fontWeight: FontWeight.bold,
          fontSize: 9.rf,
        ),
      )),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Center(
        child: SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.grey.shade400,
          ),
        ),
      ),
    );
  }
}
