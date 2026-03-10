import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sizer/sizer.dart';

import '../colors.dart';
import '../utils/responsive_font.dart';

class AppTextStyles {
  /// Global multiplier to make the app fonts larger/smaller quickly.
  /// Tweak this value (e.g. 1.0 = same, 1.1 = 10% bigger).
  static const double fontScale = 1.05;

  static TextStyle headings = GoogleFonts.poppins(
    color: AppColors.textColor,
    fontSize: (22 * fontScale).rf,
    fontWeight: FontWeight.w700,
    height: 1.25,
  );

  static TextStyle appBarTitle = GoogleFonts.poppins(
    color: AppColors.textColor,
    fontSize: (18 * fontScale).rf,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static TextStyle buttonTextStyle = GoogleFonts.poppins(
    color: AppColors.white,
    fontSize: (14 * fontScale).rf,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static TextStyle subHeadings = GoogleFonts.poppins(
    color: AppColors.subTextColor,
    fontSize: (14 * fontScale).rf,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  static TextStyle hintText = GoogleFonts.poppins(
    color: AppColors.hintText,
    fontSize: (12 * fontScale).rf,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  static TextStyle textButton = GoogleFonts.poppins(
    color: AppColors.primary,
    fontSize: (14 * fontScale).rf,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static TextStyle cardTitle = GoogleFonts.poppins(
    color: AppColors.textColor,
    fontSize: (14 * fontScale).rf,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static TextStyle estateInfoCardText = GoogleFonts.poppins(
    color: AppColors.textColor,
    fontSize: (13 * fontScale).rf,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  static TextStyle onboardingTitle = GoogleFonts.poppins(
    color: AppColors.textColor,
    fontSize: (28 * fontScale).rf,
    fontWeight: FontWeight.w700,
    height: 1.25,
  );

  // Small label style for captions and small UI labels
  static TextStyle smallLabel = GoogleFonts.poppins(
    color: AppColors.subTextColor,
    fontSize: (11 * fontScale).rf,
    fontWeight: FontWeight.w400,
    height: 1.2,
  );

  // General body text (used for paragraphs, most labels)
  static TextStyle body = GoogleFonts.poppins(
    color: AppColors.textColor,
    fontSize: (14 * fontScale).rf,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  // Caption or smaller helper text
  static TextStyle caption = GoogleFonts.poppins(
    color: AppColors.subTextColor,
    fontSize: (12 * fontScale).rf,
    fontWeight: FontWeight.w400,
    height: 1.25,
  );

  // Error text style
  static TextStyle error = GoogleFonts.poppins(
    color: AppColors.error,
    fontSize: (12 * fontScale).rf,
    fontWeight: FontWeight.w500,
    height: 1.2,
  );

  static InputDecoration inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 11.sp),
      labelStyle: TextStyle(color: AppColors.textSecondary, fontSize: 11.sp, fontWeight: FontWeight.w500),
      floatingLabelStyle: TextStyle(color: AppColors.accent, fontSize: 11.sp, fontWeight: FontWeight.w600),
      prefixIcon: Padding(
        padding: EdgeInsets.symmetric(horizontal: 3.w),
        child: Icon(icon, color: AppColors.textMuted, size: 4.5.w),
      ),
      filled: true,
      fillColor: AppColors.bgBase,
      contentPadding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.8.h),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }
}
