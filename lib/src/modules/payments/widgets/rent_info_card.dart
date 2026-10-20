import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/resident_billing_doc.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────
const _kCardBorder = Color(0xFFE8EDF4);
const _kTextDark = Color(0xFF1A2B3C);
const _kTextMuted = Color(0xFF8A9BB0);

/// Displays rent information on the tenant's dashboard.
///
/// Only shows if the user has a rent config (i.e., is a tenant with an
/// assigned housing plan). Owners will not see this card.
class RentInfoCard extends ConsumerWidget {
  const RentInfoCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estate = ref.watch(estateProvider).estate.valueOrNull;
    if (estate != null && !estate.isAutomatedPayments) {
      return const SizedBox.shrink();
    }

    final userState = ref.watch(userProvider);
    final liveUser =
        ref.watch(unitUserStreamProvider).value ?? userState.user.value;
    if (liveUser == null ||
        !liveUser.isTenant ||
        liveUser.housingPlanId == null) {
      return const SizedBox.shrink();
    }

    final rentConfigAsync = ref.watch(myRentConfigProvider);

    return rentConfigAsync.when(
      data: (config) {
        if (config == null || config.housingPlanId == null) {
          return const SizedBox.shrink();
        }
        return _buildRentCard(config);
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildRentCard(ResidentBillingDoc config) {
    final currencyFormat =
        NumberFormat.currency(symbol: '\u20a6', decimalDigits: 0);
    final dateFormat = DateFormat('dd MMM yyyy');

    // Determine status styling
    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    final now = DateTime.now();
    final nextDue = config.nextRentDueDate;

    bool isDateOverdue = nextDue != null && !nextDue.isAfter(now);
    bool isGrace = config.status == PaymentStatusType.grace || isDateOverdue;
    bool isRestricted = config.status == PaymentStatusType.restricted;
    bool isSuspended = config.status == PaymentStatusType.suspended;

    if (isDateOverdue) {
      final daysSinceDue = now.difference(nextDue).inDays;
      if (daysSinceDue > config.gracePeriodDays) {
        isRestricted = true;
        isGrace = false;
      }
    }

    if (isRestricted) {
      statusColor = AppColors.error;
      statusLabel = config.status == PaymentStatusType.suspended
          ? 'Suspended'
          : 'Overdue';
      statusIcon = Icons.warning_amber_rounded;
    } else if (isGrace) {
      final daysLeft = nextDue != null
          ? config.gracePeriodDays - now.difference(nextDue).inDays
          : config.gracePeriodDays;
      statusColor = AppColors.amber;
      statusLabel = '${daysLeft < 0 ? 0 : daysLeft}d Grace';
      statusIcon = Icons.schedule_rounded;
    } else if (isSuspended) {
      statusColor = AppColors.blueLight;
      statusLabel = 'Suspended';
      statusIcon = Icons.block_rounded;
    } else {
      statusColor = AppColors.primary;
      statusLabel = 'Paid';
      statusIcon = Icons.check_circle_outline_rounded;
    }

    return Container(
      margin: EdgeInsets.symmetric(vertical: 1.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kCardBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            // ── Accent strip — color tracks payment status ────────────────
            Container(
              height: 4,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [statusColor, statusColor.withValues(alpha: 0.5)],
                ),
              ),
            ),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.8.h),
              child: Row(
                children: [
                  // ── Icon container ────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                          color: statusColor.withValues(alpha: 0.20)),
                    ),
                    child: Icon(
                      Icons.home_work_outlined,
                      color: statusColor,
                      size: 20,
                    ),
                  ),

                  SizedBox(width: 3.5.w),

                  // ── Details ───────────────────────────────────────────────
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Rent',
                              style: TextStyle(
                                fontSize: 15.rf,
                                fontWeight: FontWeight.w800,
                                color: _kTextDark,
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Status badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: statusColor.withValues(alpha: 0.25)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(statusIcon,
                                      color: statusColor, size: 14),
                                  const SizedBox(width: 4),
                                  Text(
                                    statusLabel,
                                    style: TextStyle(
                                      fontSize: 11.rf,
                                      fontWeight: FontWeight.w800,
                                      color: statusColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_rounded,
                                size: 14, color: _kTextMuted),
                            const SizedBox(width: 4),
                            Text(
                              'Due ${config.nextRentDueDate != null ? dateFormat.format(config.nextRentDueDate!) : 'N/A'}',
                              style: TextStyle(
                                fontSize: 11.rf,
                                color: _kTextMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // ── Amount + frequency ────────────────────────────────────
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        currencyFormat.format(config.rentAmount ?? 0),
                        style: TextStyle(
                          fontSize: 15.5.rf,
                          fontWeight: FontWeight.w900,
                          color: _kTextDark,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F7FB),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          config.billingFrequency.name,
                          style: TextStyle(
                            fontSize: 10.5.rf,
                            fontWeight: FontWeight.w700,
                            color: _kTextMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
