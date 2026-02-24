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
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import '../../meetings/view/meeting_screen.dart';

class PollScreen extends ConsumerStatefulWidget {
  const PollScreen({super.key});

  @override
  ConsumerState<PollScreen> createState() => _PollScreenState();
}

class _PollScreenState extends ConsumerState<PollScreen> {
  final Set<String> _expandedDates = {};

  void _toggleDateExpansion(String date) {
    setState(() {
      if (_expandedDates.contains(date)) {
        _expandedDates.remove(date);
      } else {
        _expandedDates.add(date);
      }
    });
  }

  List<Widget> _buildPollItems(List<Poll> polls, dynamic pollNotifier) {
    final List<Widget> children = [];

    for (int i = 0; i < polls.length; i++) {
      final poll = polls[i];
      var date = DateTime.parse(poll.endDate);
      final now = DateTime.now();

      bool userHasViewed = poll.usersViewed.contains(
        ref.read(userProvider).user.value!.uid,
      );

      children.add(
        InkWell(
          onTap: () {
            bool userHasVoted = poll.usersVotedId.any(
              (pollId) => pollId == ref.read(userProvider).user.value!.uid,
            );

            if (!userHasViewed) {
              pollNotifier.addUserToViewedUsersList(
                pollId: poll.id,
                userId: ref.read(userProvider).user.value!.uid,
              );
            }

            if (userHasVoted || date.isBefore(now)) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => PollResultScreen(poll.id),
                ),
              );
            } else {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => PollSelectionPage(poll: poll),
                ),
              );
            }
          },
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: 1.h,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Dot indicator for unread polls
                Container(
                  margin: EdgeInsets.only(
                    right: 3.w,
                    top: 1.h,
                  ),
                  height: 10,
                  width: 10,
                  decoration: BoxDecoration(
                    color:
                        userHasViewed ? Colors.transparent : AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                // Poll icon
                Container(
                  height: 45,
                  width: 45,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: SvgPicture.asset(
                    AppAssets.poll,
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(width: 3.w),
                // Poll content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        poll.question,
                        style: AppTextStyles.estateInfoCardText.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 0.5.h),
                      date.isBefore(now)
                          ? Text('Ended',
                              style: AppTextStyles.cardTitle
                                  .copyWith(color: AppColors.error))
                          : Text('Ongoing',
                              style: AppTextStyles.cardTitle
                                  .copyWith(color: AppColors.primary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      if (i != polls.length - 1) {
        children.add(
          FadingDivider(horizontalPadding: 3.w, verticalPadding: 0.8.h),
        );
      }
    }

    return children;
  }

  @override
  Widget build(BuildContext context) {
    final pollNotifier = ref.read(pollControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text('Poll', style: AppTextStyles.appBarTitle),
      ),
      body: FeatureAccessGuard(
        feature: FeatureName.polls,
        child: SafeArea(
          child: StreamBuilder<QuerySnapshot>(
            stream: pollNotifier.pollStream,
            builder:
                ((BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
              if (snapshot.hasData) {
                List<Poll> polls = [];

                for (var data in snapshot.data!.docs) {
                  polls.add(Poll.fromMap(data.data() as Map<String, dynamic>));
                }

                polls.sort((a, b) => a.createdAt.compareTo(b.createdAt));

                return Column(
                  children: [
                    const ScreenNote(
                        text:
                            'Participate in polls and view ongoing or ended polls.'),
                    Expanded(
                      child: polls.isEmpty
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
                                final dateKey =
                                    polls.sortList()[index].keys.first;
                                final pollList =
                                    polls.sortList()[index][dateKey];

                                final bool isExpanded =
                                    _expandedDates.contains(dateKey);
                                final bool hasMoreThanFour =
                                    (pollList?.length ?? 0) > 4;

                                final pollsToShow = isExpanded
                                    ? pollList
                                    : hasMoreThanFour
                                        ? pollList!.sublist(0, 4)
                                        : pollList;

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
                                          color: Colors.black.withOpacity(0.08),
                                          offset: const Offset(0, 2),
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                    margin: EdgeInsets.only(
                                        bottom: 1.8.h, top: 0.5.h),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 3.w,
                                      vertical: 1.h,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        1.sH(),
                                        Padding(
                                          padding: EdgeInsets.only(
                                            left: 2.w,
                                            bottom: 1.2.h,
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                dateKey,
                                                style: AppTextStyles.cardTitle
                                                    .copyWith(
                                                  color: AppColors.greyText,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              if (hasMoreThanFour)
                                                InkWell(
                                                  onTap: () =>
                                                      _toggleDateExpansion(
                                                          dateKey),
                                                  child: Text(
                                                    isExpanded
                                                        ? 'See less'
                                                        : 'See more',
                                                    style: AppTextStyles
                                                        .textButton,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          children: _buildPollItems(
                                            pollsToShow ?? <Poll>[],
                                            pollNotifier,
                                          ),
                                        ),
                                        if (!isExpanded && hasMoreThanFour)
                                          Padding(
                                            padding:
                                                EdgeInsets.only(top: 0.8.h),
                                            child: Center(
                                              child: Text(
                                                '+ ${pollList!.length - 4} more polls',
                                                style: AppTextStyles.smallLabel
                                                    .copyWith(
                                                  color: AppColors.primary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              } else if (snapshot.hasError) {
                return Text('ERROR ${snapshot.error}');
              } else {
                return const LoadingMeetingTile();
              }
            }),
          ),
        ),
      ),
    );
  }
}
