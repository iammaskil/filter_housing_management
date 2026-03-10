import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

// ── Design Tokens ──────────────────────────────────────────────────────────────

class _DS {
  static const bgBase        = Color(0xFFF7F8FC);
  static const surface       = Colors.white;
  static const teal          = Color(0xFF2FB9B1);
  static const tealLight     = Color(0xFFEBFAF9);
  static const navy          = Color(0xFF0D1B2A);
  static const textPrimary   = Color(0xFF0D1B2A);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted     = Color(0xFFADB8C7);
  static const border        = Color(0xFFE8EDF4);

  static List<BoxShadow> subtleShadow = [
    BoxShadow(color: const Color(0xFF0D1B2A).withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4)),
  ];
}

// ── Screen ─────────────────────────────────────────────────────────────────────

class NotificationDetails extends StatelessWidget {
  final NotificationModel model;
  const NotificationDetails({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _DS.bgBase,
      appBar: _buildAppBar(context),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Meta banner ───────────────────────────────────────
          Container(
            width: double.infinity,
            color: _DS.surface,
            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
            child: Row(
              children: [
                Container(
                  width: 8.w, height: 8.w,
                  decoration: BoxDecoration(color: _DS.tealLight, shape: BoxShape.circle),
                  child: Icon(Icons.access_time_rounded, size: 3.5.w, color: _DS.teal),
                ),
                SizedBox(width: 2.5.w),
                Text(
                  '${model.createdDate.formatDateMMMDYYY()}  ·  ${model.createdDate.getTimeInAmAndPm()}',
                  style: TextStyle(fontSize: 10.sp, color: _DS.textSecondary, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: _DS.border),

          // ── Body ──────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.5.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    model.title,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w800,
                      color: _DS.textPrimary,
                      height: 1.3,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 2.5.h),

                  // Divider with label
                  Row(
                    children: [
                      Container(width: 3, height: 12, decoration: BoxDecoration(color: _DS.teal, borderRadius: BorderRadius.circular(2))),
                      SizedBox(width: 2.w),
                      Text('MESSAGE', style: TextStyle(fontSize: 9.sp, fontWeight: FontWeight.w700, color: _DS.textMuted, letterSpacing: 1.5)),
                    ],
                  ),
                  SizedBox(height: 1.5.h),

                  // Details body
                  Text(
                    model.details,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: _DS.textSecondary,
                      fontWeight: FontWeight.w400,
                      height: 1.7,
                    ),
                  ),
                  SizedBox(height: 4.h),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: _DS.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleSpacing: 0,
      leading: Padding(
        padding: EdgeInsets.only(left: 3.w),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 9.w, height: 9.w,
            decoration: BoxDecoration(
              color: _DS.bgBase, shape: BoxShape.circle,
              border: Border.all(color: _DS.border),
              boxShadow: _DS.subtleShadow,
            ),
            child: Icon(Icons.arrow_back_ios_new_rounded, color: _DS.textPrimary, size: 4.w),
          ),
        ),
      ),
      title: Column(
        children: [
          Text('NOTIFICATION', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.sp, color: _DS.textPrimary, letterSpacing: 2.5)),
          Text('Details', style: TextStyle(fontSize: 9.sp, color: _DS.textSecondary, fontWeight: FontWeight.w400, letterSpacing: 0.5)),
        ],
      ),
    );
  }
}