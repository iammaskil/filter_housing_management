import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:sizer/sizer.dart';

class SectionLabel extends StatelessWidget {
  final String title;
  final int? badgeCount;

  const SectionLabel({super.key, required this.title, this.badgeCount});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 0.6.w,
          height: 1.2.h,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        SizedBox(width: 2.w),
        Text(
          title.toUpperCase(),
          style: TextStyle(
            fontSize: 8.5.rf,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),
        if (badgeCount != null && badgeCount! > 0) ...[
          SizedBox(width: 2.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.3.h),
            decoration: BoxDecoration(
              color: AppColors.amber,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              badgeCount.toString(),
              style: TextStyle(
                color: Colors.white,
                fontSize: 9.rf,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
