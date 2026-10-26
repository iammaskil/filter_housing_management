import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../colors.dart';
import '../utils/responsive_font.dart';

export '../utils/responsive_font.dart';

class AppTextStyles {
  /// Global multiplier to make the app fonts larger/smaller quickly.
  /// Tweak this value (e.g. 1.0 = same, 1.1 = 10% bigger).
  static const double fontScale = 1.05;

  // ── Standardized Semantic Typography System ──────────────────────────────────
  /// Tier 1: Hero title for prominent hero cards (Poll Results question, Bill/Unit/Rule hero cards)
  static TextStyle heroTitle = GoogleFonts.poppins(
    fontSize: 15.rf,
    fontWeight: FontWeight.w800,
    color: Colors.white,
    height: 1.25,
  );

  /// Large numerical / currency value in Hero cards (e.g. ₦50,000)
  static TextStyle heroValue = GoogleFonts.poppins(
    fontSize: 22.rf,
    fontWeight: FontWeight.w800,
    color: Colors.white,
    height: 1.2,
  );

  /// Tier 2: Standard Title (matches Resident screen list tile name)
  /// Used for card titles, bento titles, ticket titles, poll option titles, list items.
  static TextStyle title = GoogleFonts.poppins(
    fontSize: 12.5.rf,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  /// Regular/medium weight title (for unselected or non-bold titles)
  static TextStyle titleRegular = GoogleFonts.poppins(
    fontSize: 12.5.rf,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Tier 3: Standard Subtitle / Label (matches "Contact Support" in Settings)
  /// Used for section labels, empty states ("No visitors today"), metadata, pills.
  static TextStyle subtitle = GoogleFonts.poppins(
    fontSize: 10.rf,
    fontWeight: FontWeight.w700,
    color: AppColors.textMuted,
    letterSpacing: 0.5,
  );

  /// Regular weight subtitle (for secondary timestamps, address, descriptions)
  static TextStyle subtitleRegular = GoogleFonts.poppins(
    fontSize: 10.rf,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  /// Tier 4: Body text for descriptions and paragraphs
  static TextStyle bodyText = GoogleFonts.poppins(
    fontSize: 11.5.rf,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
    height: 1.35,
  );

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
      hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 11.rf),
      labelStyle: TextStyle(color: AppColors.textSecondary, fontSize: 11.rf, fontWeight: FontWeight.w500),
      floatingLabelStyle: TextStyle(color: AppColors.accent, fontSize: 11.rf, fontWeight: FontWeight.w600),
      prefixIcon:  Padding(
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: Icon(icon, color: AppColors.textMuted, size: 18),
      ),
      filled: true,
      fillColor: AppColors.bgBase,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
