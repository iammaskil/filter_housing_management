import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/material.dart';

// ── payment_sheet_widgets.dart ─────────────────────────────────────────────────
//
// Single source of truth for all shared sub-widgets used across:
//   • dues_payment_card.dart
//   • rent_payment_card.dart
//   • optional_bill_payment_sheet.dart
//
// Import this file in each of the above; delete the private copies.

// ── Headers ────────────────────────────────────────────────────────────────────

class PaymentSheetHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onClose;

   const PaymentSheetHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style:  TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary, // ignore: deprecated_member_use
                letterSpacing: -0.5,
              ),
            ),
            Text(
              subtitle,
              style:  TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        GestureDetector(
          onTap: onClose,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child:  Icon(
              Icons.close_rounded,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class PaymentBackHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const PaymentBackHeader({
    super.key,
    required this.title,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onBack,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child:  Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ),
         SizedBox(width: 12),
        Text(
          title,
          style:  TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

// ── Drag handle ────────────────────────────────────────────────────────────────

class PaymentDragHandle extends StatelessWidget {
  const PaymentDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        margin:  EdgeInsets.only(bottom: 18),
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

// ── Duration dropdown ──────────────────────────────────────────────────────────

class PaymentDurationDropdown extends StatelessWidget {
  final int value;
  final String Function(int) getDurationLabel;
  final ValueChanged<int> onChanged;

  const PaymentDurationDropdown({
    super.key,
    required this.value,
    required this.getDurationLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:  EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: value,
          icon:  Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.teal,
          ),
          isExpanded: true,
          borderRadius: BorderRadius.circular(14),
          items: [1, 2, 3, 4, 6, 8, 12, 18, 24, 36].map((m) {
            return DropdownMenuItem<int>(
              value: m,
              child: Row(
                children: [
                  Container(
                    padding:  EdgeInsets.all(6),
                    decoration:  BoxDecoration(
                      color: AppColors.tealLight,
                      shape: BoxShape.circle,
                    ),
                    child:  Icon(
                      Icons.calendar_month_rounded,
                      size: 14,
                      color: AppColors.teal,
                    ),
                  ),
                   SizedBox(width: 12),
                  Text(
                    getDurationLabel(m),
                    style:  TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

// ── Info box ───────────────────────────────────────────────────────────────────

class PaymentInfoBox extends StatelessWidget {
  final String label;
  final String value;

  const PaymentInfoBox({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:  EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accent.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child:  Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: AppColors.accent,
            ),
          ),
           SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style:  TextStyle(
                  fontSize: 11,
                  color: AppColors.accent,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                value,
                style:  TextStyle(
                  fontSize: 13,
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Receipt card ───────────────────────────────────────────────────────────────

class PaymentReceiptRowData {
  final String label;
  final String value;

   PaymentReceiptRowData(this.label, this.value);
}

class PaymentReceiptCard extends StatelessWidget {
  final List<PaymentReceiptRowData> rows;
  final bool showTotal;
  final String? totalLabel;
  final String? totalValue;

   const PaymentReceiptCard({
    super.key,
    required this.rows,
    this.showTotal = true,
    this.totalLabel,
    this.totalValue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:  EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          ...rows.map((r) {
            final isLast = r == rows.last;
            return Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      r.label,
                      style:  TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      r.value,
                      style:  TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                if (!isLast || showTotal)
                   Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.border,
                    ),
                  ),
              ],
            );
          }),
          if (showTotal && totalLabel != null && totalValue != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  totalLabel!,
                  style:  TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  totalValue!,
                  style:  TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppColors.teal,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ── Error banner ───────────────────────────────────────────────────────────────

class PaymentErrorBanner extends StatelessWidget {
  final String message;

 const  PaymentErrorBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:  EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.statusErrorLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.statusError.withOpacity(0.2)),
      ),
      child: Row(
        children: [
           Icon(Icons.error_rounded, size: 18, color: AppColors.statusError),
           SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: AppColors.statusError,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Primary button ─────────────────────────────────────────────────────────────

class PaymentSheetButton extends StatelessWidget {
  final String label;
  final IconData? trailingIcon;
  final VoidCallback onPressed;

   const PaymentSheetButton({
    super.key,
    required this.label,
    this.trailingIcon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.teal,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style:  TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            if (trailingIcon != null) ...[
               SizedBox(width: 8),
              Icon(trailingIcon, size: 18),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Processing step ────────────────────────────────────────────────────────────
//
// Copy: updated to reflect WebView flow — no device verification prompt.

class PaymentProcessingStep extends StatelessWidget {
   const PaymentProcessingStep({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 280,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: CircularProgressIndicator(
                  color: AppColors.teal.withOpacity(0.15),
                  strokeWidth: 3,
                ),
              ),
              SizedBox(
                width: 72,
                height: 72,
                child: CircularProgressIndicator(
                  color: AppColors.teal,
                  strokeWidth: 3,
                  strokeCap: StrokeCap.round,
                ),
              ),
              Icon(
                Icons.lock_outline_rounded,
                color: AppColors.teal,
                size: 22,
              ),
            ],
          ),
           SizedBox(height: 28),
          Text(
            'Verifying Payment…',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
           SizedBox(height: 6),
          Text(
            'Please do not close this screen',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ── Success step ───────────────────────────────────────────────────────────────

class PaymentSuccessStep extends StatelessWidget {
   const PaymentSuccessStep({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 280,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.statusSuccess.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child:  Icon(
              Icons.check_rounded,
              size: 40,
              color: AppColors.statusSuccess,
            ),
          ),
           SizedBox(height: 20),
           Text(
            'Payment Successful!',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
           SizedBox(height: 6),
           Text(
            'Opening your receipt…',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ── Safe date helper ───────────────────────────────────────────────────────────
//
// Dart's DateTime silently overflows days when a month has fewer days than
// the source day (e.g. Jan 31 + 1 month → Mar 3 instead of Feb 28).
// This helper clamps the day to the last valid day of the target month.

DateTime addMonthsSafe(DateTime base, int months) {
  final targetMonth = base.month + months;
  final year  = base.year + (targetMonth - 1) ~/ 12;
  final month = ((targetMonth - 1) % 12) + 1;

  // Last day of target month
  final lastDay = DateTime(year, month + 1, 0).day;
  final day     = base.day.clamp(1, lastDay);

  return DateTime(year, month, day);
}