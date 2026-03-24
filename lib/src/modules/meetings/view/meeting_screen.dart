import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/model/meeting_model.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/meetings/controller/meeting_controller.dart';
import 'package:filter_housing_management_app/src/modules/meetings/view/meeting_details.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sizer/sizer.dart';

import '../../../common/colors.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class MeetingScreen extends ConsumerStatefulWidget {
  const MeetingScreen({super.key});

  @override
  ConsumerState<MeetingScreen> createState() => _MeetingScreenState();
}

class _MeetingScreenState extends ConsumerState<MeetingScreen> {
  final Set<String> _expandedDates = {};
  // read user role from provider
  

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
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => MeetingDetails(model: meeting)),
          ),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 1.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ── Icon bubble ────────────────────────────────
                Container(
                  width: 10.5.w,
                  height: 10.5.w,
                  decoration: BoxDecoration(
                    color: AppColors.tealLight,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.teal.withOpacity(0.35)),
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      AppAssets.addEstate,
                      width: 4.w,
                      height: 4.w,
                      color: AppColors.teal,
                    ),
                  ),
                ),
                SizedBox(width: 3.w),

                // ── Content ────────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meeting.topic,
                        style: TextStyle(
                            fontSize: 12.rf,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.3),
                      ),
                      SizedBox(height: 0.3.h),
                      Text(
                        meeting.createdAt.getTimeInAmAndPm(),
                        style: TextStyle(
                            fontSize: 10.rf,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),

                // ── Chevron ────────────────────────────────────
                Icon(Icons.chevron_right_rounded,
                    color: AppColors.textMuted, size: 5.w),
              ],
            ),
          ),
        ),
      );

      if (i != meetings.length - 1) {
        children
            .add(FadingDivider(horizontalPadding: 0, verticalPadding: 0.3.h));
      }
    }

    return children;
  }

  @override
  Widget build(BuildContext context) {
    final meetingNotifier = ref.read(meetingControllerProvider.notifier);
    // final user = ref.read(userProvider);
    final isMember = ref.read(isMemberProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
        title: 'MEETINGS',
        subtitle: 'Community Calender',
        onBackPressed: () => Navigator.pop(context),
      ),
      body: FeatureAccessGuard(
        feature: FeatureName.meetings,
        isMember: isMember,
        child: StreamBuilder<QuerySnapshot>(
          stream: meetingNotifier.getMeetings,
          builder:
              (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
            if (snapshot.hasData) {
              List<Meeting> meetings = snapshot.data!.docs
                  .map((d) => Meeting.fromMap(d.data() as Map<String, dynamic>))
                  .toList()
                ..sort((a, b) => a.startDate.compareTo(b.startDate));

              return Column(
                children: [
                  // ── Info banner ──────────────────────────────
                  ScreenNote(
                    text:
                        'View upcoming and past meetings. Tap a meeting to see details.',
                    margin:
                        EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.2.h),
                  ),
                  Expanded(
                    child: meetings.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                            physics: const BouncingScrollPhysics(),
                            padding: EdgeInsets.only(top: 0.5.h, bottom: 3.h),
                            itemCount: meetings.sortList().length,
                            itemBuilder: (context, index) {
                              final date =
                                  meetings.sortList()[index].keys.first;
                              final meetingList =
                                  meetings.sortList()[index][date];
                              final isExpanded = _expandedDates.contains(date);
                              final hasMore = (meetingList?.length ?? 0) > 4;
                              final toShow = isExpanded
                                  ? meetingList
                                  : hasMore
                                      ? meetingList!.sublist(0, 4)
                                      : meetingList;

                              return Padding(
                                padding: EdgeInsets.symmetric(horizontal: 5.w),
                                child: Column(
                                  children: [
                                    SectionLabel(title: date),
                                    Container(
                                      margin: EdgeInsets.only(
                                          bottom: 1.8.h, top: 0.5.h),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius: BorderRadius.circular(16),
                                        border:
                                            Border.all(color: AppColors.border),
                                        //
                                      ),
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 3.5.w, vertical: 1.2.h),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // ── Meeting items ─────────────────────
                                          ..._buildMeetingItems(
                                              toShow ?? <Meeting>[]),

                                          // ── Overflow count ────────────────────
                                          if (!isExpanded && hasMore)
                                            InkWell(
                                              onTap: () =>
                                                  _toggleDateExpansion(date),
                                              child: Padding(
                                                padding:
                                                    EdgeInsets.only(top: 1.h),
                                                child: Center(
                                                  child: Text(
                                                    '+ ${meetingList!.length - 4} more',
                                                    style: TextStyle(
                                                        fontSize: 10.rf,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: AppColors.teal),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          if (isExpanded && hasMore)
                                            InkWell(
                                              onTap: () =>
                                                  _toggleDateExpansion(date),
                                              child: Padding(
                                                padding:
                                                    EdgeInsets.only(top: 1.h),
                                                child: Center(
                                                  child: Text(
                                                    'See less',
                                                    style: TextStyle(
                                                        fontSize: 10.rf,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: AppColors.teal),
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            } else if (snapshot.hasError) {
              return Center(
                  child: Text('ERROR ${snapshot.error}',
                      style: TextStyle(color: Colors.red.shade700)));
            } else {
              return const LoadingMeetingTile();
            }
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 18.w,
            height: 18.w,
            decoration: BoxDecoration(
                color: AppColors.tealLight,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.teal.withOpacity(0.3))),
            child:
                Icon(Icons.groups_2_outlined, size: 8.w, color: AppColors.teal),
          ),
          SizedBox(height: 2.h),
          Text('No meetings yet',
              style: TextStyle(
                  fontSize: 13.rf,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          SizedBox(height: 0.8.h),
          Text('Upcoming meetings will appear here',
              style:
                  TextStyle(fontSize: 10.rf, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

// ── Loading shimmer ────────────────────────────────────────────────────────────

class LoadingMeetingTile extends StatelessWidget {
  const LoadingMeetingTile({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
      child: Column(
        children: List.generate(3, (i) {
          return Container(
            margin: EdgeInsets.only(bottom: 1.8.h),
            padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.5.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE8EDF4)),
            ),
            child: Column(
              children: List.generate(3, (j) {
                return Shimmer.fromColors(
                  baseColor: Colors.grey.shade100,
                  highlightColor: Colors.grey.shade200,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 0.8.h),
                    child: Row(
                      children: [
                        CircleAvatar(
                            radius: 5.w, backgroundColor: Colors.white),
                        SizedBox(width: 3.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                  height: 12,
                                  width: 50.w,
                                  decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(6))),
                              SizedBox(height: 0.5.h),
                              Container(
                                  height: 10,
                                  width: 25.w,
                                  decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(6))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }
}
