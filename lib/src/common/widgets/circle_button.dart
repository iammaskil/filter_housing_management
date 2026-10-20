import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

class CircleBackButton extends StatelessWidget {
  final VoidCallback onTap;
  const CircleBackButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final size = 9.w.clamp(38.0, 42.0).toDouble();
    final iconSize = 4.w.clamp(16.0, 18.0).toDouble();

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Center(
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary,
              size: iconSize,
            ),
          ),
        ),
      ),
    );
  }
}
