import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

/// A sleek shimmer-based chat placeholder skeleton displayed when opening
/// a conversation before initial messages are loaded. Matches the exact visual
/// language (bubble styling, corner radii, and primary tint) of the chat screen.
class SleekChatLoadingView extends StatelessWidget {
  const SleekChatLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    const Color baseGrey = Color(0xFFE2E6EE);
    const Color highlightGrey = Color(0xFFF4F6FA);
    final Color primaryBase = AppColors.primary.withValues(alpha: 0.12);
    final Color primaryHighlight = AppColors.primary.withValues(alpha: 0.22);

    return Stack(
      children: [
        // Shimmer conversation skeleton
        SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Date header pill
              Center(
                child: Shimmer.fromColors(
                  baseColor: baseGrey,
                  highlightColor: highlightGrey,
                  child: Container(
                    width: 72,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 1. Incoming bubble with avatar
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Shimmer.fromColors(
                    baseColor: baseGrey,
                    highlightColor: highlightGrey,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Shimmer.fromColors(
                    baseColor: baseGrey,
                    highlightColor: highlightGrey,
                    child: Container(
                      width: 220,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(18),
                          topRight: Radius.circular(18),
                          bottomRight: Radius.circular(18),
                          bottomLeft: Radius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // 2. Incoming grouped follow-up bubble
              Padding(
                padding: const EdgeInsets.only(left: 40),
                child: Shimmer.fromColors(
                  baseColor: baseGrey,
                  highlightColor: highlightGrey,
                  child: Container(
                    width: 160,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(18),
                        bottomRight: Radius.circular(18),
                        bottomLeft: Radius.circular(18),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 3. Outgoing reply bubble (primary tinted shimmer)
              Align(
                alignment: Alignment.centerRight,
                child: Shimmer.fromColors(
                  baseColor: primaryBase,
                  highlightColor: primaryHighlight,
                  child: Container(
                    width: 200,
                    height: 52,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(18),
                        topRight: Radius.circular(18),
                        bottomLeft: Radius.circular(18),
                        bottomRight: Radius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // 4. Outgoing follow-up bubble
              Align(
                alignment: Alignment.centerRight,
                child: Shimmer.fromColors(
                  baseColor: primaryBase,
                  highlightColor: primaryHighlight,
                  child: Container(
                    width: 140,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(18),
                        topRight: Radius.circular(4),
                        bottomLeft: Radius.circular(18),
                        bottomRight: Radius.circular(18),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 5. Incoming bubble with attachment card skeleton
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Shimmer.fromColors(
                    baseColor: baseGrey,
                    highlightColor: highlightGrey,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Shimmer.fromColors(
                    baseColor: baseGrey,
                    highlightColor: highlightGrey,
                    child: Container(
                      width: 210,
                      height: 130,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 6. Outgoing short bubble
              Align(
                alignment: Alignment.centerRight,
                child: Shimmer.fromColors(
                  baseColor: primaryBase,
                  highlightColor: primaryHighlight,
                  child: Container(
                    width: 170,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.all(Radius.circular(18)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Sleek floating "Loading conversation..." badge
        Positioned(
          left: 0,
          right: 0,
          bottom: 24,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.18),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Loading conversation...',
                    style: AppTextStyles.subtitleRegular.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Mini top loader shown when the user scrolls near the top to load older messages.
class SleekChatOlderMessagesLoader extends StatelessWidget {
  const SleekChatOlderMessagesLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.16),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Loading older messages...',
                style: AppTextStyles.subtitleRegular.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A subtle banner displayed at the very top of the chat history once all
/// past messages have been retrieved (no more older messages).
class SleekChatBeginningHeader extends StatelessWidget {
  const SleekChatBeginningHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F3F7),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFE2E6EE),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_clock_outlined,
                size: 13,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                'Beginning of conversation',
                style: AppTextStyles.subtitleRegular.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
