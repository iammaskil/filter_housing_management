import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/material.dart';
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
          width: 3,
          height: 14,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        SizedBox(width: 2.w),
        Text(
          title.toUpperCase(),
          style: TextStyle(
            color: const Color(0xFF8A9BB0),
            fontSize: 12.5.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        if (badgeCount != null && badgeCount! > 0) ...[
          SizedBox(width: 2.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.3.h),
            decoration: BoxDecoration(
              color: Colors.amber,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              badgeCount.toString(),
              style: TextStyle(
                color: Colors.white,
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

