import 'package:flutter/material.dart';

import '../theme/text_style.dart';

class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color? backgroundColor;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry padding;
  final double? fontSize;
  final FontWeight? fontWeight;
  final double borderRadius;
  final VoidCallback? onTap;

  const StatusChip({
    super.key,
    required this.label,
    this.color = const Color(0xFFEF4444),
    this.backgroundColor,
    this.margin,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.borderRadius = 5,
    this.fontSize,
    this.fontWeight,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBg = backgroundColor ?? color.withValues(alpha: 0.1);
    final chip = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Text(
        label,
        style: AppTextStyles.subtitleRegular.copyWith(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      ),
    );

    if (onTap == null) return chip;

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: chip,
      ),
    );
  }
}
