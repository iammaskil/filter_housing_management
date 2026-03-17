import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../colors.dart';
import 'text_style.dart';

ThemeData themeData() => ThemeData(
      useMaterial3: false,
      primaryColor: AppColors.primary,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
      appBarTheme: AppBarTheme(
        toolbarHeight: 10.h,
        titleTextStyle: AppTextStyles.appBarTitle,
        centerTitle: true,
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(
          color: AppColors.textColor,
        ),
      ),
      scaffoldBackgroundColor: Colors.white,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          fixedSize: const Size(double.infinity, 50),
          backgroundColor: AppColors.primary,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: AppTextStyles.buttonTextStyle,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: AppTextStyles.textButton,
        ),
      ),
    );

final appTextInputDecotation = InputDecoration(
  filled: true,
  enabledBorder: OutlineInputBorder(
    borderSide: BorderSide(
      color: AppColors.greyStroke,
    ),
  ),
  disabledBorder: OutlineInputBorder(
    borderSide: BorderSide(
      color: AppColors.greyStroke,
    ),
  ),
  focusedBorder: OutlineInputBorder(
    borderSide: BorderSide(
      color: AppColors.greyStroke,
    ),
  ),
  errorBorder: OutlineInputBorder(
    borderSide: BorderSide(
      color: AppColors.error,
    ),
  ),
  focusedErrorBorder: OutlineInputBorder(
    borderSide: BorderSide(
      color: AppColors.greyStroke,
    ),
  ),
  border: OutlineInputBorder(
    borderSide: BorderSide(
      color: AppColors.greyStroke,
    ),
  ),
  contentPadding: EdgeInsets.symmetric(
    horizontal: 5.w,
    vertical: 2.h,
  ),
);
