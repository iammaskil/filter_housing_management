import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/polls.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/modules/polls/controller/poll_controller.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sizer/sizer.dart';

class PollResultScreen extends ConsumerWidget {
  final String id;
  const PollResultScreen(this.id, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pollNotifier = ref.read(pollControllerProvider.notifier);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text('Poll Results', style: AppTextStyles.appBarTitle),
      ),
      body: StreamBuilder(
        stream: pollNotifier.pollStream,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            List<Poll> pollList = [];
            for (var data in snapshot.data!.docs) {
              final poll = Poll.fromMap(data.data() as Map<String, dynamic>);
              pollList.add(poll);
            }

            Poll poll = pollList.firstWhere(
              (element) => element.id == id,
            );

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Card
                  Container(
                    width: double.infinity,
                    padding:
                        EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 3.w,
                                vertical: 0.8.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.access_time,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                  SizedBox(width: 1.w),
                                  Text(
                                    'Closes ${poll.createdAt.formatDateExt()}',
                                    style: AppTextStyles.hintText.copyWith(
                                      fontSize: 11,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 3.w,
                                vertical: 0.8.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.people_outline,
                                    size: 14,
                                    color: Colors.grey.shade700,
                                  ),
                                  SizedBox(width: 1.w),
                                  Text(
                                    '${poll.totalVotes()} votes',
                                    style: AppTextStyles.hintText.copyWith(
                                      fontSize: 11,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Content
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 5.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (poll.imageUrl!.isNotEmpty) ...[
                          3.sH(),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              height: 20.h,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.08),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: CachedNetworkImage(
                                imageUrl: poll.imageUrl!,
                                fit: BoxFit.cover,
                                placeholder: (context, url) =>
                                    const LoadingImage(),
                                errorWidget: (context, url, error) =>
                                    const Icon(Icons.error),
                              ),
                            ),
                          ),
                        ],
                        3.sH(),
                        Text(
                          poll.question,
                          style: AppTextStyles.cardTitle.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        3.sH(),
                        // Options with results
                        Column(
                          children: List.generate(poll.options.length, (index) {
                            num percentage;
                            if (poll.totalVotes() == 0) {
                              percentage = 0;
                            } else {
                              percentage = (poll.options[index].votes /
                                      poll.totalVotes()) *
                                  100.0;
                            }

                            return Container(
                              margin: EdgeInsets.only(bottom: 2.h),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  height: 7.h,
                                  child: Stack(
                                    children: [
                                      // Background
                                      Container(
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                        ),
                                      ),
                                      // Progress bar
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 600),
                                        curve: Curves.easeOut,
                                        width: (percentage / 100) * 90.w,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              AppColors.primary
                                                  .withOpacity(0.2),
                                              AppColors.primary
                                                  .withOpacity(0.1),
                                            ],
                                          ),
                                        ),
                                      ),
                                      // Content
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 4.w, vertical: 2.h),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                poll.options[index].text,
                                                style: AppTextStyles.cardTitle
                                                    .copyWith(
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 2.5.w,
                                                vertical: 0.6.h,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.primary,
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                '${percentage.floor()}%',
                                                style: AppTextStyles.cardTitle
                                                    .copyWith(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        2.sH(),
                      ],
                    ),
                  ),
                ],
              ),
            );
          } else {
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 5.w),
              child: Column(
                children: [
                  3.sH(),
                  Shimmer.fromColors(
                    baseColor: Colors.grey.shade100,
                    highlightColor: Colors.grey.shade300,
                    child: Container(
                      height: 20.h,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  3.sH(),
                  ...List.generate(
                    3,
                    (index) => Column(
                      children: [
                        Shimmer.fromColors(
                          baseColor: Colors.grey.shade100,
                          highlightColor: Colors.grey.shade300,
                          child: Container(
                            height: 7.h,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.grey,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        2.sH()
                      ],
                    ),
                  )
                ],
              ),
            );
          }
        },
      ),
    );
  }
}
