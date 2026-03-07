import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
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

// ── Design Tokens ──────────────────────────────────────────────────────────────

class _DS {
  static const bgBase        = Color(0xFFF7F8FC);
  static const surface       = Colors.white;
  static const teal          = Color(0xFF2FB9B1);
  static const tealDark      = Color(0xFF26A69A);
  static const tealLight     = Color(0xFFEBFAF9);
  static const navy          = Color(0xFF0D1B2A);
  static const textPrimary   = Color(0xFF0D1B2A);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted     = Color(0xFFADB8C7);
  static const border        = Color(0xFFE8EDF4);
  static const error         = Color(0xFFDC2626);
  static const errorLight    = Color(0xFFFEF2F2);
  static const accent        = Color(0xFF2563EB);
  static const accentLight   = Color(0xFFEFF4FF);

  static List<BoxShadow> cardShadow = [
    BoxShadow(color: const Color(0xFF0D1B2A).withOpacity(0.07), blurRadius: 24, offset: const Offset(0, 8)),
    BoxShadow(color: const Color(0xFF0D1B2A).withOpacity(0.03), blurRadius: 6,  offset: const Offset(0, 2)),
  ];
  static List<BoxShadow> subtleShadow = [
    BoxShadow(color: const Color(0xFF0D1B2A).withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4)),
  ];
}

// ── Screen ─────────────────────────────────────────────────────────────────────

class DuesDetailsScreen extends ConsumerWidget {
  const DuesDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync     = ref.watch(myPaymentStatusProvider);
    final computedStatus  = ref.watch(duesOnlyStatusProvider);
    final configAsync     = ref.watch(estatePaymentConfigProvider);

    return Scaffold(
      backgroundColor: _DS.bgBase,
      appBar: _buildAppBar(context),
      body: configAsync.when(
        data: (config) {
          if (config == null || !config.isConfigured) return _buildEmptyConfig();
          return statusAsync.when(
            data: (status) => _buildContent(context, ref, config, status, computedStatus),
            loading: () => _buildLoader(),
            error: (err, _) => _buildError('$err'),
          );
        },
        loading: () => _buildLoader(),
        error: (err, _) => _buildError('$err'),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: _DS.bgBase,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleSpacing: 0,
      leading: Padding(
        padding: EdgeInsets.only(left: 3.w),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 9.w, height: 9.w,
            decoration: BoxDecoration(
              color: _DS.surface, shape: BoxShape.circle,
              border: Border.all(color: _DS.border),
              boxShadow: _DS.subtleShadow,
            ),
            child: Icon(Icons.arrow_back_ios_new_rounded, color: _DS.textPrimary, size: 4.w),
          ),
        ),
      ),
      title: Column(
        children: [
          Text('DUES DETAILS', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.sp, color: _DS.textPrimary, letterSpacing: 2.5)),
          Text('Estate Payments', style: TextStyle(fontSize: 9.sp, color: _DS.textSecondary, fontWeight: FontWeight.w400, letterSpacing: 0.5)),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    EstatePaymentConfig config,
    ResidentPaymentStatus? status,
    PaymentStatusType? computedStatus,
  ) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat     = DateFormat('MMM d, yyyy');
    final actualStatus   = computedStatus ?? status?.status;
    final needsPayment   = actualStatus == PaymentStatusType.grace || actualStatus == PaymentStatusType.restricted;
    final isRestricted   = actualStatus == PaymentStatusType.restricted;

    // [MY UNIT FEATURE COMMENTED OUT]
    const int unitMultiplier = 1;

    final includeOneTimeBill = config.oneTimeBillEnabled && status != null && !status.oneTimeBillPaid;
    final displayAmount = includeOneTimeBill
        ? (config.duesAmount * unitMultiplier) + config.oneTimeBillAmount
        : (config.duesAmount * unitMultiplier);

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
                _InfoBanner(),
                SizedBox(height: 3.h),

                // ── Hero Amount Card ─────────────────────────
                _HeroAmountCard(
                  displayAmount: displayAmount,
                  statusLabel: statusLabel,
                  statusIcon: statusIcon,
                  isRestricted: isRestricted,
                  includeOneTimeBill: includeOneTimeBill,
                  oneTimeBillAmount: config.oneTimeBillAmount,
                  currencyFormat: currencyFormat,
                ),
                SizedBox(height: 3.5.h),

                // ── Breakdown ────────────────────────────────
                _SectionLabel(label: 'PAYMENT BREAKDOWN'),
                SizedBox(height: 1.5.h),
                _BreakdownCard(
                  config: config,
                  status: status,
                  unitMultiplier: unitMultiplier,
                  currencyFormat: currencyFormat,
                  dateFormat: dateFormat,
                ),
                SizedBox(height: 3.h),

                // ── How to Pay ───────────────────────────────
                if (config.paymentDestinationRef.isNotEmpty) ...[
                  _SectionLabel(label: 'HOW TO PAY'),
                  SizedBox(height: 1.5.h),
                  _HowToPayCard(instruction: config.paymentDestinationRef),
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
            backgroundColor: _DS.surface,
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
            builder: (_) => DuesPaymentCard(
              config: config,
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
      case PaymentStatusType.active:     return ('Active',       Icons.verified_user_rounded,      Colors.white);
      case PaymentStatusType.grace:      return ('Grace Period', Icons.history_toggle_off_rounded,  Colors.white);
      case PaymentStatusType.restricted: return ('Restricted',   Icons.report_problem_rounded,      Colors.white);
      default:                           return ('Unknown',       Icons.help_outline,               Colors.white);
    }
  }

  Widget _buildEmptyConfig() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 18.w, height: 18.w,
            decoration: BoxDecoration(color: _DS.bgBase, shape: BoxShape.circle, border: Border.all(color: _DS.border)),
            child: Icon(Icons.settings_applications_outlined, size: 8.w, color: _DS.textMuted),
          ),
          SizedBox(height: 2.h),
          Text('Dues Not Configured', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700, color: _DS.textPrimary)),
          SizedBox(height: 0.8.h),
          Text('Your estate admin has not set up dues yet.', style: TextStyle(fontSize: 10.sp, color: _DS.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildLoader() => Center(
    child: SizedBox(width: 5.w, height: 5.w, child: CircularProgressIndicator(strokeWidth: 2, color: _DS.teal)),
  );

  Widget _buildError(String err) => Center(
    child: Text('Error: $err', style: TextStyle(color: _DS.error, fontSize: 11.sp)),
  );
}

// ── Subwidgets ─────────────────────────────────────────────────────────────────

class _InfoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(3.5.w),
      decoration: BoxDecoration(
        color: _DS.tealLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _DS.teal.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 8.w, height: 8.w,
            decoration: BoxDecoration(color: _DS.teal.withOpacity(0.12), shape: BoxShape.circle),
            child: Icon(Icons.info_rounded, color: _DS.teal, size: 4.w),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Text(
              'View your estate dues details. Ensure you pay before the grace period expires to avoid restrictions.',
              style: TextStyle(fontSize: 10.5.sp, color: _DS.teal, height: 1.5, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 3, height: 14, decoration: BoxDecoration(color: _DS.teal, borderRadius: BorderRadius.circular(2))),
        SizedBox(width: 2.w),
        Text(label, style: TextStyle(fontSize: 9.5.sp, fontWeight: FontWeight.w700, letterSpacing: 1.5, color: _DS.textSecondary)),
      ],
    );
  }
}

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
        ? [_DS.error, const Color(0xFFB91C1C)]
        : [_DS.teal, _DS.tealDark];
    final glowColor = isRestricted ? _DS.error : _DS.teal;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradientColors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: glowColor.withOpacity(0.35), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Stack(
        children: [
          // subtle background pattern
          Positioned(
            right: -20, bottom: -20,
            child: Icon(Icons.receipt_long_rounded, size: 35.w, color: Colors.white.withOpacity(0.05)),
          ),
          Padding(
            padding: EdgeInsets.all(5.w),
            child: Column(
              children: [
                // Glass status pill
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.7.h),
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
                      Text(statusLabel, style: TextStyle(color: Colors.white, fontSize: 10.sp, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                SizedBox(height: 2.5.h),
                Text('TOTAL PAYABLE', style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 9.sp, fontWeight: FontWeight.w600, letterSpacing: 2)),
                SizedBox(height: 0.8.h),
                Text(
                  currencyFormat.format(displayAmount),
                  style: TextStyle(fontSize: 28.sp, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -1),
                ),
                if (includeOneTimeBill) ...[
                  SizedBox(height: 1.5.h),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.5.h),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Incl. ${currencyFormat.format(oneTimeBillAmount)} one-time bill',
                      style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 9.5.sp, fontWeight: FontWeight.w500),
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
  final EstatePaymentConfig config;
  final ResidentPaymentStatus? status;
  final int unitMultiplier;
  final NumberFormat currencyFormat;
  final DateFormat dateFormat;

  const _BreakdownCard({
    required this.config,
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
        color: _DS.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _DS.border),
        boxShadow: _DS.subtleShadow,
      ),
      child: Column(
        children: [
          _DetailRow(label: 'Periodic Dues',   value: currencyFormat.format(config.duesAmount), icon: Icons.receipt_outlined),
          if (unitMultiplier > 1) ...[
            _Divider(),
            _DetailRow(label: 'Active Unit Size', value: '$unitMultiplier Residents', icon: Icons.group_outlined),
          ],
          _Divider(),
          _DetailRow(label: 'Billing Cycle', value: getBillingFrequencyByMonth(config.billingFrequency), icon: Icons.sync_rounded),
          if (status != null) ...[
            _Divider(),
            _DetailRow(label: 'Next Due Date',  value: dateFormat.format(status!.nextDueDate), icon: Icons.event_available_rounded),
            _Divider(),
            _DetailRow(label: 'Grace Period',   value: '${config.gracePeriodDays} Days', icon: Icons.hourglass_top_rounded),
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
  const _DetailRow({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9.w, height: 9.w,
          decoration: BoxDecoration(color: _DS.tealLight, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 4.w, color: _DS.teal),
        ),
        SizedBox(width: 3.w),
        Expanded(child: Text(label, style: TextStyle(fontSize: 11.sp, color: _DS.textSecondary, fontWeight: FontWeight.w500))),
        Text(value, style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w700, color: _DS.textPrimary)),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: 1.5.h),
    child: Divider(height: 1, thickness: 1, color: _DS.border),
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
        color: _DS.accentLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _DS.accent.withOpacity(0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8.w, height: 8.w,
            decoration: BoxDecoration(color: _DS.accent.withOpacity(0.12), shape: BoxShape.circle),
            child: Icon(Icons.info_outline_rounded, color: _DS.accent, size: 4.w),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Text(instruction, style: TextStyle(color: _DS.accent, fontSize: 10.5.sp, height: 1.5, fontWeight: FontWeight.w500)),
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
  const _BottomAction({required this.needsPayment, required this.isRestricted, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final buttonColor = isRestricted ? _DS.error : _DS.teal;

    return Container(
      padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 4.h),
      decoration: BoxDecoration(
        color: _DS.surface,
        border: Border(top: BorderSide(color: _DS.border)),
        boxShadow: [BoxShadow(color: _DS.navy.withOpacity(0.06), blurRadius: 16, offset: const Offset(0, -4))],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 6.5.h,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: buttonColor,
            foregroundColor: Colors.white,
            elevation: 6,
            shadowColor: buttonColor.withOpacity(0.35),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.account_balance_wallet_outlined, size: 5.w),
              SizedBox(width: 2.w),
              Text(
                needsPayment ? 'Pay Overdue Amount' : 'Pay Dues Now',
                style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700, letterSpacing: 0.2),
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