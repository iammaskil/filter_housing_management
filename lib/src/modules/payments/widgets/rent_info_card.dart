import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/common/model/resident_rent_config.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

/// Displays rent information on the tenant's dashboard.
///
/// Only shows if the user has a rent config (i.e., is a tenant with an
/// assigned housing plan). Owners will not see this card.
class RentInfoCard extends ConsumerWidget {
  const RentInfoCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rentConfigAsync = ref.watch(myRentConfigProvider);

    return rentConfigAsync.when(
      data: (config) {
        if (config == null) return const SizedBox.shrink();
        return _buildRentCard(config);
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildRentCard(ResidentRentConfig config) {
    final currencyFormat =
        NumberFormat.currency(symbol: '\u20a6', decimalDigits: 0);
    final dateFormat = DateFormat('dd MMM yyyy');

    // Determine status styling
    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    switch (config.status) {
      case PaymentStatusType.active:
        statusColor = const Color(0xFF27AE60);
        statusLabel = 'Paid';
        statusIcon = Icons.check_circle_outline;
        break;
      case PaymentStatusType.grace:
        final daysLeft =
            config.nextRentDueDate.difference(DateTime.now()).inDays +
                config.gracePeriodDays;
        statusColor = const Color(0xFFF39C12);
        statusLabel = '${daysLeft}D Grace';
        statusIcon = Icons.schedule;
        break;
      case PaymentStatusType.restricted:
        statusColor = const Color(0xFFE74C3C);
        statusLabel = 'Overdue';
        statusIcon = Icons.warning_amber_rounded;
        break;
    }

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
            spreadRadius: 1,
          ),
        ],
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          // Icon Container
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.home_work_outlined,
                color: config.status == PaymentStatusType.active
                    ? Colors.green
                    : config.status == PaymentStatusType.grace
                        ? Colors.orange
                        : Colors.red,
                size: 20),
          ),
          SizedBox(width: 14),
          // Details Column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Rent',
                      style: AppTextStyles.cardTitle.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Status Badge
                  ],
                ),
                SizedBox(height: 4),
                Text(
                  'Next due: ${dateFormat.format(config.nextRentDueDate)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[500],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          // Amount
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                currencyFormat.format(config.rentAmount),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1A1A2E),
                ),
              ),
              SizedBox(height: 2),
              Text(
                config.billingFrequency.name,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[400],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

