import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/model/meeting_model.dart';
import 'package:filter_housing_management_app/src/modules/meetings/controller/meeting_controller.dart';
import 'package:filter_housing_management_app/src/modules/meetings/view/meeting_details.dart';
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
  @override
  Widget build(BuildContext context) {
    final meetingNotifier = ref.read(meetingControllerProvider.notifier);

    return Scaffold(
        appBar: AppBar(
          title: const Text('Meetings'),
        ),
        body: StreamBuilder<QuerySnapshot>(
            stream: meetingNotifier.getMeetings,
            builder:
                ((BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
              if (snapshot.hasData) {
                List<Meeting> meetings = [];

                for (var data in snapshot.data!.docs) {
                  data.data();

                  meetings.add(
                      Meeting.fromMap(data.data() as Map<String, dynamic>));
                }

                meetings.sort((a, b) => a.startDate.compareTo(b.startDate));

                return meetings.isEmpty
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
                          final date = meetings.sortList()[index].keys.first;
                          final meetingList = meetings.sortList()[index][date];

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
                                    padding: EdgeInsets.only(left: 4.w),
                                    child: Text(
                                      date,
                                      style: AppTextStyles.cardTitle.copyWith(
                                        color: AppColors.greyText,
                                      ),
                                    ),
                                  ),
                                  Column(
                                    children: meetingList!.map((meeting) {
                                      return InkWell(
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  MeetingDetails(
                                                model: meeting,
                                              ),
                                            ),
                                          );
                                        },
                                        child: Padding(
                                          padding: EdgeInsets.only(
                                              top: 1.2.h,
                                              left: 3.w,
                                              right: 3.w,
                                              bottom: 0.3.h),
                                          child: Row(
                                            children: [
                                              Container(
                                                height: 45,
                                                width: 45,
                                                padding:
                                                    const EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                                child: SvgPicture.asset(
                                                  AppAssets.addEstate,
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
                                                    meeting.topic,
                                                    style: AppTextStyles
                                                        .estateInfoCardText,
                                                  ),
                                                  Text(
                                                    meeting.createdAt
                                                        .getTimeInAmAndPm(),
                                                    style: AppTextStyles
                                                        .cardTitle
                                                        .copyWith(
                                                      fontSize: 10.sp,
                                                      color: AppColors.greyText,
                                                    ),
                                                  ),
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
            })));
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
        )),
      ),
    );
  }
}
