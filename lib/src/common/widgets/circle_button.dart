import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

class CircleBackButton extends StatelessWidget {
  final VoidCallback onTap;
  const CircleBackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 9.w,
        height: 9.w,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border),
          boxShadow: AppColors.subtleShadow,
        ),
        child: Icon(Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary, size: 4.w),
      ),
    );
  }
}