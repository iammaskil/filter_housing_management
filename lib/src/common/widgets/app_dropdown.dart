import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:flutter/material.dart';

/// The app-wide dropdown. Mirrors the look of the Create Work Order dropdowns:
/// full width, rounded (12) filled field, muted `expand_more_rounded` chevron,
/// rounded white popup menu.
///
/// Pass [label] to render a field label above the input (same as
/// [AppDropdownField]). [value] is kept in sync with the field when it changes.
class AppDropdown<T> extends StatelessWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? label;
  final String? hint;
  final IconData? prefixIcon;
  final FormFieldValidator<T>? validator;
  final DropdownButtonBuilder? selectedItemBuilder;
  final double? menuMaxHeight;
  final AutovalidateMode? autovalidateMode;

  const AppDropdown({
    super.key,
    required this.items,
    required this.onChanged,
    this.value,
    this.label,
    this.hint,
    this.prefixIcon,
    this.validator,
    this.selectedItemBuilder,
    this.menuMaxHeight = 320,
    this.autovalidateMode,
  });

  /// The shared field decoration (also usable by custom dropdown triggers).
  static InputDecoration decoration({String? hint, IconData? prefixIcon}) {
    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle:
          AppTextStyles.subtitleRegular.copyWith(color: AppColors.textMuted),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: AppColors.textMuted, size: 20)
          : null,
      filled: true,
      fillColor: AppColors.border.withValues(alpha: 0.6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: outline(AppColors.greyStroke),
      enabledBorder: outline(AppColors.greyStroke),
      disabledBorder: outline(AppColors.greyStroke),
      focusedBorder: outline(AppColors.teal, 1.5),
      errorBorder: outline(AppColors.error),
      focusedErrorBorder: outline(AppColors.error, 1.5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final field = DropdownButtonFormField<T>(
      isExpanded: true,
      initialValue: value,
      items: items,
      onChanged: onChanged,
      validator: validator,
      autovalidateMode: autovalidateMode,
      selectedItemBuilder: selectedItemBuilder,
      menuMaxHeight: menuMaxHeight,
      borderRadius: BorderRadius.circular(12),
      style: AppTextStyles.titleRegular,
      icon: Icon(Icons.expand_more_rounded,
          color: AppColors.textMuted, size: 22),
      dropdownColor: AppColors.surface,
      decoration: decoration(hint: hint, prefixIcon: prefixIcon),
    );

    if (label == null || label!.trim().isEmpty) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label!, style: AppTextStyles.subtitleRegular),
        const SizedBox(height: 6),
        field,
      ],
    );
  }
}
