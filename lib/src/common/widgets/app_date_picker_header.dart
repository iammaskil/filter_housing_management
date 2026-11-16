import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as utils;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Reusable global DatePicker Header widget used across tabs and screens
class AppDatePickerHeader extends StatelessWidget {
  final DateTime? selectedDate;
  final ValueChanged<DateTime?> onDateChanged;
  final String allLabel;
  final String showAllText;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  const AppDatePickerHeader({
    super.key,
    required this.selectedDate,
    required this.onDateChanged,
    this.allLabel = 'All History',
    this.showAllText = 'Show All',
    this.firstDate,
    this.lastDate,
    this.trailing,
    this.padding,
  });

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: firstDate ?? DateTime(2023),
      lastDate: lastDate ?? DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.teal,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      onDateChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateText = selectedDate == null
        ? allLabel
        : DateFormat('MMM d, yyyy').format(selectedDate!);
    final isToday = selectedDate != null &&
        utils.isSameDay(selectedDate!, DateTime.now());

    return Container(
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      color: AppColors.bgBase,
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _pickDate(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded,
                        size: 16, color: AppColors.teal),
                    const SizedBox(width: 12),
                    Text(
                      isToday ? 'Today' : dateText,
                      style: AppTextStyles.titleRegular.copyWith(
                        fontSize: 10.5.rf,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.keyboard_arrow_down_rounded,
                        size: 20, color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
          ),
          if (selectedDate != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => onDateChanged(null),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  showAllText,
                  style: AppTextStyles.titleRegular.copyWith(color: AppColors.teal),
                ),
              ),
            ),
          ],
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}
