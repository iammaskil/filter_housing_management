import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/polls.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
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
      appBar:
          AppBar(title: Text('Poll Result', style: AppTextStyles.appBarTitle)),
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
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 5.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ScreenNote(
                        text: 'See poll results and option percentages.'),
                    Text(
                      'Closes ${poll.createdAt.formatDateExt()}',
                      style: AppTextStyles.hintText,
                    ),
                    Visibility(
                      visible: poll.imageUrl!.isNotEmpty,
                      child: Column(
                        children: [
                          2.sH(),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: SizedBox(
                              height: 18.h,
                              width: double.infinity,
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
                      ),
                    ),
                    2.sH(),
                    Text(
                      poll.question,
                      style: AppTextStyles.cardTitle,
                    ),
                    2.sH(),
                    Column(
                      children: List.generate(poll.options.length, (index) {
                        num percentage;
                        if (poll.totalVotes() == 0) {
                          percentage = 0;
                        } else {
                          percentage =
                              (poll.options[index].votes / poll.totalVotes()) *
                                  100.0;
                          print("Percentage: $percentage");
                        }

                        return Padding(
                          padding: EdgeInsets.only(bottom: 2.h),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              height: 8.h,
                              child: Stack(
                                children: [
                                  Container(
                                    width: 95.w,
                                    decoration: BoxDecoration(
                                        color: AppColors.greyLight),
                                  ),
                                  Container(
                                    width: ((percentage / 100) * 95.w),
                                    decoration: BoxDecoration(
                                      color: AppColors.greyStroke,
                                    ),
                                  ),
                                  Align(
                                    alignment: Alignment.center,
                                    child: Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 5.w),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              poll.options[index].text,
                                              style: AppTextStyles.cardTitle,
                                            ),
                                          ),
                                          Text(
                                            '${percentage.floor()} %',
                                            style: AppTextStyles.cardTitle,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    )
                  ],
                ),
              ),
            );
          } else {
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 5.w),
              child: Column(
                children: [
                  2.sH(),
                  Shimmer.fromColors(
                    baseColor: Colors.grey.shade100,
                    highlightColor: Colors.grey.shade300,
                    child: Card(
                      color: Colors.grey,
                      child: SizedBox(
                        height: 20.h,
                        width: double.infinity,
                      ),
                    ),
                  ),
                  10.sH(),
                  ...List.generate(
                    3,
                    (index) => Column(
                      children: [
                        Shimmer.fromColors(
                          baseColor: Colors.grey.shade100,
                          highlightColor: Colors.grey.shade300,
                          child: Card(
                            color: Colors.grey,
                            child: SizedBox(
                              height: 8.h,
                              width: double.infinity,
                            ),
                          ),
                        ),
                        1.5.sH()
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
