import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/model/polls.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/polls/controller/poll_controller.dart';
import 'package:filter_housing_management_app/src/modules/polls/view/poll_result_screen.dart';
import 'package:filter_housing_management_app/src/modules/polls/view/poll_selection_page.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:sizer/sizer.dart';
import '../../../common/colors.dart';
import '../../../common/theme/text_style.dart';
import '../../meetings/view/meeting_screen.dart';

class PollScreen extends ConsumerWidget {
  const PollScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pollNotifier = ref.read(pollControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Poll'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: pollNotifier.pollStream,
        builder:
            ((BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
          if (snapshot.hasData) {
            List<Poll> polls = [];

            for (var data in snapshot.data!.docs) {
              data.data();

              polls.add(Poll.fromMap(data.data() as Map<String, dynamic>));
            }

            polls.sort((a, b) => a.createdAt.compareTo(b.createdAt));

            return polls.isEmpty
                ? Center(
                    child: Text(
                      'No polls found',
                      style: AppTextStyles.cardTitle,
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: polls.sortList().length,
                    itemBuilder: (context, index) {
                      final dateKey = polls.sortList()[index].keys.first;
                      final pollList = polls.sortList()[index][dateKey];

                      return Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 5.w,
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15),
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  offset: const Offset(0, 6),
                                  blurRadius: 15,
                                ),
                              ]),
                          margin: EdgeInsets.only(bottom: 1.5.h, top: 1.h),
                          padding: EdgeInsets.symmetric(
                            horizontal: 2.w,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              2.sH(),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 4.w),
                                child: Text(
                                  dateKey,
                                  style: AppTextStyles.cardTitle.copyWith(
                                    color: AppColors.greyText,
                                  ),
                                ),
                              ),
                              1.2.sH(),
                              Column(
                                children: pollList!.map((poll) {
                                  var date = DateTime.parse(poll.endDate);
                                  final now = DateTime.now();

                                

                                  bool userHasViewed =
                                      poll.usersViewed.contains(
                                    ref.read(userProvider).user.value!.uid,
                                  );

                             

                                  return InkWell(
                                    onTap: () {
                                      bool userHasVoted = poll.usersVotedId.any(
                                        (poll) =>
                                            poll ==
                                            ref
                                                .read(userProvider)
                                                .user
                                                .value!
                                                .uid,
                                      );

                                      if (!userHasViewed) {
                                        pollNotifier.addUserToViewedUsersList(
                                          pollId: poll.id,
                                          userId: ref
                                              .read(userProvider)
                                              .user
                                              .value!
                                              .uid,
                                        );
                                      }

                                      if (userHasVoted || date.isBefore(now)) {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                PollResultScreen(
                                                  poll.id,
                                                ),
                                          ),
                                        );
                                      } else {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                PollSelectionPage(
                                                  poll: poll,
                                                ),
                                          ),
                                        );
                                      }
                                    },
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                          right: 4.w, left: 1.w, bottom: 2.h),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          SizedBox(
                                            width: 1.w,
                                          ),
                                          Padding(
                                            padding: EdgeInsets.only(top: 1.h),
                                            child: Container(
                                              height: 10,
                                              width: 10,
                                              decoration: BoxDecoration(
                                                color: userHasViewed
                                                    ? Colors.transparent
                                                    : AppColors.primary,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: 3.w,
                                          ),
                                          Container(
                                            height: 45,
                                            width: 45,
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: AppColors.primary,
                                              ),
                                            ),
                                            child: SvgPicture.asset(
                                              AppAssets.poll,

                                              // ignore: deprecated_member_use
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          3.sW(),
                                          Expanded(
                                              child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                poll.question,
                                                style: AppTextStyles
                                                    .estateInfoCardText,
                                              ),
                                              date.isBefore(now)
                                                  ? Text('Ended',
                                                      style: AppTextStyles
                                                          .cardTitle
                                                          .copyWith(
                                                        // fontSize: 10.sp,
                                                        color: AppColors.error,
                                                      ))
                                                  : Text('Ongoing',
                                                      style: AppTextStyles
                                                          .cardTitle
                                                          .copyWith(
                                                        // fontSize: 10.sp,
                                                        color:
                                                            AppColors.primary,
                                                      )),
                                            ],
                                          ))
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              2.sH()
                            ],
                          ),
                        ),
                      );
                    },
                  );
          } else if (snapshot.hasError) {
            return Text('ERROR ${snapshot.error}');
          } else {
            return const LoadingMeetingTile();
          }
        }),
      ),
    );
  }
}
