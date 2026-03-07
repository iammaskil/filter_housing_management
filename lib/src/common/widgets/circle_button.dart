import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
// ── Design Tokens ──────────────────────────────────────────────────────────────

class DS {
  static const bgBase = Color(0xFFF7F8FC);
  static const surface = Colors.white;
  static const navy = Color(0xFF0D1B2A);
  static const accent = Color(0xFF2563EB);
  static const accentLight = Color(0xFFEFF4FF);
  static const textPrimary = Color(0xFF0D1B2A);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted = Color(0xFFADB8C7);
  static const border = Color(0xFFE8EDF4);
  static const error = Color(0xFFDC2626);

  static List<BoxShadow> cardShadow = [
    BoxShadow(
        color: const Color(0xFF0D1B2A).withOpacity(0.06),
        blurRadius: 20,
        offset: const Offset(0, 6)),
    BoxShadow(
        color: const Color(0xFF0D1B2A).withOpacity(0.03),
        blurRadius: 6,
        offset: const Offset(0, 2)),
  ];

  static List<BoxShadow> subtleShadow = [
    BoxShadow(
        color: const Color(0xFF0D1B2A).withOpacity(0.04),
        blurRadius: 12,
        offset: const Offset(0, 4)),
  ];

  static InputDecoration inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: TextStyle(color: DS.textMuted, fontSize: 11.sp),
      labelStyle: TextStyle(
          color: DS.textSecondary,
          fontSize: 11.sp,
          fontWeight: FontWeight.w500),
      floatingLabelStyle: TextStyle(
          color: AppColors.primary, fontSize: 11.sp, fontWeight: FontWeight.w600),
      prefixIcon: Padding(
        padding: EdgeInsets.symmetric(horizontal: 3.w),
        child: Icon(icon, color: DS.textMuted, size: 4.5.w),
      ),
      filled: true,
      fillColor: DS.bgBase,
      contentPadding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.8.h),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: DS.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: DS.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: DS.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: DS.error, width: 1.5),
      ),
    );
  }
}
class CircleBackButton extends StatelessWidget {
  final VoidCallback onTap;
  const CircleBackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 9.w,
        height: 9.w,
        decoration: BoxDecoration(
          color: DS.surface,
          shape: BoxShape.circle,
          border: Border.all(color: DS.border),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF0D1B2A).withOpacity(0.04),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ],
        ),
        child: Icon(Icons.arrow_back_ios_new_rounded,
            color: DS.textPrimary, size: 4.w),
      ),
    );
  }
}