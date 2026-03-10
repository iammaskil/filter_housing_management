import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:sizer/sizer.dart';

class ScreenNote extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? iconColor;
  final Color? textColor;
  final double? borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  const ScreenNote({
    super.key,
    required this.text,
    this.icon,
    this.backgroundColor,
    this.iconColor,
    this.textColor,
    this.borderRadius,
    this.padding,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin ?? EdgeInsets.symmetric(horizontal: 0, vertical: 0),
      padding: padding ?? EdgeInsets.all(3.5.w),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.primaryLight,
        borderRadius: BorderRadius.circular(borderRadius ?? 14),
        border: Border.all(
            color: (iconColor ?? AppColors.primary).withOpacity(0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8.w,
            height: 8.w,
            decoration: BoxDecoration(
              color: (iconColor ?? AppColors.primary).withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon ?? Icons.info_outline,
              color: iconColor ?? AppColors.primary,
              size: 4.w,
            ),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 2),
              child: Text(
                text,
                style: AppTextStyles.hintText.copyWith(
                  color: textColor ?? AppColors.primary,
                  fontWeight: FontWeight.w500,
                  fontSize: 10.5.sp,
                  height: 1.5,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
