import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../colors.dart';
import '../utils/responsive_font.dart';

export '../utils/responsive_font.dart';

class AppTextStyles {
  /// Global multiplier to make the app fonts larger/smaller quickly.
  /// Tweak this value (e.g. 1.0 = same, 1.1 = 10% bigger).
  static const double fontScale = 1.05;

  // ── Standardized Two-Style Semantic Typography System ────────────────────────
  /// Primary Title Style (FontWeight.w600, base 12.5.rf, AppColors.textPrimary)
  /// Used for titles, card headers, active tabs, buttons, metric/display benchmarks.
  static TextStyle titleRegular = GoogleFonts.poppins(
    fontSize: 12.5.rf,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Secondary Subtitle Style (FontWeight.w500, base 10.rf, AppColors.textSecondary)
  /// Used for secondary metadata, descriptions, badges, pills, timestamps, inactive tabs.
  static TextStyle subtitleRegular = GoogleFonts.poppins(
    fontSize: 10.5.rf,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  /// Regular weight text style (FontWeight.w400) for chat messages, timelines, and inputs.
  /// Explicitly requests true Poppins regular glyphs without altering font size.
  static TextStyle chatRegular({
    double? fontSize,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double? height,
  }) =>
      GoogleFonts.poppins(
        fontSize: fontSize ?? 12.5.rf,
        fontWeight: fontWeight,
        color: color ?? AppColors.textPrimary,
        height: height,
      );

  // ── Backward-compatible Aliases ──────────────────────────────────────────────
  static TextStyle get headings => titleRegular.copyWith(fontSize: 22.rf);
  static TextStyle get appBarTitle => titleRegular;
  static TextStyle get cardTitle => titleRegular;
  static TextStyle get onboardingTitle => titleRegular.copyWith(fontSize: 22.rf);
  static TextStyle get title => titleRegular;
  static TextStyle get heroTitle => titleRegular.copyWith(fontSize: 15.rf, color: Colors.white);
  static TextStyle get heroValue => titleRegular.copyWith(fontSize: 22.rf, color: Colors.white);
  static TextStyle get textButton => titleRegular.copyWith(color: AppColors.primary);
  static TextStyle get buttonTextStyle => titleRegular.copyWith(color: Colors.white);

  static TextStyle get subHeadings => subtitleRegular;
  static TextStyle get caption => subtitleRegular;
  static TextStyle get smallLabel => subtitleRegular;
  static TextStyle get estateInfoCardText => subtitleRegular;
  static TextStyle get body => subtitleRegular;
  static TextStyle get bodyText => subtitleRegular;
  static TextStyle get hintText => subtitleRegular;
  static TextStyle get subtitle => subtitleRegular;
  static TextStyle get error => subtitleRegular.copyWith(color: AppColors.error);
}
