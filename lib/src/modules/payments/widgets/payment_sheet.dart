// ── payment_sheet_widgets.dart ──────────────────────────────────────────────
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:flutter/material.dart';

// Single source of truth for all shared sub-widgets used across:
//   • dues_payment_card.dart
//   • rent_payment_card.dart
//   • optional_bill_payment_sheet.dart
// Import this file in each of the above; delete the private copies.

// ── Headers ──────────────────────────────────────────────────────────────────

class PaymentSheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback onClose;
  final int? currentStep;
  final int? totalSteps;

  const PaymentSheetHeader({
    super.key,
    required this.title,
    this.subtitle,
    required this.onClose,
    this.currentStep,
    this.totalSteps,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 19.rf,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              if (subtitle != null || (currentStep != null && totalSteps != null)) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 11.5.rf,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    if (currentStep != null && totalSteps != null) ...[
                      if (subtitle != null) const SizedBox(width: 8),
                      _StepDots(current: currentStep!, total: totalSteps!),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: onClose,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(
              Icons.close_rounded,
              size: 17,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _StepDots extends StatelessWidget {
  final int current;
  final int total;
  const _StepDots({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(total, (i) {
        final active = i == (current - 1);
        return Container(
          margin: const EdgeInsets.only(right: 4),
          width: active ? 14 : 5,
          height: 5,
          decoration: BoxDecoration(
            color: active ? AppColors.teal : AppColors.border,
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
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
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 17.rf,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// ── Drag handle ──────────────────────────────────────────────────────────────

class PaymentDragHandle extends StatelessWidget {
  const PaymentDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        margin: const EdgeInsets.only(bottom: 18),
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: value,
          icon: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.teal),
          isExpanded: true,
          borderRadius: BorderRadius.circular(14),
          items: [1, 2, 3, 4, 6, 8, 12, 18, 24, 36].map((m) {
            return DropdownMenuItem<int>(
              value: m,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.tealLight,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.calendar_month_rounded,
                      size: 14,
                      color: AppColors.teal,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      getDurationLabel(m),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        fontSize: 13.5.rf,
                      ),
                      overflow: TextOverflow.ellipsis,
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

// ── Info box ─────────────────────────────────────────────────────────────────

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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: AppColors.accent, width: 3)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.info_outline_rounded, size: 15, color: AppColors.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5.rf,
                    color: AppColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13.rf,
                    color: AppColors.accent,
                    fontWeight: FontWeight.w800,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Receipt card (left-accent style) ────────────────────────────────────────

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
      decoration: BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: AppColors.teal),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 18, 18),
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
                                style: TextStyle(
                                  fontSize: 12.5.rf,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  r.value,
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 12.5.rf,
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          if (!isLast || showTotal)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Divider(height: 1, thickness: 1, color: AppColors.border),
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
                            style: TextStyle(
                              fontSize: 14.rf,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              totalValue!,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 17.rf,
                                fontWeight: FontWeight.w900,
                                color: AppColors.teal,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Error banner (left-accent style) ────────────────────────────────────────

class PaymentErrorBanner extends StatelessWidget {
  final String message;

  const PaymentErrorBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.statusErrorLight,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: AppColors.statusError, width: 3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_rounded, size: 17, color: AppColors.statusError),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: AppColors.statusError,
                fontSize: 12.rf,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Primary button (no elevation) ───────────────────────────────────────────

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
    return AppButton.solid(
      text: label,
      height: 54,
      icon: trailingIcon != null ? Icon(trailingIcon, size: 18) : null,
      onPressed: onPressed,
    );
  }
}

// ── Processing step ──────────────────────────────────────────────────────────

class PaymentProcessingStep extends StatelessWidget {
  const PaymentProcessingStep({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 68,
                height: 68,
                child: CircularProgressIndicator(
                  color: AppColors.teal.withValues(alpha: 0.15),
                  strokeWidth: 3,
                ),
              ),
              SizedBox(
                width: 68,
                height: 68,
                child: CircularProgressIndicator(
                  color: AppColors.teal,
                  strokeWidth: 3,
                  strokeCap: StrokeCap.round,
                ),
              ),
              Icon(Icons.lock_outline_rounded, color: AppColors.teal, size: 20),
            ],
          ),
          const SizedBox(height: 26),
          Text(
            'Verifying Payment…',
            style: TextStyle(
              fontSize: 16.rf,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Please do not close this screen',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5.rf, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ── Success step ─────────────────────────────────────────────────────────────

class PaymentSuccessStep extends StatelessWidget {
  const PaymentSuccessStep({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: AppColors.statusSuccess.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_rounded, size: 38, color: AppColors.statusSuccess),
          ),
          const SizedBox(height: 20),
          Text(
            'Payment Successful!',
            style: TextStyle(
              fontSize: 18.rf,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Opening your receipt…',
            style: TextStyle(fontSize: 12.5.rf, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ── Safe date helper (unchanged) ─────────────────────────────────────────────

DateTime addMonthsSafe(DateTime base, int months) {
  final targetMonth = base.month + months;
  final year = base.year + (targetMonth - 1) ~/ 12;
  final month = ((targetMonth - 1) % 12) + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  final day = base.day.clamp(1, lastDay);
  return DateTime(year, month, day);
}