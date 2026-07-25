import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as Utils;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

/// Reusable global DatePicker Header widget used across tabs and screens
class AppDatePickerHeader extends StatelessWidget {
  final DateTime? selectedDate;
  final ValueChanged<DateTime?> onDateChanged;
  final String allLabel;
  final String showAllText;
  final DateTime? firstDate;
  final DateTime? lastDate;

  const AppDatePickerHeader({
    super.key,
    required this.selectedDate,
    required this.onDateChanged,
    this.allLabel = 'All History',
    this.showAllText = 'Show All',
    this.firstDate,
    this.lastDate,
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
        Utils.isSameDay(selectedDate!, DateTime.now());

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.2.h),
      color: AppColors.bgBase,
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _pickDate(context),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.2.h),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded,
                        size: 4.w, color: AppColors.teal),
                    SizedBox(width: 3.w),
                    Text(
                      isToday ? 'Today' : dateText,
                      style: AppTextStyles.cardTitle.copyWith(
                        fontSize: 10.5.rf,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.keyboard_arrow_down_rounded,
                        size: 5.w, color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
          ),
          if (selectedDate != null) ...[
            SizedBox(width: 2.w),
            GestureDetector(
              onTap: () => onDateChanged(null),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.2.h),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  showAllText,
                  style: TextStyle(
                    fontSize: 10.rf,
                    color: AppColors.teal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
