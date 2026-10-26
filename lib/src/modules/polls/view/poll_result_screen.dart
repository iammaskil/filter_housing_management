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

// ── Screen ─────────────────────────────────────────────────────────────────────

class PollResultScreen extends ConsumerWidget {
  final String id;
  const PollResultScreen(this.id, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pollNotifier = ref.read(pollControllerProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: const CustomAppBar(
          title: 'POLL RESULTS', subtitle: 'Community Vote Breakdown'),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: StreamBuilder(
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        child: Row(
                          children: [
                            // Closes pill
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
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
                                      size: 16, color: AppColors.teal),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Closes ${poll.endDate.formatDateExt()}',
                                    style: TextStyle(
                                        fontSize: 10.rf,
                                        color: AppColors.teal,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            // Votes pill
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.bgBase,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.people_outline_rounded,
                                      size: 16, color: AppColors.textSecondary),
                                  const SizedBox(width: 6),
                                  Text(
                                    totalVotes == 1
                                        ? '$totalVotes Vote'
                                        : '$totalVotes Votes',
                                    style: TextStyle(
                                        fontSize: 10.rf,
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, thickness: 1, color: AppColors.border),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Poll image
                            if (poll.imageUrl != null &&
                                poll.imageUrl!.isNotEmpty) ...[
                              const SizedBox(height: 16),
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
                                      child: AspectRatio(
                                        aspectRatio: 16 / 9,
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
                            const SizedBox(height: 20),

                            // Question
                            Text(
                              poll.question,
                              style: TextStyle(
                                  fontSize: 15.rf,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                  height: 1.25,
                                  letterSpacing: -0.3),
                            ),
                            const SizedBox(height: 16),

                            // Section label
                            const SectionLabel(title: 'Results'),
                            const SizedBox(height: 12),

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
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: isLeading
                                          ? AppColors.teal.withValues(alpha: 0.4)
                                          : AppColors.border),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    return Stack(
                                      children: [
                                        // Progress fill
                                        Positioned.fill(
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: AnimatedContainer(
                                              duration:
                                                  const Duration(milliseconds: 700),
                                              curve: Curves.easeOut,
                                              width: (pct / 100) *
                                                  constraints.maxWidth,
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    AppColors.teal
                                                        .withValues(alpha: 0.15),
                                                    AppColors.teal
                                                        .withValues(alpha: 0.06)
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        // Content
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 16),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  poll.options[index].text,
                                                  style: TextStyle(
                                                    fontSize: 12.5.rf,
                                                    fontWeight: isLeading
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                    color: isLeading
                                                        ? AppColors.teal
                                                        : AppColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              // Percentage pill
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 4),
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
                                                    fontWeight: FontWeight.w700,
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
                                    );
                                  },
                                ),
                              );
                            }),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              } else {
                // Shimmer skeleton
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      Shimmer.fromColors(
                        baseColor: Colors.grey.shade100,
                        highlightColor: Colors.grey.shade200,
                        child: Container(
                            height: 180,
                            width: double.infinity,
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16))),
                      ),
                      const SizedBox(height: 16),
                      ...List.generate(
                          3,
                          (_) => Column(
                                children: [
                                  Shimmer.fromColors(
                                    baseColor: Colors.grey.shade100,
                                    highlightColor: Colors.grey.shade200,
                                    child: Container(
                                        height: 56,
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(14))),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                              )),
                    ],
                  ),
                );
              }
            },
          ),
        ),
      ),
    );
  }
}
