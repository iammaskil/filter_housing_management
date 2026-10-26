import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/live_countdown_badge.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_hero_card.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/housing_plan.dart';
import 'package:filter_housing_management_app/src/common/model/resident_billing_doc.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/dues_payment_card.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class DuesDetailsScreen extends ConsumerWidget {
  const DuesDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync    = ref.watch(myPaymentStatusProvider);
    final computedStatus = ref.watch(duesOnlyStatusProvider);
    final planAsync      = ref.watch(myHousingPlanProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar:
          CustomAppBar(title: 'DUES DETAILS', subtitle: 'Estate Payments'),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: planAsync.when(
            data: (plan) {
              return statusAsync.when(
                data: (status) {
                  final hasDues = (status?.duesAmount != null && status!.duesAmount! > 0) ||
                      (plan != null && plan.hasDues);

                  if (!hasDues) return _buildEmptyConfig();

                  return _buildContent(
                      context, ref, plan, status, computedStatus);
                },
                loading: () => _buildLoader(),
                error: (err, _) => _buildError('$err'),
              );
            },
            loading: () => _buildLoader(),
            error: (err, _) => _buildError('$err'),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    HousingPlan? plan,
    ResidentBillingDoc? status,
    PaymentStatusType? computedStatus,
  ) {
    final duesAmount = status?.duesAmount ?? 0;
    final duesFrequency  = status?.billingFrequency ??
        (plan?.hasDues == true ? plan!.duesFrequency : BillingFrequency.monthly);
    final gracePeriodDays = (status != null && status.gracePeriodDays > 0)
        ? status.gracePeriodDays
        : (plan?.hasDues == true ? plan!.duesGracePeriodDays : 7);

    const int unitMultiplier = 1;
    final displayAmount = duesAmount * unitMultiplier;

    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat     = DateFormat('MMM d, yyyy');
    final actualStatus   = computedStatus ?? status?.status;
    final needsPayment   = actualStatus == PaymentStatusType.grace ||
        actualStatus == PaymentStatusType.restricted;
    final isRestricted   = actualStatus == PaymentStatusType.restricted;

    final (statusLabel, statusIcon, _) = _getStatusAesthetics(actualStatus);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Info Banner ─────────────────────────────
                if (status != null && status.prorataCreditRemaining > 0) ...[
                  const SizedBox(height: 16),
                ],
                if (actualStatus == PaymentStatusType.grace && status != null) ...[
                  Builder(
                    builder: (context) {
                      final nextDue = status.nextDueDate;
                      if (nextDue == null) return const SizedBox.shrink();
                      final graceEndDate = nextDue.add(Duration(days: gracePeriodDays));
                      final daysLeft = graceEndDate.difference(DateTime.now()).inDays;
                      if (daysLeft == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 16),
                          child: Align(
                            alignment: Alignment.center,
                            child: LiveCountdownBadge(
                              targetDate: graceEndDate,
                              badgeColor: AppColors.statusGrace,
                              backgroundColor: AppColors.statusGrace.withValues(alpha: 0.1),
                              prefix: 'Grace Period Ends in ',
                            ),
                          ),
                        );
                      }
                      return const SizedBox(height: 24);
                    }
                  ),
                ] else ...[
                  const SizedBox(height: 24),
                ],

                // ── Hero Amount Card ─────────────────────────
                _HeroAmountCard(
                  displayAmount: displayAmount,
                  statusLabel: statusLabel,
                  statusIcon: statusIcon,
                  isRestricted: isRestricted,
                  currencyFormat: currencyFormat,
                ),
                const SizedBox(height: 24),

                // ── Breakdown ────────────────────────────────
                const SectionLabel(title: 'PAYMENT BREAKDOWN'),
                const SizedBox(height: 8),
                _BreakdownCard(
                  duesAmount: duesAmount,
                  duesFrequency: duesFrequency,
                  gracePeriodDays: gracePeriodDays,
                  status: status,
                  unitMultiplier: unitMultiplier,
                  currencyFormat: currencyFormat,
                  dateFormat: dateFormat,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),

        // ── Sticky Bottom Action ─────────────────────────────
        _BottomAction(
          needsPayment: needsPayment,
          isRestricted: isRestricted,
          onPressed: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            constraints: const BoxConstraints(maxWidth: 540),
            backgroundColor: AppColors.surface,
            shape: const RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(24))),
            builder: (_) => DuesPaymentCard(
              plan: plan,
              status: status,
              computedStatus: computedStatus,
              unitMultiplier: unitMultiplier,
            ),
          ),
        ),
      ],
    );
  }

  (String, IconData, Color) _getStatusAesthetics(PaymentStatusType? status) {
    switch (status) {
      case PaymentStatusType.active:
        return ('Active', Icons.verified_user_rounded, Colors.white);
      case PaymentStatusType.grace:
        return (
          'Grace Period',
          Icons.history_toggle_off_rounded,
          Colors.white
        );
      case PaymentStatusType.restricted:
        return ('Restricted', Icons.report_problem_rounded, Colors.white);
      default:
        return ('Unknown', Icons.help_outline, Colors.white);
    }
  }

  Widget _buildEmptyConfig() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(
              Icons.settings_applications_outlined,
              size: 32,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Dues Not Configured',
            style: TextStyle(
              fontSize: 13.rf,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your estate admin has not set up dues yet.',
            style: TextStyle(
                fontSize: 10.rf, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildLoader() => Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
              strokeWidth: 2, color: AppColors.teal),
        ),
      );

  Widget _buildError(String err) => Center(
        child: Text(
          'Error: $err',
          style: TextStyle(color: AppColors.error, fontSize: 11.rf),
        ),
      );
}

// ── Subwidgets ─────────────────────────────────────────────────────────────────

class _HeroAmountCard extends StatelessWidget {
  final int displayAmount;
  final String statusLabel;
  final IconData statusIcon;
  final bool isRestricted;
  final NumberFormat currencyFormat;

  const _HeroAmountCard({
    required this.displayAmount,
    required this.statusLabel,
    required this.statusIcon,
    required this.isRestricted,
    required this.currencyFormat,
  });

  @override
  Widget build(BuildContext context) {
    final gradientColors = isRestricted
        ? [AppColors.error, const Color(0xFFB91C1C)]
        : [AppColors.teal, AppColors.tealDark];

    return CustomHeroCard(
      gradientColors: gradientColors,
      watermarkIcon: Icons.receipt_long_rounded,
      pillIcon: statusIcon,
      pillText: statusLabel,
      title: 'TOTAL PAYABLE',
      value: currencyFormat.format(displayAmount),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  final int duesAmount;
  final BillingFrequency duesFrequency;
  final int gracePeriodDays;
  final ResidentBillingDoc? status;
  final int unitMultiplier;
  final NumberFormat currencyFormat;
  final DateFormat dateFormat;

  const _BreakdownCard({
    required this.duesAmount,
    required this.duesFrequency,
    required this.gracePeriodDays,
    required this.status,
    required this.unitMultiplier,
    required this.currencyFormat,
    required this.dateFormat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _DetailRow(
            label: 'Periodic Dues',
            value: currencyFormat.format(duesAmount),
            icon: Icons.receipt_outlined,
          ),
          if (unitMultiplier > 1) ...[
            _Divider(),
            _DetailRow(
              label: 'Active Unit Size',
              value: '$unitMultiplier Residents',
              icon: Icons.group_outlined,
            ),
          ],
          _Divider(),
          _DetailRow(
            label: 'Billing Cycle',
            value: getBillingFrequencyByMonth(duesFrequency),
            icon: Icons.sync_rounded,
          ),
          if (status != null) ...[
            _Divider(),
            _DetailRow(
              label: 'Next Due Date',
              value: status!.nextDueDate != null ? dateFormat.format(status!.nextDueDate!) : 'Not set',
              icon: Icons.event_available_rounded,
            ),
            _Divider(),
            _DetailRow(
              label: 'Grace Period',
              value: '$gracePeriodDays Days',
              icon: Icons.hourglass_top_rounded,
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.tealLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: AppColors.teal),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10.rf,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5.rf,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Divider(height: 1, thickness: 1, color: AppColors.border),
      );
}

class _BottomAction extends StatelessWidget {
  final bool needsPayment;
  final bool isRestricted;
  final VoidCallback onPressed;

  const _BottomAction({
    required this.needsPayment,
    required this.isRestricted,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final buttonColor = isRestricted ? AppColors.error : AppColors.teal;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset > 0 ? bottomInset + 12 : 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: AppButton.solid(
            text: needsPayment ? 'Pay Overdue Amount' : 'Pay Dues Now',
            icon: const Icon(Icons.account_balance_wallet_outlined, size: 20, color: Colors.white),
            backgroundColor: buttonColor,
            onPressed: onPressed,
          ),
        ),
      ),
    );
  }
}

// ── Helper ─────────────────────────────────────────────────────────────────────

String getBillingFrequencyByMonth(BillingFrequency frequency) {
  switch (frequency) {
    case BillingFrequency.monthly:      return 'Monthly';
    case BillingFrequency.biMonthly:    return '2 Months';
    case BillingFrequency.quarterly:    return '3 Months';
    case BillingFrequency.semiAnnually: return '6 Months';
    case BillingFrequency.annually:     return 'Yearly';
  }
}