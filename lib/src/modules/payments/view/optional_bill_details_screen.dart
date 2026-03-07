import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/optional_bill_payment_sheet.dart';
// [MY UNIT FEATURE COMMENTED OUT]
// import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

// ── Design Tokens ──────────────────────────────────────────────────────────────

class _DS {
  static const bgBase = Color(0xFFF7F8FC);
  static const surface = Colors.white;
  static const teal = Color(0xFF2FB9B1);
  static const tealDark = Color(0xFF26A69A);
  static const tealLight = Color(0xFFEBFAF9);
  static const navy = Color(0xFF0D1B2A);
  static const textPrimary = Color(0xFF0D1B2A);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted = Color(0xFFADB8C7);
  static const border = Color(0xFFE8EDF4);
  static const statusPaid = Color(0xFF059669);
  static const statusGrace = Color(0xFFF59E0B);
  static const statusError = Color(0xFFDC2626);

  static List<BoxShadow> cardShadow = [
    BoxShadow(
        color: const Color(0xFF0D1B2A).withOpacity(0.07),
        blurRadius: 24,
        offset: const Offset(0, 8)),
    BoxShadow(
        color: const Color(0xFF0D1B2A).withOpacity(0.03),
        blurRadius: 6,
        offset: const Offset(0, 2)),
  ];
  static List<BoxShadow> subtleShadow = [
    BoxShadow(
        color: const Color(0xFF0D1B2A).withOpacity(0.04),
        blurRadius: 12,
        offset: const Offset(0, 4)),
  ];
}

// ── Screen ─────────────────────────────────────────────────────────────────────

class OptionalBillDetailsScreen extends ConsumerWidget {
  final OneTimeBill bill;
  const OptionalBillDetailsScreen({super.key, required this.bill});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billsAsync = ref.watch(myBillsProvider);
    final liveBill = billsAsync.whenData((bills) {
      try {
        return bills.firstWhere((b) => b.billId == bill.billId);
      } catch (_) {
        return bill;
      }
    });
    final currentBill = liveBill.value ?? bill;

    final userId = ref.read(userProvider).user.value?.uid;
    final isPaid = userId != null && currentBill.isPaidByResident(userId);
    final isExpired = currentBill.isExpired;

    // [MY UNIT FEATURE COMMENTED OUT] — unitMultiplier always 1
    int unitMultiplier = 1;

    final displayAmount = currentBill.amount * unitMultiplier;

    // ── Status resolution ─────────────────────────────────
    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    if (isPaid) {
      statusColor = _DS.statusPaid;
      statusLabel = 'Paid';
      statusIcon = Icons.check_circle_rounded;
    } else if (isExpired) {
      statusColor = _DS.textMuted;
      statusLabel = 'Expired';
      statusIcon = Icons.event_busy_rounded;
    } else if (userId != null) {
      final billStatus = computeBillStatus(currentBill, userId);
      switch (billStatus) {
        case PaymentStatusType.active:
          statusColor = _DS.teal;
          statusLabel = 'Active';
          statusIcon = Icons.verified_user_rounded;
          break;
        case PaymentStatusType.grace:
          statusColor = _DS.statusGrace;
          statusLabel = 'Grace Period';
          statusIcon = Icons.timer_rounded;
          break;
        case PaymentStatusType.restricted:
          statusColor = _DS.statusError;
          statusLabel = 'Restricted';
          statusIcon = Icons.gpp_bad_rounded;
          break;
      }
    } else {
      statusColor = _DS.textMuted;
      statusLabel = 'Unknown';
      statusIcon = Icons.help_outline_rounded;
    }

    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat = DateFormat('MMM d, yyyy');

    return Scaffold(
      backgroundColor: _DS.bgBase,
      appBar: _buildAppBar(context),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Info Banner ──────────────────────────
                  _InfoBanner(),
                  SizedBox(height: 3.h),

                  // ── Hero Card ────────────────────────────
                  _HeroCard(
                    title: currentBill.title,
                    displayAmount: displayAmount,
                    statusColor: statusColor,
                    statusLabel: statusLabel,
                    statusIcon: statusIcon,
                    currencyFormat: currencyFormat,
                  ),
                  SizedBox(height: 3.5.h),

                  // ── Details ──────────────────────────────
                  _SectionLabel(label: 'DETAILS'),
                  SizedBox(height: 1.5.h),
                  _DetailsCard(
                    currentBill: currentBill,
                    unitMultiplier: unitMultiplier,
                    isExpired: isExpired,
                    dateFormat: dateFormat,
                  ),

                  SizedBox(height: 12.h), // clearance for bottom bar
                ],
              ),
            ),
          ),

          // ── Sticky Bottom Action ─────────────────────────
          _BottomAction(
            isPaid: isPaid,
            isExpired: isExpired,
            displayAmount: displayAmount,
            statusColor: statusColor,
            currencyFormat: currencyFormat,
            currentBill: currentBill,
            unitMultiplier: unitMultiplier,
            context: context,
          ),
        ],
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
            width: 9.w,
            height: 9.w,
            decoration: BoxDecoration(
              color: _DS.surface,
              shape: BoxShape.circle,
              border: Border.all(color: _DS.border),
              boxShadow: _DS.subtleShadow,
            ),
            child: Icon(Icons.arrow_back_ios_new_rounded,
                color: _DS.textPrimary, size: 4.w),
          ),
        ),
      ),
      title: Column(
        children: [
          Text('BILL DETAILS',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.sp,
                  color: _DS.textPrimary,
                  letterSpacing: 2.5)),
          Text('Optional Bills',
              style: TextStyle(
                  fontSize: 9.sp,
                  color: _DS.textSecondary,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.5)),
        ],
      ),
    );
  }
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
            width: 8.w,
            height: 8.w,
            decoration: BoxDecoration(
                color: _DS.teal.withOpacity(0.12), shape: BoxShape.circle),
            child: Icon(Icons.receipt_long_rounded, color: _DS.teal, size: 4.w),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Text(
              'View the details of this bill. Make a payment or check the current status here.',
              style: TextStyle(
                  fontSize: 10.5.sp,
                  color: _DS.teal,
                  height: 1.5,
                  fontWeight: FontWeight.w500),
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
        Container(
            width: 3,
            height: 14,
            decoration: BoxDecoration(
                color: _DS.teal, borderRadius: BorderRadius.circular(2))),
        SizedBox(width: 2.w),
        Text(label,
            style: TextStyle(
                fontSize: 9.5.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
                color: _DS.textSecondary)),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  final String title;
  final int displayAmount;
  final Color statusColor;
  final String statusLabel;
  final IconData statusIcon;
  final NumberFormat currencyFormat;

  const _HeroCard({
    required this.title,
    required this.displayAmount,
    required this.statusColor,
    required this.statusLabel,
    required this.statusIcon,
    required this.currencyFormat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [statusColor, statusColor.withOpacity(0.75)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: statusColor.withOpacity(0.35),
              blurRadius: 24,
              offset: const Offset(0, 8))
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            bottom: -20,
            child: Icon(Icons.receipt_long_rounded,
                size: 35.w, color: Colors.white.withOpacity(0.05)),
          ),
          Padding(
            padding: EdgeInsets.all(5.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title + status pill
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w800,
                            height: 1.3),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 3.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 2.5.w, vertical: 0.5.h),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(30),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.25)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, color: Colors.white, size: 3.5.w),
                          SizedBox(width: 1.5.w),
                          Text(statusLabel,
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3)),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 3.h),
                Text('Total Amount',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 9.sp,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5)),
                SizedBox(height: 0.5.h),
                Text(
                  currencyFormat.format(displayAmount),
                  style: TextStyle(
                      fontSize: 26.sp,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.0,
                      letterSpacing: -0.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  final OneTimeBill currentBill;
  final int unitMultiplier;
  final bool isExpired;
  final DateFormat dateFormat;

  const _DetailsCard({
    required this.currentBill,
    required this.unitMultiplier,
    required this.isExpired,
    required this.dateFormat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _DS.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _DS.border),
        boxShadow: _DS.subtleShadow,
      ),
      child: Column(
        children: [
          if (currentBill.description != null &&
              currentBill.description!.isNotEmpty) ...[
            _DetailRow(
                label: 'Description',
                value: currentBill.description!,
                icon: Icons.notes_rounded,
                isLongText: true),
            _Divider(),
          ],
          if (unitMultiplier > 1) ...[
            _DetailRow(
                label: 'Active Unit Size',
                value: '$unitMultiplier Residents',
                icon: Icons.group_outlined),
            _Divider(),
          ],
          _DetailRow(
              label: 'Date Created',
              value: dateFormat.format(currentBill.createdAt),
              icon: Icons.calendar_today_rounded),
          if (currentBill.expiryDate != null) ...[
            _Divider(),
            _DetailRow(
              label: 'Due Date',
              value: dateFormat.format(currentBill.expiryDate!),
              icon: Icons.event_available_rounded,
              valueColor: isExpired ? _DS.statusError : null,
            ),
          ],
          if (currentBill.gracePeriodDays != null) ...[
            _Divider(),
            _DetailRow(
                label: 'Grace Period',
                value: '${currentBill.gracePeriodDays} Days',
                icon: Icons.hourglass_empty_rounded),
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
  final Color? valueColor;
  final bool isLongText;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
    this.isLongText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.8.h),
      child: Row(
        crossAxisAlignment:
            isLongText ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Container(
            width: 9.w,
            height: 9.w,
            decoration: BoxDecoration(
                color: _DS.tealLight, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 4.w, color: _DS.teal),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 9.sp,
                        color: _DS.textMuted,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5)),
                SizedBox(height: 0.3.h),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w700,
                    color: valueColor ?? _DS.textPrimary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(left: 16.w),
        child: Divider(height: 1, thickness: 1, color: _DS.border),
      );
}

class _BottomAction extends StatelessWidget {
  final bool isPaid;
  final bool isExpired;
  final int displayAmount;
  final Color statusColor;
  final NumberFormat currencyFormat;
  final OneTimeBill currentBill;
  final int unitMultiplier;
  final BuildContext context;

  const _BottomAction({
    required this.isPaid,
    required this.isExpired,
    required this.displayAmount,
    required this.statusColor,
    required this.currencyFormat,
    required this.currentBill,
    required this.unitMultiplier,
    required this.context,
  });

  @override
  Widget build(BuildContext ctx) {
    return Container(
      padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 4.h),
      decoration: BoxDecoration(
        color: _DS.surface,
        border: Border(top: BorderSide(color: _DS.border)),
        boxShadow: [
          BoxShadow(
              color: _DS.navy.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, -4))
        ],
      ),
      child: isPaid
          ? Container(
              width: double.infinity,
              height: 6.5.h,
              decoration: BoxDecoration(
                color: _DS.statusPaid.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _DS.statusPaid.withOpacity(0.25)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_rounded,
                      color: _DS.statusPaid, size: 5.w),
                  SizedBox(width: 2.w),
                  Text('Payment Complete',
                      style: TextStyle(
                          color: _DS.statusPaid,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.sp)),
                ],
              ),
            )
          : SizedBox(
              width: double.infinity,
              height: 6.5.h,
              child: ElevatedButton(
                onPressed: (!isPaid && !isExpired)
                    ? () => showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: _DS.surface,
                          shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(20))),
                          builder: (_) => OptionalBillPaymentSheet(
                              bill: currentBill,
                              unitMultiplier: unitMultiplier),
                        )
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isExpired ? _DS.textMuted : statusColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _DS.border,
                  disabledForegroundColor: _DS.textMuted,
                  elevation: isExpired ? 0 : 6,
                  shadowColor: statusColor.withOpacity(0.35),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  isExpired
                      ? 'Bill Expired'
                      : 'Pay ${currencyFormat.format(displayAmount)}',
                  style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3), 
                ),
              ),
            ),
    );
  }
}
