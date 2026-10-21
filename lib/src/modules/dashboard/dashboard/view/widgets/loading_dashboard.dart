import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/material.dart';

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
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: AppShimmer(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderShimmer(),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        // Banner placeholders
                        AppShimmer.block(width: double.infinity, height: 50, radius: 12),
                        const SizedBox(height: 16),
                        // Image Carousel shimmer
                        AppShimmer.block(width: double.infinity, height: 160, radius: 20),
                        const SizedBox(height: 16),
                        // Cards grid shimmer
                        _buildCardsGridShimmer(),
                        const SizedBox(height: 16),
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
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Drawer menu button shimmer block
              AppShimmer.block(width: 42, height: 42, radius: 12),
              // Date pill shimmer block
              AppShimmer.block(width: 130, height: 34, radius: 20),
              // Notification bell shimmer block
              AppShimmer.block(width: 42, height: 42, radius: 12),
            ],
          ),
          const SizedBox(height: 22),
          // Greeting text shimmer block
          AppShimmer.block(width: 140, height: 16, radius: 4),
          const SizedBox(height: 6),
          // User name shimmer block
          AppShimmer.block(width: 200, height: 24, radius: 6),
          const SizedBox(height: 10),
          // Location shimmer row
          Row(
            children: [
              AppShimmer.block(width: 16, height: 16, radius: 2),
              const SizedBox(width: 6),
              AppShimmer.block(width: 160, height: 12, radius: 4),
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
          Expanded(child: AppShimmer.block(height: 125, radius: 20)),
          const SizedBox(width: 12),
          Expanded(child: AppShimmer.block(height: 125, radius: 20)),
        ],
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(child: AppShimmer.block(height: 125, radius: 20)),
          const SizedBox(width: 12),
          Expanded(child: AppShimmer.block(height: 125, radius: 20)),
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
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
    child: Column(
      children: [
        Row(
          children: [
            // Activity icon shimmer block
            AppShimmer.block(width: 32, height: 32, radius: 10),
            const SizedBox(width: 10),
            // Activity title shimmer block
            AppShimmer.block(width: 180, height: 16, radius: 4),
            const Spacer(),
            // View all button shimmer block
            AppShimmer.block(width: 64, height: 26, radius: 20),
          ],
        ),
        const SizedBox(height: 16),
        Container(height: 1, color: const Color(0xFFF0F4F8)),
        const SizedBox(height: 16),
        ...List.generate(2, (index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                // Notification item leading icon shimmer block
                AppShimmer.block(width: 40, height: 40, radius: 10),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Notification item title shimmer block
                      AppShimmer.block(width: 160, height: 14, radius: 4),
                      const SizedBox(height: 8),
                      // Notification item details shimmer block
                      AppShimmer.block(width: 220, height: 12, radius: 4),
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
