import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sizer/sizer.dart';

/// A thin wrapper around [Shimmer.fromColors] that uses the app's colour palette
/// so all shimmer skeletons look consistent throughout the app.
class AppShimmer extends StatelessWidget {
  final Widget child;
  const AppShimmer({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFECEFF4),
      highlightColor: Colors.white,
      child: child,
    );
  }
}

/// A rounded rectangle placeholder that pulses with the shimmer effect.
/// Use this as the building block for all skeleton screens.
class ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const ShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.radius = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Shimmer skeleton for a single list tile (avatar + two text lines + trailing).
/// Matches the layout of member/dependent tiles in unit and access-card screens.
class ShimmerListTile extends StatelessWidget {
  const ShimmerListTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.8.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          // Avatar circle
          ShimmerBox(width: 11.w, height: 11.w, radius: 100),
          SizedBox(width: 3.w),
          // Text lines
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 40.w, height: 1.8.h, radius: 6),
                SizedBox(height: 0.8.h),
                ShimmerBox(width: 25.w, height: 1.4.h, radius: 6),
              ],
            ),
          ),
          // Trailing chevron
          ShimmerBox(width: 7.w, height: 7.w, radius: 100),
        ],
      ),
    );
  }
}

/// Shimmer skeleton list — renders [count] [ShimmerListTile]s separated by gaps.
class ShimmerTileList extends StatelessWidget {
  final int count;
  const ShimmerTileList({super.key, this.count = 3});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Column(
        children: List.generate(count, (i) => Padding(
          padding: EdgeInsets.only(bottom: i < count - 1 ? 1.5.h : 0),
          child: const ShimmerListTile(),
        )),
      ),
    );
  }
}

/// Shimmer for the access-card carousel (card + dot indicator).
class ShimmerCardCarousel extends StatelessWidget {
  const ShimmerCardCarousel({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 6.5.w),
            child: ShimmerBox(
              width: double.infinity,
              height: 26.h,
              radius: 20,
            ),
          ),
          SizedBox(height: 2.h),
          // Dot indicator row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: ShimmerBox(
                width: i == 0 ? 5.w : 2.w,
                height: 1.h,
                radius: 10,
              ),
            )),
          ),
          SizedBox(height: 0.5.h),
        ],
      ),
    );
  }
}

/// Shimmer for the principal hero card (dark gradient header block).
class ShimmerHeroCard extends StatelessWidget {
  const ShimmerHeroCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ShimmerBox(
        width: double.infinity,
        height: 10.h,
        radius: 20,
      ),
    );
  }
}

/// Shimmer for a full bill card (status bar + header + amount row).
class ShimmerBillCard extends StatelessWidget {
  const ShimmerBillCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Status accent bar
                Container(width: 4, color: AppColors.border),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(4.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header row
                        Row(
                          children: [
                            ShimmerBox(width: 11.w, height: 11.w, radius: 12),
                            SizedBox(width: 3.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ShimmerBox(width: 30.w, height: 1.8.h, radius: 6),
                                  SizedBox(height: 0.6.h),
                                  ShimmerBox(width: 22.w, height: 1.3.h, radius: 6),
                                ],
                              ),
                            ),
                            ShimmerBox(width: 18.w, height: 3.h, radius: 20),
                          ],
                        ),
                        SizedBox(height: 2.h),
                        // Amount row
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.5.h),
                          decoration: BoxDecoration(
                            color: AppColors.bgBase,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              ShimmerBox(width: 28.w, height: 2.h, radius: 6),
                              ShimmerBox(width: 24.w, height: 1.5.h, radius: 6),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shimmer for a section label (narrow bar + title placeholder).
class ShimmerSectionLabel extends StatelessWidget {
  const ShimmerSectionLabel({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Row(
        children: [
          ShimmerBox(width: 3, height: 1.8.h, radius: 2),
          SizedBox(width: 2.w),
          ShimmerBox(width: 22.w, height: 1.5.h, radius: 6),
        ],
      ),
    );
  }
}
