import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';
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
      margin: margin,
      padding:
          padding ?? EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.2.h),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.tealLight,
        borderRadius: BorderRadius.circular(borderRadius ?? 12),
        border:
            Border.all(color: (iconColor ?? AppColors.teal).withOpacity(0.25)),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 5.w, color: iconColor ?? AppColors.teal),
            SizedBox(width: 2.5.w),
          ],
          if (icon == null) ...[
            Icon(Icons.info_outline_rounded,
                size: 5.w, color: iconColor ?? AppColors.teal),
            SizedBox(width: 2.5.w),
          ],
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                  fontSize: 10.rf,
                  color: textColor ?? AppColors.teal,
                  fontWeight: FontWeight.w500,
                  height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
