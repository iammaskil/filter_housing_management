import 'package:flutter/material.dart';

class AppColors {
  // ── Primary Colors ─────────────────────────────────────────────────────────
  static Color primary = const Color(0xFF2FB9B1);
  static Color primaryLight = const Color(0xFFE4FFFC);
  static Color white = Colors.white;
  static Color surface = Colors.white;

  // ── Design System Colors ───────────────────────────────────────────────────
  static Color bgBase = const Color(0xFFF7F8FC);
  static Color navy = const Color(0xFF0D1B2A);
  static Color navyMid = const Color(0xFF1E3A5F);
  static Color accent = const Color(0xFF2563EB);
  static Color accentLight = const Color(0xFFEFF4FF);

  // ── Status Colors ──────────────────────────────────────────────────────────
  static Color statusSuccess = const Color(0xFF059669);
  static Color statusActive = const Color(0xFF059669);
  static Color statusPaid = const Color(0xFF059669);
  static Color statusPending = const Color(0xFFF59E0B);
  static Color statusProcessing = const Color(0xFF2563EB);
  static Color statusGrace = const Color(0xFFF59E0B);
  static Color statusBlocked = const Color(0xFFDC2626);
  static Color statusRestricted = const Color(0xFFDC2626);
  static Color statusError = const Color(0xFFDC2626);
  static Color statusFailed = const Color(0xFFDC2626);
  static Color statusErrorLight = const Color(0xFFFEF2F2);

  // ── Theme Variants ────────────────────────────────────────────────────────
  static Color teal = const Color(0xFF2FB9B1);
  static Color tealDark = const Color(0xFF26A69A);
  static Color tealLight = const Color(0xFFEBFAF9);
  static Color amber = const Color(0xFFF59E0B);
  static Color amberLight = const Color(0xFFFEF3C7);
  static Color gold = const Color(0xFFD4A843);
  static Color goldLight = const Color(0xFFFEF9EC);

  // ── Typography & Text Colors ──────────────────────────────────────────────
  static Color textColor = const Color(0xFF191A2D);
  static Color textPrimary = const Color(0xFF0D1B2A);
  static Color textSecondary = const Color(0xFF64748B);
  static Color subTextColor = const Color(0xFF666687);
  static Color textMuted = const Color(0xFFADB8C7);
  static Color greyText = const Color(0xFF6E717C);
  static Color hintText = const Color(0xFF8E8EA9);

  // ── Error & Status ────────────────────────────────────────────────────────
  static Color error = const Color(0xFFF33B3B);
  static Color errorLight = const Color(0xFFFEF2F2);

  // ── Border & Strokes ──────────────────────────────────────────────────────
  static Color border = const Color(0xFFE8EDF4);
  static Color greyStroke = const Color(0xFFDCDCE4);

  // ── Background & UI ───────────────────────────────────────────────────────
  static Color purple = const Color(0xFF5B5CDE);
  static Color purpleLight = const Color(0xFFF4F4FF);
  static Color peachLight = const Color(0xFFFDE3E3);
  static Color greenLight = const Color(0xFFFAFFF4);
  static Color greyLight = const Color(0xFFEAEAEF);
  static Color greyExtremeLight = const Color(0xFFFAFAFA);
  static Color greyTextProfileCard = const Color(0xFFD0D5DD);
  static Color greyButtonLight = const Color(0xFFF9F9F9);
  static Color pofileImageCard = const Color(0xFFF9FAFB);
  static Color blueLight = const Color(0xFFF4F8FF);

  // ── Gradients ──────────────────────────────────────────────────────────────
  static LinearGradient backgroundGradient = const LinearGradient(
    begin: Alignment(-1, -1.5),
    transform: GradientRotation(-30),
    colors: [Color(0xFF2FB9B1), Color(0xFFFDE3E3)],
  );

  // ── Shadows ────────────────────────────────────────────────────────────────
  static List<BoxShadow> cardShadow = [
    BoxShadow(
        color: const Color(0xFF0D1B2A).withValues(alpha: 0.06),
        blurRadius: 20,
        offset: const Offset(0, 6)),
    BoxShadow(
        color: const Color(0xFF0D1B2A).withValues(alpha: 0.03),
        blurRadius: 6,
        offset: const Offset(0, 2)),
  ];

  static List<BoxShadow> subtleShadow = [
    BoxShadow(
        color: const Color(0xFF0D1B2A).withValues(alpha: 0.04),
        blurRadius: 12,
        offset: const Offset(0, 4)),
  ];

  // ── Radius Constants ───────────────────────────────────────────────────────
  static const double radius = 14.0;
  static const double radiusLg = 20.0;
}
