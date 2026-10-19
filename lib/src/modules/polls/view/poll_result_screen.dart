import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/polls.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/full_screen_photo_viewer.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/modules/polls/controller/poll_controller.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sizer/sizer.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class PollResultScreen extends ConsumerWidget {
  final String id;
  const PollResultScreen(this.id, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pollNotifier = ref.read(pollControllerProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
          title: 'POLL RESULTS', subtitle: 'Community Vote Breakdown'),
      body: StreamBuilder(
        stream: pollNotifier.pollStream,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            final pollList = snapshot.data!.docs
                .map((d) => Poll.fromMap(d.data() as Map<String, dynamic>))
                .toList();
            final poll = pollList.firstWhere((e) => e.id == id);
            final totalVotes = poll.totalVotes();

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Meta strip ─────────────────────────────────
                  Container(
                    color: AppColors.surface,
                    padding:
                        EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.3.h),
                    child: Row(
                      children: [
                        // Closes pill
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 3.w, vertical: 0.6.h),
                          decoration: BoxDecoration(
                            color: AppColors.tealLight,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: AppColors.teal.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.access_time_rounded,
                                  size: 4.w, color: AppColors.teal),
                              SizedBox(width: 1.w),
                              Text(
                                'Closes ${poll.endDate.formatDateExt()}',
                                style: TextStyle(
                                    fontSize: 9.5.rf,
                                    color: AppColors.teal,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        // Votes pill
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 3.w, vertical: 0.6.h),
                          decoration: BoxDecoration(
                            color: AppColors.bgBase,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.people_outline_rounded,
                                  size: 4.w, color: AppColors.textSecondary),
                              SizedBox(width: 1.w),
                              Text(
                                totalVotes == 1
                                    ? '$totalVotes Vote'
                                    : '$totalVotes Votes',
                                style: TextStyle(
                                    fontSize: 9.5.rf,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, thickness: 1, color: AppColors.border),

                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 5.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Poll image
                        if (poll.imageUrl != null &&
                            poll.imageUrl!.isNotEmpty) ...[
                          SizedBox(height: 2.h),
                          GestureDetector(
                            onTap: () {
                              DateTime timestamp = DateTime.now();
                              try {
                                timestamp = DateTime.parse(poll.createdAt);
                              } catch (_) {}
                              FullScreenPhotoViewer.openGallery(
                                context,
                                imageUrls: [poll.imageUrl!],
                                description: poll.question,
                                timestamp: timestamp,
                              );
                            },
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: SizedBox(
                                    height: 20.h,
                                    width: double.infinity,
                                    child: CachedNetworkImage(
                                      imageUrl: poll.imageUrl!,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) =>
                                          const LoadingImage(),
                                      errorWidget: (_, __, ___) =>
                                          const Icon(Icons.error),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 10,
                                  bottom: 10,
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.5),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.zoom_out_map_rounded,
                                      size: 15,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        SizedBox(height: 2.5.h),

                        // Question
                        Text(
                          poll.question,
                          style: TextStyle(
                              fontSize: 14.rf,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              height: 1.3,
                              letterSpacing: -0.3),
                        ),
                        SizedBox(height: 2.h),

                        // Section label
                        SectionLabel(title: 'Results'),
                        SizedBox(height: 1.5.h),

                        // Options
                        ...List.generate(poll.options.length, (index) {
                          final pct = totalVotes == 0
                              ? 0.0
                              : (poll.options[index].votes / totalVotes) *
                                  100.0;
                          final isLeading = poll.options.isNotEmpty &&
                              poll.options[index].votes ==
                                  poll.options
                                      .map((o) => o.votes)
                                      .reduce((a, b) => a > b ? a : b) &&
                              totalVotes > 0;

                          return Container(
                            margin: EdgeInsets.only(bottom: 1.5.h),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: isLeading
                                      ? AppColors.teal.withValues(alpha: 0.4)
                                      : AppColors.border),
                              //
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: SizedBox(
                              height: 7.h,
                              child: Stack(
                                children: [
                                  // Progress fill
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 700),
                                    curve: Curves.easeOut,
                                    width: (pct / 100) *
                                        (MediaQuery.of(context).size.width -
                                            10.w),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          AppColors.teal.withValues(alpha: 0.15),
                                          AppColors.teal.withValues(alpha: 0.06)
                                        ],
                                      ),
                                    ),
                                  ),
                                  // Content
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 4.w, vertical: 2.5.h),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            poll.options[index].text,
                                            style: TextStyle(
                                              fontSize: 10.rf,
                                              fontWeight: isLeading
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: isLeading
                                                  ? AppColors.teal
                                                  : AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        // Percentage pill
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 2.5.w,
                                              vertical: 0.1.h),
                                          decoration: BoxDecoration(
                                            color: isLeading
                                                ? AppColors.teal
                                                : AppColors.bgBase,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                                color: isLeading
                                                    ? AppColors.teal
                                                    : AppColors.border),
                                          ),
                                          child: Text(
                                            '${pct.floor()}%',
                                            style: TextStyle(
                                              fontSize: 10.rf,
                                              fontWeight: FontWeight.w800,
                                              color: isLeading
                                                  ? Colors.white
                                                  : AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        SizedBox(height: 3.h),
                      ],
                    ),
                  ),
                ],
              ),
            );
          } else {
            // Shimmer skeleton
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 5.w),
              child: Column(
                children: [
                  SizedBox(height: 2.h),
                  Shimmer.fromColors(
                    baseColor: Colors.grey.shade100,
                    highlightColor: Colors.grey.shade200,
                    child: Container(
                        height: 20.h,
                        width: double.infinity,
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16))),
                  ),
                  SizedBox(height: 2.h),
                  ...List.generate(
                      3,
                      (_) => Column(
                            children: [
                              Shimmer.fromColors(
                                baseColor: Colors.grey.shade100,
                                highlightColor: Colors.grey.shade200,
                                child: Container(
                                    height: 7.h,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius:
                                            BorderRadius.circular(14))),
                              ),
                              SizedBox(height: 1.5.h),
                            ],
                          )),
                ],
              ),
            );
          }
        },
      ),
    );
  }
}
