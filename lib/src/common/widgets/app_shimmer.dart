import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sizer/sizer.dart';

/// A thin wrapper around [Shimmer.fromColors] that uses the app's colour palette
/// so all shimmer skeletons look consistent throughout the app.
class AppShimmer extends StatelessWidget {
  final Widget child;
  final bool enabled;

  const AppShimmer({
    super.key,
    required this.child,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;

    return Shimmer.fromColors(
      baseColor: const Color(0xFFECEFF4),
      highlightColor: Colors.white,
      child: child,
    );
  }

  /// A basic rectangular shimmer block.
  static Widget block({
    double? width,
    double? height,
    double radius = 8.0,
    EdgeInsets? margin,
  }) {
    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  /// A shimmer for a list of items that look like cards.
  static Widget list({int itemCount = 5, EdgeInsets? padding}) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: padding ?? EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
      itemCount: itemCount,
      itemBuilder: (_, __) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                block(width: 25.w, height: 20, radius: 4),
                const Spacer(),
                block(width: 15.w, height: 20, radius: 4),
              ],
            ),
            SizedBox(height: 1.5.h),
            block(width: 60.w, height: 24),
            SizedBox(height: 1.h),
            block(width: double.infinity, height: 16),
            SizedBox(height: 2.h),
            Row(
              children: [
                block(width: 15.w, height: 24, radius: 12),
                SizedBox(width: 3.w),
                block(width: 15.w, height: 24, radius: 12),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// A shimmer for a simple list tile (avatar + two text lines).
  static Widget listTile({int itemCount = 6, EdgeInsets? padding}) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding ?? EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.5.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: List.generate(itemCount, (i) {
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 0.8.h),
                  child: Row(
                    children: [
                      Container(
                        width: 10.w,
                        height: 10.w,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 3.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            block(width: 50.w, height: 12),
                            SizedBox(height: 0.5.h),
                            block(width: 25.w, height: 10),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < itemCount - 1)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 0.4.h),
                    child: Container(
                      height: 1,
                      color: AppColors.border,
                    ),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }

  /// A shimmer for a dashboard-style gradient card.
  static Widget dashboardCard({double? height}) {
    return Container(
      height: height ?? 24.h,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  /// A shimmer for grouped list sections (section header + card with tile items).
  static Widget groupedList({
    int groupCount = 3,
    int tilesPerGroup = 3,
    List<int>? dynamicTilesPerGroup,
  }) {
    final actualGroupCount = dynamicTilesPerGroup?.length ?? groupCount;

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(actualGroupCount, (i) {
          final countForGroup =
              dynamicTilesPerGroup != null ? dynamicTilesPerGroup[i] : tilesPerGroup;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section label placeholder
              Padding(
                padding: EdgeInsets.only(bottom: 0.5.h, top: i > 0 ? 1.h : 0),
                child: block(width: 25.w, height: 12),
              ),
              Container(
                margin: EdgeInsets.only(bottom: 1.8.h, top: 0.5.h),
                padding:
                    EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.5.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: List.generate(countForGroup, (j) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 0.8.h),
                      child: Row(
                        children: [
                          Container(
                            width: 10.w,
                            height: 10.w,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: 3.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                block(width: 50.w, height: 12),
                                SizedBox(height: 0.5.h),
                                block(width: 25.w, height: 10),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  /// A shimmer specifically for the Notification screen (tab header, dates, cards).
  static Widget notificationList({int groupCount = 2, int itemsPerGroup = 3}) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        children: [
          // Screen Note Shimmer
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
            child: block(width: double.infinity, height: 5.h, radius: 10),
          ),
          // Tab Header Shimmer
          Padding(
            padding: EdgeInsets.only(left: 5.w, right: 5.w, bottom: 2.h),
            child: Container(
              height: 4.5.h,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                children: List.generate(4, (i) {
                  return Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: i == 0 ? Colors.grey.shade100 : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: block(
                          width: 12.w,
                          height: 1.5.h,
                          radius: 4,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          // Mark all as read link placeholder
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 5.w).copyWith(bottom: 1.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                block(width: 25.w, height: 1.5.h, radius: 4),
              ],
            ),
          ),
          // Grouped lists matching notification screen
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 5.w),
            child: Column(
              children: List.generate(groupCount, (g) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section label/date header
                    Row(
                      children: [
                        block(width: 3.5, height: 14, radius: 2),
                        SizedBox(width: 2.w),
                        block(width: 28.w, height: 2.h, radius: 4),
                      ],
                    ),
                    Container(
                      margin: EdgeInsets.only(bottom: 1.8.h, top: 0.5.h),
                      padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: List.generate(itemsPerGroup, (i) {
                          return Column(
                            children: [
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 2.w,
                                  vertical: 1.1.h,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Notification leading icon bubble
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    SizedBox(width: 3.w),
                                    // Notification content column
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // Title block
                                          block(width: 50.w, height: 1.5.h, radius: 4),
                                          SizedBox(height: 0.8.h),
                                          // Details block
                                          block(width: 75.w, height: 1.2.h, radius: 4),
                                          SizedBox(height: 0.8.h),
                                          // Date block
                                          block(width: 20.w, height: 1.h, radius: 4),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (i < itemsPerGroup - 1)
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.4.h),
                                  child: Container(
                                    height: 1,
                                    color: AppColors.border,
                                  ),
                                ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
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
