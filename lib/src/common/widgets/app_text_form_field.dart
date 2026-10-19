// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';
import '../colors.dart';
import '../theme/text_style.dart';

class AppTextFormField extends StatefulWidget {
  final bool? enabled;
  final bool readOnly;
  final VoidCallback? onTap;
  final String? title;
  final TextStyle? titleStyle;
  final String hint;
  final TextStyle? hintStyle;
  final TextStyle? style;
  final int? minLines;
  final int? maxLines;
  final bool obscureText;
  final String? Function(String?)? onChnaged;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final TextEditingController? controller;
  final String? initialValue;
  final String? Function(String?)? validator;
  final EdgeInsetsGeometry? contentPadding;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final bool autofocus;
  final Color? fillColor;
  final double? borderRadius;
  final Widget? prefixIcon;
  final Widget? prefix;
  final Widget? suffixIcon;
  final Widget? suffix;
  final BoxConstraints? prefixIconConstraints;
  final BoxConstraints? suffixIconConstraints;
  final TextAlign textAlign;

  const AppTextFormField({
    super.key,
    this.enabled,
    this.readOnly = false,
    this.onTap,
    this.title = '',
    this.titleStyle,
    required this.hint,
    this.hintStyle,
    this.style,
    this.minLines,
    this.maxLines,
    this.onChnaged,
    this.onChanged,
    this.onFieldSubmitted,
    this.controller,
    this.initialValue,
    this.validator,
    this.obscureText = false,
    this.contentPadding,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.focusNode,
    this.autofocus = false,
    this.fillColor,
    this.borderRadius,
    this.prefixIcon,
    this.prefix,
    this.suffixIcon,
    this.suffix,
    this.prefixIconConstraints,
    this.suffixIconConstraints,
    this.textAlign = TextAlign.start,
  });

  @override
  State<AppTextFormField> createState() => _AppTextFormFieldState();
}

class _AppTextFormFieldState extends State<AppTextFormField> {
  late bool hidePassword;

  @override
  void initState() {
    super.initState();
    hidePassword = widget.obscureText;
  }

  @override
  void didUpdateWidget(covariant AppTextFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.obscureText != widget.obscureText) {
      hidePassword = widget.obscureText;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasTitle = widget.title != null && widget.title!.trim().isNotEmpty;
    final resolvedRadius = widget.borderRadius ?? 12.0;

    int? resolvedMaxLines;
    int? resolvedMinLines = widget.minLines;

    if (widget.obscureText) {
      resolvedMaxLines = 1;
      resolvedMinLines = 1;
    } else {
      resolvedMaxLines =
          widget.maxLines ?? (widget.minLines != null ? null : 1);
    }

    final isMultiline =
        (resolvedMaxLines != null && resolvedMaxLines > 1) ||
        (resolvedMinLines != null && resolvedMinLines > 1) ||
        (resolvedMaxLines == null && resolvedMinLines != null);

    Widget? resolvedSuffixIcon;
    if (widget.obscureText) {
      resolvedSuffixIcon = InkWell(
        onTap: () {
          setState(() {
            hidePassword = !hidePassword;
          });
        },
        child: Icon(
          hidePassword ? Icons.visibility : Icons.visibility_off,
          size: 20,
          color: AppColors.textSecondary,
        ),
      );
    } else {
      resolvedSuffixIcon = widget.suffixIcon;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasTitle) ...[
          Text(
            widget.title!,
            style: widget.titleStyle ?? AppTextStyles.estateInfoCardText,
          ),
          0.5.sH(),
        ],
        TextFormField(
          initialValue: widget.initialValue,
          controller: widget.controller,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          enabled: widget.enabled ?? true,
          readOnly: widget.readOnly,
          onTap: widget.onTap,
          textAlign: widget.textAlign,
          minLines: resolvedMinLines,
          maxLines: resolvedMaxLines,
          onChanged: (val) {
            if (widget.onChanged != null) widget.onChanged!(val);
            if (widget.onChnaged != null) widget.onChnaged!(val);
          },
          onFieldSubmitted: widget.onFieldSubmitted,
          obscureText: widget.obscureText ? hidePassword : false,
          style: widget.style ??
              AppTextStyles.subHeadings.copyWith(color: AppColors.textColor),
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          inputFormatters: widget.inputFormatters,
          textAlignVertical:
              isMultiline ? TextAlignVertical.top : TextAlignVertical.center,
          decoration: InputDecoration(
            prefixIcon: widget.prefixIcon,
            prefix: widget.prefix,
            prefixIconConstraints: widget.prefixIconConstraints,
            suffixIcon: resolvedSuffixIcon,
            suffix: widget.suffix,
            suffixIconConstraints: widget.suffixIconConstraints,
            filled: true,
            fillColor: widget.fillColor ?? AppColors.border.withValues(alpha: 0.6),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(resolvedRadius),
              borderSide: BorderSide(
                color: AppColors.greyStroke,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(resolvedRadius),
              borderSide: BorderSide(
                color: AppColors.greyStroke,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(resolvedRadius),
              borderSide: BorderSide(
                color: AppColors.teal,
                width: 1.5,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(resolvedRadius),
              borderSide: BorderSide(
                color: AppColors.error,
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(resolvedRadius),
              borderSide: BorderSide(
                color: AppColors.error,
              ),
            ),
            contentPadding: widget.contentPadding ??
                EdgeInsets.symmetric(
                  horizontal: 4.w,
                  vertical: isMultiline ? 1.6.h : 1.8.h,
                ),
            hintStyle: widget.hintStyle ?? AppTextStyles.hintText,
            hintText: widget.hint,
          ),
          validator: widget.validator,
        ),
      ],
    );
  }
}

// uneditable text form field
class AppUneditableTextFormField extends StatelessWidget {
  final String title;
  final String hint;
  final TextEditingController? controller;
  final String? initialValue;
  final TextStyle? titleStyle;
  final TextStyle? style;
  final double? borderRadius;
  final Color? fillColor;
  final EdgeInsetsGeometry? contentPadding;
  final Widget? prefixIcon;
  final Widget? suffixIcon;

  const AppUneditableTextFormField({
    super.key,
    required this.title,
    required this.hint,
    this.controller,
    this.initialValue,
    this.titleStyle,
    this.style,
    this.borderRadius,
    this.fillColor,
    this.contentPadding,
    this.prefixIcon,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    final hasTitle = title.trim().isNotEmpty;
    final resolvedRadius = borderRadius ?? 12.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasTitle) ...[
          Text(
            title,
            style: titleStyle ?? AppTextStyles.estateInfoCardText,
          ),
          0.5.sH(),
        ],
        TextFormField(
          initialValue: initialValue,
          controller: controller,
          enabled: false,
          style: style ??
              AppTextStyles.subHeadings.copyWith(color: AppColors.textColor),
          decoration: InputDecoration(
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: fillColor ?? Colors.grey.shade50,
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(resolvedRadius),
              borderSide: BorderSide(
                color: AppColors.greyStroke,
              ),
            ),
            contentPadding: contentPadding ??
                EdgeInsets.symmetric(
                  horizontal: 4.w,
                  vertical: 1.8.h,
                ),
            hintStyle: AppTextStyles.hintText,
            hintText: hint,
          ),
        ),
      ],
    );
  }
}
