import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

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
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                block(width: 100, height: 20, radius: 4),
                const Spacer(),
                block(width: 60, height: 20, radius: 4),
              ],
            ),
            const SizedBox(height: 12),
            block(width: 200, height: 24),
            const SizedBox(height: 8),
            block(width: double.infinity, height: 16),
            const SizedBox(height: 16),
            Row(
              children: [
                block(width: 60, height: 24, radius: 12),
                const SizedBox(width: 12),
                block(width: 60, height: 24, radius: 12),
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
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            block(width: 180, height: 12),
                            const SizedBox(height: 4),
                            block(width: 90, height: 10),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < itemCount - 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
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
      height: height ?? 180,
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
                padding: EdgeInsets.only(bottom: 4, top: i > 0 ? 8 : 0),
                child: block(width: 100, height: 12),
              ),
              Container(
                margin: const EdgeInsets.only(bottom: 14, top: 4),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: List.generate(countForGroup, (j) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                block(width: 180, height: 12),
                                const SizedBox(height: 4),
                                block(width: 90, height: 10),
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
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: block(width: double.infinity, height: 40, radius: 10),
          ),
          // Tab Header Shimmer
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 16),
            child: Container(
              height: 38,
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
                          width: 48,
                          height: 12,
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
            padding: const EdgeInsets.symmetric(horizontal: 20).copyWith(bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                block(width: 100, height: 12, radius: 4),
              ],
            ),
          ),
          // Grouped lists matching notification screen
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: List.generate(groupCount, (g) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section label/date header
                    Row(
                      children: [
                        block(width: 3.5, height: 14, radius: 2),
                        const SizedBox(width: 8),
                        block(width: 110, height: 14, radius: 4),
                      ],
                    ),
                    Container(
                      margin: const EdgeInsets.only(bottom: 14, top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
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
                                    const SizedBox(width: 12),
                                    // Notification content column
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // Title block
                                          block(width: 180, height: 12, radius: 4),
                                          const SizedBox(height: 6),
                                          // Details block
                                          block(width: 240, height: 10, radius: 4),
                                          const SizedBox(height: 6),
                                          // Date block
                                          block(width: 80, height: 8, radius: 4),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (i < itemsPerGroup - 1)
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          // Avatar circle
          const ShimmerBox(width: 44, height: 44, radius: 100),
          const SizedBox(width: 12),
          // Text lines
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 150, height: 14, radius: 6),
                SizedBox(height: 6),
                ShimmerBox(width: 90, height: 12, radius: 6),
              ],
            ),
          ),
          // Trailing chevron
          const ShimmerBox(width: 24, height: 24, radius: 100),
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
          padding: EdgeInsets.only(bottom: i < count - 1 ? 12 : 0),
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
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: ShimmerBox(
              width: double.infinity,
              height: 200,
              radius: 20,
            ),
          ),
          const SizedBox(height: 16),
          // Dot indicator row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: ShimmerBox(
                width: i == 0 ? 20 : 8,
                height: 8,
                radius: 10,
              ),
            )),
          ),
          const SizedBox(height: 4),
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
    return const AppShimmer(
      child: ShimmerBox(
        width: double.infinity,
        height: 80,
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
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                ShimmerBox(width: 44, height: 44, radius: 12),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 120, height: 14, radius: 6),
                      SizedBox(height: 5),
                      ShimmerBox(width: 80, height: 10, radius: 6),
                    ],
                  ),
                ),
                ShimmerBox(width: 70, height: 24, radius: 20),
              ],
            ),
            SizedBox(height: 16),
            // Amount row
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.bgBase,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerBox(width: 110, height: 16, radius: 6),
                  ShimmerBox(width: 90, height: 12, radius: 6),
                ],
              ),
            ),
          ],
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
    return const AppShimmer(
      child: Row(
        children: [
          ShimmerBox(width: 3, height: 14, radius: 2),
          SizedBox(width: 8),
          ShimmerBox(width: 90, height: 12, radius: 6),
        ],
      ),
    );
  }
}
