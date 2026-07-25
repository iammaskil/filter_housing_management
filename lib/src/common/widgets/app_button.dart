import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';

enum AppButtonVariant { solid, outline }

class AppButton extends StatelessWidget {
  final String? text;
  final Widget? child;
  final VoidCallback? onPressed;
  final bool isLoading;
  final AppButtonVariant variant;
  final Widget? icon;
  final Color? backgroundColor;
  final Color? textColor;
  final Color? borderColor;
  final double borderRadius;
  final double height;
  final double? width;
  final double? fontSize;
  final FontWeight? fontWeight;

  const AppButton({
    super.key,
    this.text,
    this.child,
    this.onPressed,
    this.isLoading = false,
    this.variant = AppButtonVariant.solid,
    this.icon,
    this.backgroundColor,
    this.textColor,
    this.borderColor,
    this.borderRadius = 12.0,
    this.height = 48.0,
    this.width = double.infinity,
    this.fontSize,
    this.fontWeight,
  }) : assert(text != null || child != null, 'Either text or child must be provided.');

  const factory AppButton.solid({
    Key? key,
    String? text,
    Widget? child,
    VoidCallback? onPressed,
    bool isLoading,
    Widget? icon,
    Color? backgroundColor,
    Color? textColor,
    double borderRadius,
    double height,
    double? width,
    double? fontSize,
    FontWeight? fontWeight,
  }) = _SolidAppButton;

  const factory AppButton.outline({
    Key? key,
    String? text,
    Widget? child,
    VoidCallback? onPressed,
    bool isLoading,
    Widget? icon,
    Color? backgroundColor,
    Color? textColor,
    Color? borderColor,
    double borderRadius,
    double height,
    double? width,
    double? fontSize,
    FontWeight? fontWeight,
  }) = _OutlineAppButton;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null && !isLoading;
    final isOutline = variant == AppButtonVariant.outline;

    final defaultBg = isOutline
        ? (backgroundColor ?? Colors.transparent)
        : (backgroundColor ?? AppColors.primary);
    final defaultText = isOutline
        ? (textColor ?? AppColors.primary)
        : (textColor ?? Colors.white);
    final defaultBorder = isOutline
        ? (borderColor ?? AppColors.primary)
        : (borderColor ?? Colors.transparent);

    final effectiveStyle = ButtonStyle(
      elevation: MaterialStateProperty.all(0),
      shadowColor: MaterialStateProperty.all(Colors.transparent),
      backgroundColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.disabled)) {
          return defaultBg.withOpacity(0.5);
        }
        return defaultBg;
      }),
      foregroundColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.disabled)) {
          return defaultText.withOpacity(0.5);
        }
        return defaultText;
      }),
      side: MaterialStateProperty.all(
        isOutline ? BorderSide(color: defaultBorder, width: 1.5) : BorderSide.none,
      ),
      shape: MaterialStateProperty.all(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
      padding: MaterialStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );

    Widget content;
    if (isLoading) {
      content = SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          valueColor: AlwaysStoppedAnimation<Color>(defaultText),
        ),
      );
    } else {
      final labelWidget = child ??
          Text(
            text ?? '',
            style: TextStyle(
              fontSize: fontSize ?? 12.rf,
              fontWeight: fontWeight ?? FontWeight.w700,
              letterSpacing: 0.2,
            ),
          );

      if (icon != null) {
        content = Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon!,
            const SizedBox(width: 8),
            labelWidget,
          ],
        );
      } else {
        content = labelWidget;
      }
    }

    final buttonWidget = ElevatedButton(
      onPressed: isEnabled ? onPressed : null,
      style: effectiveStyle,
      child: content,
    );

    if (width != null) {
      return SizedBox(
        width: width,
        height: height,
        child: buttonWidget,
      );
    }

    return SizedBox(
      height: height,
      child: buttonWidget,
    );
  }
}

class _SolidAppButton extends AppButton {
  const _SolidAppButton({
    super.key,
    super.text,
    super.child,
    super.onPressed,
    super.isLoading = false,
    super.icon,
    super.backgroundColor,
    super.textColor,
    super.borderRadius = 12.0,
    super.height = 48.0,
    super.width = double.infinity,
    super.fontSize,
    super.fontWeight,
  }) : super(variant: AppButtonVariant.solid);
}

class _OutlineAppButton extends AppButton {
  const _OutlineAppButton({
    super.key,
    super.text,
    super.child,
    super.onPressed,
    super.isLoading = false,
    super.icon,
    super.backgroundColor,
    super.textColor,
    super.borderColor,
    super.borderRadius = 12.0,
    super.height = 48.0,
    super.width = double.infinity,
    super.fontSize,
    super.fontWeight,
  }) : super(variant: AppButtonVariant.outline);
}
