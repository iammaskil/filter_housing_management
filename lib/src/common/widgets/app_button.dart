import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

enum AppButtonVariant { solid, outline, text }

class AppButton extends StatelessWidget {
  final String? text;
  final Widget? child;
  final VoidCallback? onPressed;
  final bool isLoading;
  final AppButtonVariant variant;
  final Widget? icon;
  final bool iconAtEnd;
  final bool? isDisabled;
  final Color? backgroundColor;
  final Color? disabledBackgroundColor;
  final Color? textColor;
  final Color? borderColor;
  final double borderRadius;
  final double height;
  final double? width;
  final EdgeInsetsGeometry? padding;
  final ButtonStyle? style;
  final double? fontSize;
  final FontWeight? fontWeight;
  final int? maxLines;
  final TextOverflow? overflow;

  const AppButton({
    super.key,
    this.text,
    this.child,
    this.onPressed,
    this.isLoading = false,
    this.variant = AppButtonVariant.solid,
    this.icon,
    this.iconAtEnd = false,
    this.backgroundColor,
    this.isDisabled,
    this.disabledBackgroundColor,
    this.textColor,
    this.borderColor,
    this.borderRadius = 12.0,
    this.height = 48.0,
    this.width = double.infinity,
    this.padding,
    this.style,
    this.fontSize,
    this.fontWeight,
    this.maxLines,
    this.overflow,
  }) : assert(text != null || child != null,
            'Either text or child must be provided.');

  const factory AppButton.solid({
    Key? key,
    String? text,
    Widget? child,
    VoidCallback? onPressed,
    bool isLoading,
    Widget? icon,
    bool iconAtEnd,
    Color? backgroundColor,
    bool? isDisabled,
    Color? disabledBackgroundColor,
    Color? textColor,
    double borderRadius,
    double height,
    double? width,
    EdgeInsetsGeometry? padding,
    ButtonStyle? style,
    double? fontSize,
    FontWeight? fontWeight,
    int? maxLines,
    TextOverflow? overflow,
  }) = _SolidAppButton;

  const factory AppButton.outline({
    Key? key,
    String? text,
    Widget? child,
    VoidCallback? onPressed,
    bool isLoading,
    Widget? icon,
    bool iconAtEnd,
    Color? backgroundColor,
    bool? isDisabled,
    Color? disabledBackgroundColor,
    Color? textColor,
    Color? borderColor,
    double borderRadius,
    double height,
    double? width,
    EdgeInsetsGeometry? padding,
    ButtonStyle? style,
    double? fontSize,
    FontWeight? fontWeight,
    int? maxLines,
    TextOverflow? overflow,
  }) = _OutlineAppButton;

  const factory AppButton.text({
    Key? key,
    String? text,
    Widget? child,
    VoidCallback? onPressed,
    bool isLoading,
    Widget? icon,
    bool iconAtEnd,
    Color? backgroundColor,
    bool? isDisabled,
    Color? disabledBackgroundColor,
    Color? textColor,
    double borderRadius,
    double height,
    double? width,
    EdgeInsetsGeometry? padding,
    ButtonStyle? style,
    double? fontSize,
    FontWeight? fontWeight,
    int? maxLines,
    TextOverflow? overflow,
  }) = _TextAppButton;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null && !isLoading;
    final isOutline = variant == AppButtonVariant.outline;
    final isText = variant == AppButtonVariant.text;

    final defaultBg = isOutline
        ? (backgroundColor ?? Colors.transparent)
        : isText
            ? (backgroundColor ?? Colors.transparent)
            : (backgroundColor ?? AppColors.primary);
    final defaultText = isOutline
        ? (textColor ?? AppColors.primary)
        : isText
            ? (textColor ?? AppColors.primary)
            : (textColor ?? Colors.white);
    final defaultBorder = isOutline
        ? (borderColor ?? AppColors.primary)
        : (borderColor ?? Colors.transparent);

    final effectiveStyle = ButtonStyle(
      elevation: WidgetStateProperty.all(0),
      shadowColor: WidgetStateProperty.all(Colors.transparent),
      surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (isOutline || isText) {
          return Colors.transparent;
        }
        if (states.contains(WidgetState.disabled)) {
          return disabledBackgroundColor ?? defaultBg.withValues(alpha: 0.35);
        }
        return defaultBg;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return defaultText.withValues(alpha: 0.4);
        }
        return defaultText;
      }),
      side: WidgetStateProperty.resolveWith((states) {
        if (!isOutline) return BorderSide.none;
        final borderCol = states.contains(WidgetState.disabled)
            ? defaultBorder.withValues(alpha: 0.35)
            : defaultBorder;
        return BorderSide(color: borderCol, width: 1.5);
      }),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
      padding: WidgetStateProperty.all(
        padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ).merge(style);

    Widget content;
    if (isLoading) {
      content = SpinKitThreeBounce(
        color: defaultText,
        size: 20.0,
      );
    } else {
      final baseStyle = isText
          ? AppTextStyles.subtitleRegular
          : AppTextStyles.titleRegular;
      final resolvedTextColor = isEnabled
          ? (textColor ?? defaultText)
          : (textColor ?? defaultText).withValues(alpha: 0.4);
      final labelWidget = child ??
          Text(
            text ?? '',
            maxLines: maxLines,
            overflow: overflow,
            style: baseStyle.copyWith(
              color: resolvedTextColor,
              fontSize: fontSize,
              fontWeight: fontWeight,
              letterSpacing: 0.2,
            ),
          );

      Widget? effectiveIcon = icon;
      if (effectiveIcon != null && !isEnabled) {
        effectiveIcon = Opacity(opacity: 0.4, child: effectiveIcon);
      }

      if (effectiveIcon != null) {
        content = Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: iconAtEnd
              ? [labelWidget, const SizedBox(width: 8), effectiveIcon]
              : [effectiveIcon, const SizedBox(width: 8), labelWidget],
        );
      } else {
        content = labelWidget;
      }
    }

    final Widget buttonWidget;
    if (isText) {
      buttonWidget = TextButton(
        onPressed: isEnabled ? onPressed : null,
        style: effectiveStyle,
        child: content,
      );
    } else if (isOutline) {
      buttonWidget = OutlinedButton(
        onPressed: isEnabled ? onPressed : null,
        style: effectiveStyle,
        child: content,
      );
    } else {
      buttonWidget = ElevatedButton(
        onPressed: isEnabled ? onPressed : null,
        style: effectiveStyle,
        child: content,
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: height,
        minWidth: width != null && width != double.infinity
            ? width!
            : isText
                ? 0
                : double.infinity,
        maxWidth: width ?? double.infinity,
      ),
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
    super.iconAtEnd = false,
    super.backgroundColor,
    super.isDisabled,
    super.disabledBackgroundColor,
    super.textColor = Colors.white,
    super.borderRadius = 12.0,
    super.height = 48.0,
    super.width = double.infinity,
    super.padding,
    super.style,
    super.fontSize,
    super.fontWeight,
    super.maxLines,
    super.overflow,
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
    super.iconAtEnd = false,
    super.backgroundColor,
    super.isDisabled,
    super.disabledBackgroundColor,
    super.textColor,
    super.borderColor,
    super.borderRadius = 12.0,
    super.height = 48.0,
    super.width = double.infinity,
    super.padding,
    super.style,
    super.fontSize,
    super.fontWeight,
    super.maxLines,
    super.overflow,
  }) : super(variant: AppButtonVariant.outline);
}

class _TextAppButton extends AppButton {
  const _TextAppButton({
    super.key,
    super.text,
    super.child,
    super.onPressed,
    super.isLoading = false,
    super.icon,
    super.iconAtEnd = false,
    super.backgroundColor,
    super.isDisabled,
    super.disabledBackgroundColor,
    super.textColor,
    super.borderRadius = 12.0,
    super.height = 48.0,
    super.width,
    super.padding,
    super.style,
    super.fontSize,
    super.fontWeight,
    super.maxLines,
    super.overflow,
  }) : super(variant: AppButtonVariant.text);
}
