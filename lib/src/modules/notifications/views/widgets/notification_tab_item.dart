import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

class NotificationTabItem extends StatelessWidget {
  final String title;
  final VoidCallback onPressed;
  final bool active;

  const NotificationTabItem(
      {super.key,
      required this.onPressed,
      required this.active,
      required this.title});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          margin: EdgeInsets.only(left: 1.5.w, right: 1.5.w),
          height: 3.5.h,
          decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(4)),
          child: Center(
            child: Text(
              title,
              style: AppTextStyles.cardTitle.copyWith(
                // fontSize: 9.sp,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                color: !active ? Colors.grey.shade500 : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
