import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/housing_plan.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/dues_payment_card.dart';
// [MY UNIT FEATURE COMMENTED OUT]
// import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class DuesDetailsScreen extends ConsumerWidget {
  const DuesDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync    = ref.watch(myPaymentStatusProvider);
    final computedStatus = ref.watch(duesOnlyStatusProvider);
    final configAsync    = ref.watch(estatePaymentConfigProvider);
    final planAsync      = ref.watch(myHousingPlanProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(title: 'DUES DETAILS', subtitle: 'Estate Payments'),
      body: planAsync.when(
        data: (plan) {
          final config = configAsync.asData?.value;
          // Show if plan has dues OR legacy config is configured
          final hasDues = (plan != null && plan.hasDues) ||
              (config != null && config.isConfigured && config.duesAmount > 0);

          if (!hasDues) return _buildEmptyConfig();

          return statusAsync.when(
            data: (status) => _buildContent(
                context, ref, config, plan, status, computedStatus),
            loading: () => _buildLoader(),
            error: (err, _) => _buildError('$err'),
          );
        },
        loading: () => statusAsync.when(
          // Fallback while plan loads — try legacy config
          data: (status) {
            final config = configAsync.asData?.value;
            if (config == null || !config.isConfigured) return _buildLoader();
            return _buildContent(
                context, ref, config, null, status, computedStatus);
          },
          loading: () => _buildLoader(),
          error: (err, _) => _buildError('$err'),
        ),
        error: (err, _) => _buildError('$err'),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    EstatePaymentConfig? config,
    HousingPlan? plan,
    ResidentPaymentStatus? status,
    PaymentStatusType? computedStatus,
  ) {
    // Prefer plan-level dues values; fall back to legacy config
    final duesAmount     = plan?.hasDues == true ? plan!.duesAmount
                         : (config?.duesAmount ?? 0);
    final duesFrequency  = plan?.hasDues == true ? plan!.duesFrequency
                         : (config?.billingFrequency ?? BillingFrequency.monthly);
    final gracePeriodDays = plan?.hasDues == true ? plan!.duesGracePeriodDays
                          : (config?.gracePeriodDays ?? 7);
    final payRef         = config?.paymentDestinationRef ?? '';
    final oneTimeBillEnabled = config?.oneTimeBillEnabled == true;
    final oneTimeBillAmount  = config?.oneTimeBillAmount ?? 0;

    const int unitMultiplier = 1;

    final includeOneTimeBill =
        oneTimeBillEnabled && status != null && !status.oneTimeBillPaid;
    final displayAmount = includeOneTimeBill
        ? (duesAmount * unitMultiplier) + oneTimeBillAmount
        : (duesAmount * unitMultiplier);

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
            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Info Banner ─────────────────────────────
                ScreenNote(
                  icon: Icons.info_rounded,
                  iconColor: AppColors.teal,
                  backgroundColor: AppColors.tealLight,
                  text:
                      'View your estate dues details. Ensure you pay before the grace period expires to avoid restrictions.',
                ),
                if (status != null && status.prorataCreditRemaining > 0) ...[
                  SizedBox(height: 2.h),
                  ScreenNote(
                    icon: Icons.stars_rounded,
                    iconColor: Colors.white,
                    backgroundColor: AppColors.teal,
                    text:
                        'PRO-RATA CREDIT: You have a credit of ${currencyFormat.format(status.prorataCreditRemaining)} from your previous plan. This will be automatically applied to your next payment.',
                  ),
                ],
                SizedBox(height: 3.h),

                // ── Hero Amount Card ─────────────────────────
                _HeroAmountCard(
                  displayAmount: displayAmount,
                  statusLabel: statusLabel,
                  statusIcon: statusIcon,
                  isRestricted: isRestricted,
                  includeOneTimeBill: includeOneTimeBill,
                  oneTimeBillAmount: oneTimeBillAmount,
                  currencyFormat: currencyFormat,
                ),
                SizedBox(height: 3.5.h),

                // ── Breakdown ────────────────────────────────
                SectionLabel(title: 'PAYMENT BREAKDOWN'),
                SizedBox(height: .5.h),
                _BreakdownCard(
                  duesAmount: duesAmount,
                  duesFrequency: duesFrequency,
                  gracePeriodDays: gracePeriodDays,
                  status: status,
                  unitMultiplier: unitMultiplier,
                  currencyFormat: currencyFormat,
                  dateFormat: dateFormat,
                ),
                SizedBox(height: 3.h),

                // ── How to Pay ───────────────────────────────
                if (payRef.isNotEmpty) ...[
                  SectionLabel(title: 'HOW TO PAY'),
                  SizedBox(height: .5.h),
                  _HowToPayCard(instruction: payRef),
                  SizedBox(height: 2.h),
                ],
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
            backgroundColor: AppColors.surface,
            shape: const RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(24))),
            builder: (_) => DuesPaymentCard(
              config: config ?? EstatePaymentConfig.empty(),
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
            width: 18.w,
            height: 18.w,
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(
              Icons.settings_applications_outlined,
              size: 8.w,
              color: AppColors.textMuted,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            'Dues Not Configured',
            style: TextStyle(
              fontSize: 13.rf,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 0.8.h),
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
          width: 5.w,
          height: 5.w,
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
  final bool includeOneTimeBill;
  final int oneTimeBillAmount;
  final NumberFormat currencyFormat;

  const _HeroAmountCard({
    required this.displayAmount,
    required this.statusLabel,
    required this.statusIcon,
    required this.isRestricted,
    required this.includeOneTimeBill,
    required this.oneTimeBillAmount,
    required this.currencyFormat,
  });

  @override
  Widget build(BuildContext context) {
    final gradientColors = isRestricted
        ? [AppColors.error, const Color(0xFFB91C1C)]
        : [AppColors.teal, AppColors.tealDark];

    // ✅ Fixed: `glowColor` was declared but never used — removed entirely.

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            bottom: -20,
            child: Icon(
              Icons.receipt_long_rounded,
              size: 35.w,
              color: Colors.white.withOpacity(0.05),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(5.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Glass status pill
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: 3.w, vertical: 0.7.h),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(30),
                    border:
                        Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon,
                          color: Colors.white, size: 4.5.w),
                      SizedBox(width: 1.5.w),
                      Text(
                        statusLabel,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.rf,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 2.5.h),
                Text(
                  'TOTAL PAYABLE',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 9.rf,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                  ),
                ),
                SizedBox(height: 0.8.h),
                Text(
                  currencyFormat.format(displayAmount),
                  style: TextStyle(
                    fontSize: 28.rf,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -1,
                  ),
                ),
                if (includeOneTimeBill) ...[
                  SizedBox(height: 1.5.h),
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 3.w, vertical: 0.5.h),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Incl. ${currencyFormat.format(oneTimeBillAmount)} one-time bill',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 9.5.rf,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  final int duesAmount;
  final BillingFrequency duesFrequency;
  final int gracePeriodDays;
  final ResidentPaymentStatus? status;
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
      padding: EdgeInsets.all(4.w),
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
              value: dateFormat.format(status!.nextDueDate),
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
          width: 9.w,
          height: 9.w,
          decoration: BoxDecoration(
            color: AppColors.tealLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 5.w, color: AppColors.teal),
        ),
        SizedBox(width: 3.w),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.rf,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 11.rf,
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
        padding: EdgeInsets.symmetric(vertical: 1.5.h),
        child: Divider(height: 1, thickness: 1, color: AppColors.border),
      );
}

class _HowToPayCard extends StatelessWidget {
  final String instruction;
  const _HowToPayCard({required this.instruction});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accent.withOpacity(0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8.w,
            height: 8.w,
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.info_outline_rounded,
              color: AppColors.accent,
              size: 4.w,
            ),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Text(
              instruction,
              style: TextStyle(
                color: AppColors.accent,
                fontSize: 10.5.rf,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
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

    return Container(
      padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 4.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 6.5.h,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: buttonColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.account_balance_wallet_outlined, size: 5.w),
              SizedBox(width: 2.w),
              Text(
                needsPayment ? 'Pay Overdue Amount' : 'Pay Dues Now',
                style: TextStyle(
                  fontSize: 13.rf,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ],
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