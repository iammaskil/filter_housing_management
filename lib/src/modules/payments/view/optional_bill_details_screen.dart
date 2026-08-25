import 'dart:async';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/live_countdown_badge.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/optional_bill_payment_sheet.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
// [MY UNIT FEATURE COMMENTED OUT]
// import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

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
    const int unitMultiplier = 1;

    final displayAmount = currentBill.amount * unitMultiplier;

    // ── Status resolution ─────────────────────────────────
    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    if (isPaid) {
      statusColor = AppColors.statusPaid;
      statusLabel = 'Paid';
      statusIcon  = Icons.check_circle_rounded;
    } else if (isExpired) {
      statusColor = AppColors.textMuted;
      statusLabel = 'Expired';
      statusIcon  = Icons.event_busy_rounded;
    } else if (userId != null) {
      final billStatus = computeBillStatus(currentBill, userId);
      switch (billStatus) {
        case PaymentStatusType.active:
          statusColor = AppColors.teal;
          statusLabel = 'Active';
          statusIcon  = Icons.verified_user_rounded;
          break;
        case PaymentStatusType.suspended:
          statusColor = AppColors.textMuted;
          statusLabel = 'Suspended';
          statusIcon  = Icons.gpp_bad_rounded;
          break;
        case PaymentStatusType.grace:
          statusColor = AppColors.statusGrace;
          statusLabel = 'Grace Period';
          statusIcon  = Icons.timer_rounded;
          break;
        case PaymentStatusType.restricted:
          statusColor = AppColors.statusError;
          statusLabel = 'Restricted';
          statusIcon  = Icons.gpp_bad_rounded;
          break;
      }
    } else {
      statusColor = AppColors.textMuted;
      statusLabel = 'Unknown';
      statusIcon  = Icons.help_outline_rounded;
    }

    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat     = DateFormat('MMM d, yyyy');

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(title: 'BILL DETAILS', subtitle: 'Optional Bills'),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Expiry Countdown Banner ─────────────
                  if (currentBill.isAccessCard && currentBill.expiryDate != null && !isPaid) ...[
                    _BillDetailExpiryCountdown(expiresAt: currentBill.expiryDate!),
                    SizedBox(height: 2.h),
                  ] else if (!isPaid && userId != null && computeBillStatus(currentBill, userId) == PaymentStatusType.grace) ...[
                    Builder(
                      builder: (context) {
                        final baseDate = currentBill.dueDate ?? currentBill.createdAt;
                        final graceEndDate = baseDate.add(Duration(days: currentBill.gracePeriodDays ?? 0));
                        final daysLeft = graceEndDate.difference(DateTime.now()).inDays;
                        if (daysLeft == 0) {
                          return Padding(
                            padding: EdgeInsets.only(bottom: 2.h),
                            child: LiveCountdownBadge(
                              targetDate: graceEndDate,
                              badgeColor: AppColors.statusGrace,
                              backgroundColor: AppColors.statusGrace.withValues(alpha: 0.1),
                              prefix: 'Grace Period Ends in ',
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      }
                    ),
                  ],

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
                  SectionLabel(title: 'DETAILS'),
                  SizedBox(height: 1.5.h),
                  _DetailsCard(
                    currentBill: currentBill,
                    unitMultiplier: unitMultiplier,
                    isExpired: isExpired,
                    dateFormat: dateFormat,
                  ),

                  SizedBox(height: 12.h),
                ],
              ),
            ),
          ),

          // ── Sticky Bottom Action ─────────────────────────
          // ✅ Fixed: context comes from build(), not a constructor param.
          _BottomAction(
            isPaid: isPaid,
            isExpired: isExpired,
            displayAmount: displayAmount,
            statusColor: statusColor,
            currencyFormat: currencyFormat,
            currentBill: currentBill,
            unitMultiplier: unitMultiplier,
          ),
        ],
      ),
    );
  }
}

// ── Subwidgets ─────────────────────────────────────────────────────────────────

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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15.rf,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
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
                        border: Border.all(
                            color: Colors.white.withOpacity(0.25)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon,
                              color: Colors.white, size: 3.5.w),
                          SizedBox(width: 1.5.w),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.rf,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 3.h),
                Text(
                  'Total Amount',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 10.rf,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 0.5.h),
                Text(
                  currencyFormat.format(displayAmount),
                  style: TextStyle(
                    fontSize: 28.rf,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.0,
                    letterSpacing: -0.5,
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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          if (currentBill.description != null &&
              currentBill.description!.isNotEmpty) ...[
            _DetailRow(
              label: 'Description',
              value: currentBill.description!,
              icon: Icons.notes_rounded,
              isLongText: true,
            ),
            _Divider(),
          ],
          if (unitMultiplier > 1) ...[
            _DetailRow(
              label: 'Active Unit Size',
              value: '$unitMultiplier Residents',
              icon: Icons.group_outlined,
            ),
            _Divider(),
          ],
          _DetailRow(
            label: 'Date Created',
            value: dateFormat.format(currentBill.createdAt),
            icon: Icons.calendar_today_rounded,
          ),
          if (currentBill.expiryDate != null) ...[
            _Divider(),
            _DetailRow(
              label: 'Due Date',
              value: dateFormat.format(currentBill.expiryDate!),
              icon: Icons.event_available_rounded,
              valueColor: isExpired ? AppColors.statusError : null,
            ),
          ],
          if (currentBill.gracePeriodDays != null) ...[
            _Divider(),
            _DetailRow(
              label: 'Grace Period',
              value: '${currentBill.gracePeriodDays} Days',
              icon: Icons.hourglass_empty_rounded,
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
              color: AppColors.tealLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 4.w, color: AppColors.teal),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.rf,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 0.3.h),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 11.rf,
                    fontWeight: FontWeight.w700,
                    color: valueColor ?? AppColors.textPrimary,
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
        child: Divider(height: 1, thickness: 1, color: AppColors.border),
      );
}

// ── Bottom action ──────────────────────────────────────────────────────────────
//
// ✅ Fixed: `context` parameter removed from constructor.
// BuildContext is now taken from build(BuildContext context) — the correct
// Flutter pattern. Storing a parent BuildContext in a field can cause stale
// context crashes when the widget tree changes.

class _BottomAction extends StatelessWidget {
  final bool isPaid;
  final bool isExpired;
  final int displayAmount;
  final Color statusColor;
  final NumberFormat currencyFormat;
  final OneTimeBill currentBill;
  final int unitMultiplier;

  const _BottomAction({
    required this.isPaid,
    required this.isExpired,
    required this.displayAmount,
    required this.statusColor,
    required this.currencyFormat,
    required this.currentBill,
    required this.unitMultiplier,
  });

  @override
  Widget build(BuildContext context) {
    // ✅ `context` is from build() — always fresh, never stale.
    return Container(
      padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 4.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: isPaid
          ? Container(
              width: double.infinity,
              height: 6.5.h,
              decoration: BoxDecoration(
                color: AppColors.statusPaid.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: AppColors.statusPaid.withOpacity(0.25)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_rounded,
                      color: AppColors.statusPaid, size: 5.w),
                  SizedBox(width: 2.w),
                  Text(
                    'Payment Complete',
                    style: TextStyle(
                      color: AppColors.statusPaid,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.rf,
                    ),
                  ),
                ],
              ),
            )
          : AppButton.solid(
              text: isExpired
                  ? 'Bill Expired'
                  : 'Pay ${currencyFormat.format(displayAmount)}',
              backgroundColor: isExpired ? AppColors.textMuted : statusColor,
              onPressed: (!isPaid && !isExpired)
                  ? () => showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: AppColors.surface,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(
                              top: Radius.circular(20)),
                        ),
                        builder: (_) => OptionalBillPaymentSheet(
                          bill: currentBill,
                          unitMultiplier: unitMultiplier,
                        ),
                      )
                  : null,
            ),
    );
  }
}

class _BillDetailExpiryCountdown extends StatefulWidget {
  final DateTime expiresAt;

  const _BillDetailExpiryCountdown({required this.expiresAt});

  @override
  State<_BillDetailExpiryCountdown> createState() =>
      _BillDetailExpiryCountdownState();
}

class _BillDetailExpiryCountdownState
    extends State<_BillDetailExpiryCountdown> {
  late Timer _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final diff = widget.expiresAt.difference(DateTime.now());
    if (mounted) {
      setState(() => _remaining = diff.isNegative ? Duration.zero : diff);
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isUrgent = _remaining.inMinutes < 30;
    final isExpired = _remaining == Duration.zero &&
        widget.expiresAt.isBefore(DateTime.now());

    final hours = _remaining.inHours;
    final minutes =
        _remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds =
        _remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    final label = isExpired
        ? 'Payment Window Expired'
        : hours > 0
            ? '${hours}h ${minutes}m ${seconds}s'
            : '${minutes}m ${seconds}s';

    final color = isExpired
        ? AppColors.statusError
        : isUrgent
            ? AppColors.amber
            : AppColors.primary;
    final bgColor = isExpired
        ? AppColors.statusErrorLight
        : isUrgent
            ? AppColors.amberLight
            : AppColors.primaryLight;
    final borderColor = color.withOpacity(0.3);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(
            isExpired ? Icons.error_outline_rounded : Icons.timer_outlined,
            color: color,
            size: 5.w,
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isExpired
                      ? 'Payment window closed'
                      : 'Payment Window Closing In',
                  style: TextStyle(
                    fontSize: 9.rf,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                SizedBox(height: 0.2.h),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.rf,
                    fontWeight: FontWeight.w800,
                    color: color,
                    letterSpacing: 0.5,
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