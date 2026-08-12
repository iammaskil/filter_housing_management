import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

// ── Design tokens (matching dashboard_loaded_screen) ─────────────────────────
const _kHeaderBg = Color(0xFFFFFFFF);
const _kBodyBg = Color(0xFFF4F7FB);

Widget loadingMinimal() {
  return Scaffold(
    backgroundColor: _kBodyBg,
    body: Center(
      child: CircularProgressIndicator(
        color: AppColors.primary,
      ),
    ),
  );
}

Widget loadingHomePage() {
  return Scaffold(
    backgroundColor: _kBodyBg,
    body: SafeArea(
      bottom: false,
      child: AppShimmer(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderShimmer(),
              SizedBox(height: 1.5.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 5.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    1.5.sH(),
                    // Banner placeholders
                    AppShimmer.block(width: double.infinity, height: 6.h, radius: 12),
                    2.sH(),
                    // Image Carousel shimmer
                    AppShimmer.block(width: double.infinity, height: 18.h, radius: 20),
                    2.sH(),
                    // Cards grid shimmer
                    _buildCardsGridShimmer(),
                    2.sH(),
                    // Recent Activity shimmer
                    _buildRecentActivityShimmer(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ── Custom Shimmer Sections ──────────────────────────────────────────────────

Widget _buildHeaderShimmer() {
  return Container(
    decoration: const BoxDecoration(
      color: _kHeaderBg,
      border: Border(
        bottom: BorderSide(color: Color(0xFFE8EDF4), width: 1),
      ),
    ),
    child: Padding(
      padding: EdgeInsets.fromLTRB(4.5.w, 1.5.h, 4.5.w, 2.8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Drawer menu button shimmer block
              AppShimmer.block(width: 10.w, height: 10.w, radius: 12),
              // Date pill shimmer block
              AppShimmer.block(width: 32.w, height: 4.h, radius: 20),
              // Notification bell shimmer block
              AppShimmer.block(width: 10.w, height: 10.w, radius: 12),
            ],
          ),
          SizedBox(height: 2.8.h),
          // Greeting text shimmer block
          AppShimmer.block(width: 35.w, height: 2.h, radius: 4),
          SizedBox(height: 0.8.h),
          // User name shimmer block
          AppShimmer.block(width: 50.w, height: 3.h, radius: 6),
          SizedBox(height: 1.2.h),
          // Location shimmer row
          Row(
            children: [
              AppShimmer.block(width: 4.w, height: 4.w, radius: 2),
              SizedBox(width: 1.5.w),
              AppShimmer.block(width: 40.w, height: 1.5.h, radius: 4),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget _buildCardsGridShimmer() {
  return Column(
    children: [
      Row(
        children: [
          Expanded(child: AppShimmer.block(height: 15.h, radius: 20)),
          SizedBox(width: 3.w),
          Expanded(child: AppShimmer.block(height: 15.h, radius: 20)),
        ],
      ),
      2.2.sH(),
      Row(
        children: [
          Expanded(child: AppShimmer.block(height: 15.h, radius: 20)),
          SizedBox(width: 3.w),
          Expanded(child: AppShimmer.block(height: 15.h, radius: 20)),
        ],
      ),
    ],
  );
}

Widget _buildRecentActivityShimmer() {
  return Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFE8EDF4)),
    ),
    padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 4.w),
    child: Column(
      children: [
        Row(
          children: [
            // Activity icon shimmer block
            AppShimmer.block(width: 8.w, height: 8.w, radius: 10),
            SizedBox(width: 2.5.w),
            // Activity title shimmer block
            AppShimmer.block(width: 45.w, height: 2.h, radius: 4),
            const Spacer(),
            // View all button shimmer block
            AppShimmer.block(width: 15.w, height: 3.h, radius: 20),
          ],
        ),
        SizedBox(height: 2.h),
        Container(height: 1, color: const Color(0xFFF0F4F8)),
        SizedBox(height: 2.h),
        ...List.generate(2, (index) {
          return Padding(
            padding: EdgeInsets.only(bottom: 2.h),
            child: Row(
              children: [
                // Notification item leading icon shimmer block
                AppShimmer.block(width: 10.w, height: 10.w, radius: 10),
                SizedBox(width: 3.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Notification item title shimmer block
                      AppShimmer.block(width: 40.w, height: 1.5.h, radius: 4),
                      SizedBox(height: 1.h),
                      // Notification item details shimmer block
                      AppShimmer.block(width: 60.w, height: 1.2.h, radius: 4),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    ),
  );
}
