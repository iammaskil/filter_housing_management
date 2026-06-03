import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/common/model/resident_rent_config.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/rent_payment_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class RentDetailsScreen extends ConsumerWidget {
  const RentDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rentAsync = ref.watch(myRentConfigProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(title: 'RENT DETAILS', subtitle: 'Payments & Dues'),
      body: rentAsync.when(
        data: (config) {
          if (config == null) return _buildEmpty();
          return _buildContent(context, ref, config);
        },
        loading: () => Center(
            child: SizedBox(
                width: 5.w,
                height: 5.w,
                child:
                    CircularProgressIndicator(strokeWidth: 2, color: AppColors.teal))),
        error: (err, _) => Center(
            child: Text('Error: $err',
                style: TextStyle(color: AppColors.error, fontSize: 11.rf))),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, ResidentRentConfig config) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat = DateFormat('MMM d, yyyy');
    final actualStatus = ref.watch(rentOnlyStatusProvider) ?? config.status;
    final needsPayment = actualStatus == PaymentStatusType.grace ||
        actualStatus == PaymentStatusType.restricted;
    final isRestricted = actualStatus == PaymentStatusType.restricted;
    final displayAmount = config.rentAmount;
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
                // ── Info Banner ──────────────────────────────
                ScreenNote(
                  icon: Icons.home_rounded,
                  iconColor: AppColors.teal,
                  backgroundColor: AppColors.tealLight,
                  text:
                      'Track your rent payment details and status. Ensure timely payments to avoid account restrictions.',
                ),
                if (config.prorataCreditRemaining > 0) ...[
                  SizedBox(height: 2.h),
                  ScreenNote(
                    icon: Icons.stars_rounded,
                    iconColor: Colors.white,
                    backgroundColor: AppColors.teal,
                    text:
                        'PRO-RATA CREDIT: You have a credit of ${currencyFormat.format(config.prorataCreditRemaining)} from your previous plan. This will be automatically applied to your next payment.',
                  ),
                ],
                SizedBox(height: 3.h),

                // ── Hero Amount Card ─────────────────────────
                _HeroAmountCard(
                  displayAmount: displayAmount,
                  statusLabel: statusLabel,
                  statusIcon: statusIcon,
                  isRestricted: isRestricted,
                  currencyFormat: currencyFormat,
                ),
                SizedBox(height: 3.5.h),

                // ── Breakdown ────────────────────────────────
                SectionLabel(title: 'PAYMENT BREAKDOWN'),
                SizedBox(height: 1.5.h),
                _BreakdownCard(
                  config: config,
                  currencyFormat: currencyFormat,
                  dateFormat: dateFormat,
                ),
                SizedBox(height: 3.h),
              ],
            ),
          ),
        ),

        // ── Sticky Bottom Action ─────────────────────────────
        _BottomAction(
          needsPayment: needsPayment,
          isRestricted: isRestricted,
          config: config,
          context: context,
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
            width: 18.w,
            height: 18.w,
            decoration: BoxDecoration(
                color: AppColors.bgBase,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border)),
            child: Icon(Icons.home_outlined, size: 8.w, color: AppColors.textMuted),
          ),
          SizedBox(height: 2.h),
          Text('Rent Not Configured',
              style: TextStyle(
                  fontSize: 13.rf,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          SizedBox(height: 0.8.h),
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
                size: 35.w, color: Colors.white.withOpacity(0.05)),
          ),
          Padding(
            padding: EdgeInsets.all(5.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Glass status pill
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.7.h),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, color: Colors.white, size: 3.5.w),
                      SizedBox(width: 1.5.w),
                      Text(statusLabel,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.rf,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                SizedBox(height: 2.5.h),
                Text('TOTAL PAYABLE',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 9.rf,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2)),
                SizedBox(height: 0.8.h),
                Text(
                  currencyFormat.format(displayAmount),
                  style: TextStyle(
                      fontSize: 28.rf,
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
  final ResidentRentConfig config;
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
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        //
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
              value: dateFormat.format(config.nextRentDueDate),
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
          width: 9.w,
          height: 9.w,
          decoration: BoxDecoration(
              color: AppColors.tealLight, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 4.w, color: AppColors.teal),
        ),
        SizedBox(width: 3.w),
        Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: 11.rf,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500))),
        Text(value,
            style: TextStyle(
                fontSize: 11.rf,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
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

class _BottomAction extends StatelessWidget {
  final bool needsPayment;
  final bool isRestricted;
  final ResidentRentConfig config;
  final BuildContext context;

  const _BottomAction({
    required this.needsPayment,
    required this.isRestricted,
    required this.config,
    required this.context,
  });

  @override
  Widget build(BuildContext ctx) {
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
          onPressed: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: AppColors.surface,
            shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
            builder: (_) => RentPaymentCard(config: config),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: buttonColor,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.account_balance_wallet_outlined, size: 5.w),
              SizedBox(width: 2.w),
              Text(
                needsPayment ? 'Pay Overdue Amount' : 'Pay Rent Now',
                style: TextStyle(
                    fontSize: 13.rf,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2),
              ),
            ],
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


