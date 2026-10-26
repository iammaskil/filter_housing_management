import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/live_countdown_badge.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/resident_billing_doc.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/rent_payment_card.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class RentDetailsScreen extends ConsumerWidget {
  const RentDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rentAsync = ref.watch(myRentConfigProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(title: 'RENT DETAILS', subtitle: 'Payments & Dues'),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: rentAsync.when(
            data: (config) {
              if (config == null) return _buildEmpty();
              return _buildContent(context, ref, config);
            },
            loading: () => Center(
                child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.teal))),
            error: (err, _) => Center(
                child: Text('Error: $err',
                    style: TextStyle(color: AppColors.error, fontSize: 11.rf))),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, ResidentBillingDoc config) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat = DateFormat('MMM d, yyyy');
    final actualStatus = ref.watch(rentOnlyStatusProvider) ?? config.status;
    final needsPayment = actualStatus == PaymentStatusType.grace ||
        actualStatus == PaymentStatusType.restricted;
    final isRestricted = actualStatus == PaymentStatusType.restricted;
    final displayAmount = config.rentAmount ?? 0;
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
                // ── Info Banner ──────────────────────────────
                if (config.prorataCreditRemaining > 0) ...[
                  const SizedBox(height: 16),
                ],
                if (actualStatus == PaymentStatusType.grace) ...[
                  Builder(
                    builder: (context) {
                      final nextDue = config.nextRentDueDate;
                      if (nextDue == null) return const SizedBox.shrink();
                      final graceEndDate = nextDue.add(Duration(days: config.gracePeriodDays));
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
                const SizedBox(height: 12),
                _BreakdownCard(
                  config: config,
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
          config: config,
        ),
      ],
    );
  }

  (String, IconData, Color) _getStatusAesthetics(PaymentStatusType? status) {
    switch (status) {
      case PaymentStatusType.active:
        return ('Active', Icons.verified_user_rounded, Colors.white);
      case PaymentStatusType.grace:
        return ('Grace Period', Icons.history_toggle_off_rounded, Colors.white);
      case PaymentStatusType.restricted:
        return ('Restricted', Icons.report_problem_rounded, Colors.white);
      default:
        return ('Unknown', Icons.help_outline, Colors.white);
    }
  }

  Widget _buildEmpty() {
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
                border: Border.all(color: AppColors.border)),
            child: Icon(Icons.home_outlined, size: 32, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          Text('Rent Not Configured',
              style: TextStyle(
                  fontSize: 13.rf,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          Text('Your estate admin has not configured rent yet.',
              style: TextStyle(fontSize: 10.rf, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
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

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            bottom: -20,
            child: Icon(Icons.home_work_rounded,
                size: 140, color: Colors.white.withValues(alpha: 0.05)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Glass status pill
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, color: Colors.white, size: 14),
                      const SizedBox(width: 6),
                      Text(statusLabel,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.rf,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('TOTAL PAYABLE',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 10.rf,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8)),
                const SizedBox(height: 6),
                Text(
                  currencyFormat.format(displayAmount),
                  style: TextStyle(
                      fontSize: 22.rf,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  final ResidentBillingDoc config;
  final NumberFormat currencyFormat;
  final DateFormat dateFormat;

  const _BreakdownCard({
    required this.config,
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
              label: 'Rent Amount',
              value: currencyFormat.format(config.rentAmount),
              icon: Icons.receipt_outlined),
          _Divider(),
          _DetailRow(
              label: 'Billing Cycle',
              value: getBillingFrequencyLabel(config.billingFrequency),
              icon: Icons.sync_rounded),
          _Divider(),
          _DetailRow(
              label: 'Next Due Date',
              value: config.nextRentDueDate != null ? dateFormat.format(config.nextRentDueDate!) : 'N/A',
              icon: Icons.event_available_rounded),
          _Divider(),
          _DetailRow(
              label: 'Grace Period',
              value: '${config.gracePeriodDays} Days',
              icon: Icons.hourglass_top_rounded),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _DetailRow(
      {required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
              color: AppColors.tealLight, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 16, color: AppColors.teal),
        ),
        const SizedBox(width: 12),
        Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: 10.rf,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5))),
        Text(value,
            style: TextStyle(
                fontSize: 12.5.rf,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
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
  final ResidentBillingDoc config;

  const _BottomAction({
    required this.needsPayment,
    required this.isRestricted,
    required this.config,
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
            text: needsPayment ? 'Pay Overdue Amount' : 'Pay Rent Now',
            icon: const Icon(Icons.account_balance_wallet_outlined, size: 20, color: Colors.white),
            backgroundColor: buttonColor,
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              constraints: const BoxConstraints(maxWidth: 540),
              backgroundColor: AppColors.surface,
              shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
              builder: (_) => RentPaymentCard(config: config),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Helper ─────────────────────────────────────────────────────────────────────

String getBillingFrequencyLabel(BillingFrequency frequency) {
  switch (frequency) {
    case BillingFrequency.monthly:
      return 'Monthly';
    case BillingFrequency.biMonthly:
      return 'Bi-Monthly';
    case BillingFrequency.quarterly:
      return 'Quarterly';
    case BillingFrequency.semiAnnually:
      return 'Semi-Annual';
    case BillingFrequency.annually:
      return 'Annual';
  }
}
