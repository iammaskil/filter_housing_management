import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class NotificationDetails extends StatelessWidget {
  final NotificationModel model;
  const NotificationDetails({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: _buildAppBar(context),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Meta banner ───────────────────────────────────────
          Container(
            width: double.infinity,
            color: AppColors.surface,
            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
            child: Row(
              children: [
                Container(
                  width: 8.w,
                  height: 8.w,
                  decoration: BoxDecoration(
                      color: AppColors.tealLight, shape: BoxShape.circle),
                  child: Icon(Icons.access_time_rounded,
                      size: 3.5.w, color: AppColors.teal),
                ),
                SizedBox(width: 2.5.w),
                Text(
                  '${model.createdDate.formatDateMMMDYYY()}  ·  ${model.createdDate.getTimeInAmAndPm()}',
                  style: TextStyle(
                      fontSize: 10.rf,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: AppColors.border),

          // ── Body ──────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.5.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sectional header
                  SectionLabel(title: "Title"),
                  SizedBox(height: 1.5.h),
                  // Title
                  Text(
                    model.title,
                    style: TextStyle(
                      fontSize: 13.rf,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      height: 1.3,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 5.h),

                  SectionLabel(title: "Message"),
                  SizedBox(height: 1.5.h),

                  // Details body
                  Text(
                    model.details,
                    style: TextStyle(
                      fontSize: 12.rf,
                      color: AppColors.textSecondary,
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
      backgroundColor: AppColors.surface,

      scrolledUnderElevation: 0,
      centerTitle: true,
      titleSpacing: 0,
      leading: Padding(
        padding: EdgeInsets.only(left: 3.w),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 9.w,
            height: 9.w,
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),

            ),
            child: Icon(Icons.arrow_back_ios_new_rounded,
                color: AppColors.textPrimary, size: 4.w),
          ),
        ),
      ),
      title: Column(
        children: [
          Text('NOTIFICATION',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 10.rf,
                  color: AppColors.textPrimary,
                  letterSpacing: 2.5)),
          Text('Details',
              style: TextStyle(
                  fontSize: 8.rf,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.5)),
        ],
      ),
    );
  }
}
