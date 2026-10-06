// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import '../colors.dart';
import '../theme/text_style.dart';

class AppTextFormField extends StatefulWidget {
  final bool? enabled;
  final String title;
  final String hint;
  final int? minLines;
  final bool obscureText;
  final String? Function(String?)? onChnaged;
  final TextEditingController controller;
  final String? Function(String?)? validator;

  const AppTextFormField({
    super.key,
    this.enabled,
    required this.title,
    required this.hint,
    this.minLines,
    this.onChnaged,
    required this.controller,
    this.validator,
    this.obscureText = false,
  });

  @override
  State<AppTextFormField> createState() => _AppTextFormFieldState();
}

class _AppTextFormFieldState extends State<AppTextFormField> {
  bool hidePassword = true;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title,
          style: AppTextStyles.estateInfoCardText,
        ),
        0.5.sH(),
        TextFormField(
          enabled: widget.enabled ?? true,
          maxLines: widget.obscureText ? 1 : widget.minLines,
          onChanged: widget.onChnaged,
          obscureText: widget.obscureText ? hidePassword : widget.obscureText,
          style: AppTextStyles.subHeadings.copyWith(color: AppColors.textColor),
          controller: widget.controller,
          decoration: InputDecoration(
            fillColor: AppColors.border.withValues(alpha: 0.6),
            suffixIcon: widget.obscureText
                ? InkWell(
                    onTap: () {
                      hidePassword = !hidePassword;
                      setState(() {});
                    },
                    child: Icon(
                      hidePassword == true
                          ? Icons.visibility
                          : Icons.visibility_off,
                      size: 20,
                    ),
                  )
                : null,
            filled: true,
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.greyStroke,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.greyStroke,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.greyStroke,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.greyStroke,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.greyStroke,
              ),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 5.w,
              vertical: 2.h,
            ),
            hintStyle: AppTextStyles.hintText,
            hintText: widget.hint,
          ),
          validator: widget.validator,
        ),
      ],
    );
  }
}
