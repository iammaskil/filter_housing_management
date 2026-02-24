import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/model/meeting_model.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart'; // Add this import
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/meetings/controller/meeting_controller.dart';
import 'package:filter_housing_management_app/src/modules/meetings/view/meeting_details.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sizer/sizer.dart';

import '../../../common/colors.dart';
import '../../../common/theme/text_style.dart';

class MeetingScreen extends ConsumerStatefulWidget {
  const MeetingScreen({super.key});

  @override
  ConsumerState<MeetingScreen> createState() => _MeetingScreenState();
}

class _MeetingScreenState extends ConsumerState<MeetingScreen> {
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

  List<Widget> _buildMeetingItems(List<Meeting> meetings) {
    final List<Widget> children = [];

    for (int i = 0; i < meetings.length; i++) {
      final meeting = meetings[i];

      children.add(
        InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => MeetingDetails(
                  model: meeting,
                ),
              ),
            );
          },
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: 1.2.h,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Dot indicator (you can customize this if meetings have a viewed status)
                Container(
                  margin: EdgeInsets.only(
                    right: 3.w,
                    top: 1.h,
                  ),
                  height: 10,
                  width: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors
                        .transparent, // Change this if you add a viewed status
                  ),
                ),
                // Meeting icon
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
                    AppAssets.addEstate,
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(width: 3.w),
                // Meeting content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meeting.topic,
                        style: AppTextStyles.estateInfoCardText.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 0.5.h),
                      Text(
                        meeting.createdAt.getTimeInAmAndPm(),
                        style: AppTextStyles.smallLabel.copyWith(
                          color: AppColors.greyText,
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

      if (i != meetings.length - 1) {
        children.add(
          FadingDivider(horizontalPadding: 3.w, verticalPadding: 0.8.h),
        );
      }
    }

    return children;
  }

  @override
  Widget build(BuildContext context) {
    final meetingNotifier = ref.read(meetingControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text('Meetings', style: AppTextStyles.appBarTitle),
      ),
      body: FeatureAccessGuard(
        feature: FeatureName.meetings,
        child: StreamBuilder<QuerySnapshot>(
          stream: meetingNotifier.getMeetings,
          builder:
              ((BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
            if (snapshot.hasData) {
              List<Meeting> meetings = [];

              for (var data in snapshot.data!.docs) {
                meetings
                    .add(Meeting.fromMap(data.data() as Map<String, dynamic>));
              }

              meetings.sort((a, b) => a.startDate.compareTo(b.startDate));

              return Column(
                children: [
                  const ScreenNote(
                      text:
                          'View upcoming and past meetings. Tap a meeting to see details.'),
                  Expanded(
                    child: meetings.isEmpty
                        ? Center(
                            child: Text(
                              'No meetings found',
                              style: AppTextStyles.cardTitle,
                            ),
                          )
                        : ListView.builder(
                            physics: const BouncingScrollPhysics(),
                            itemCount: meetings.sortList().length,
                            itemBuilder: (context, index) {
                              final date =
                                  meetings.sortList()[index].keys.first;
                              final meetingList =
                                  meetings.sortList()[index][date];

                              final bool isExpanded =
                                  _expandedDates.contains(date);
                              final bool hasMoreThanFour =
                                  (meetingList?.length ?? 0) > 4;

                              final meetingsToShow = isExpanded
                                  ? meetingList
                                  : hasMoreThanFour
                                      ? meetingList!.sublist(0, 4)
                                      : meetingList;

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
                                              date,
                                              style: AppTextStyles.cardTitle
                                                  .copyWith(
                                                color: AppColors.greyText,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            if (hasMoreThanFour)
                                              InkWell(
                                                onTap: () =>
                                                    _toggleDateExpansion(date),
                                                child: Text(
                                                  isExpanded
                                                      ? 'See less'
                                                      : 'See more',
                                                  style:
                                                      AppTextStyles.textButton,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        children: _buildMeetingItems(
                                          meetingsToShow ?? <Meeting>[],
                                        ),
                                      ),
                                      if (!isExpanded && hasMoreThanFour)
                                        Padding(
                                          padding: EdgeInsets.only(top: 0.8.h),
                                          child: Center(
                                            child: Text(
                                              '+ ${meetingList!.length - 4} more meetings',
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
    );
  }
}

class LoadingMeetingTile extends StatelessWidget {
  const LoadingMeetingTile({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 5.w),
        child: Column(
          children: List.generate(
            10,
            (index) => Shimmer.fromColors(
              baseColor: Colors.grey.shade100,
              highlightColor: Colors.grey.shade300,
              child: ListTile(
                leading: const CircleAvatar(),
                title: Container(
                  height: 10,
                  color: Colors.red,
                ),
                subtitle: Container(
                  height: 10,
                  color: Colors.red,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
