import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sizer/sizer.dart';

import '../colors.dart';

class AppTextStyles {
  /// Global multiplier to make the app fonts larger/smaller quickly.
  /// Tweak this value (e.g. 1.0 = same, 1.1 = 10% bigger).
  static const double fontScale = 1.2;

  static TextStyle headings = GoogleFonts.poppins(
    color: AppColors.textColor,
    fontSize: (22 * fontScale).sp,
    fontWeight: FontWeight.w700,
  );

  static TextStyle appBarTitle = GoogleFonts.poppins(
    color: AppColors.textColor,
    fontSize: (18 * fontScale).sp,
    fontWeight: FontWeight.w700,
  );
  static TextStyle buttonTextStyle = GoogleFonts.poppins(
    color: AppColors.white,
    fontSize: (12 * fontScale).sp,
    fontWeight: FontWeight.w600,
  );
  static TextStyle subHeadings = GoogleFonts.poppins(
    color: AppColors.subTextColor,
    fontSize: (11 * fontScale).sp,
    fontWeight: FontWeight.w400,
  );

  static TextStyle hintText = GoogleFonts.poppins(
    color: AppColors.hintText,
    fontSize: (11 * fontScale).sp,
    fontWeight: FontWeight.w400,
  );

  static TextStyle textButton = GoogleFonts.poppins(
    color: AppColors.primary,
    fontSize: (14 * fontScale).sp,
    fontWeight: FontWeight.w400,
  );

  static TextStyle cardTitle = GoogleFonts.poppins(
    color: AppColors.textColor,
    fontSize: (12 * fontScale).sp,
    fontWeight: FontWeight.w600,
  );

  static TextStyle estateInfoCardText = GoogleFonts.poppins(
    color: AppColors.textColor,
    fontSize: (11 * fontScale).sp,
    fontWeight: FontWeight.w500,
  );

  static TextStyle onboardingTitle = GoogleFonts.poppins(
    color: AppColors.textColor,
    fontSize: (25 * fontScale).sp,
    fontWeight: FontWeight.w700,
  );
}
