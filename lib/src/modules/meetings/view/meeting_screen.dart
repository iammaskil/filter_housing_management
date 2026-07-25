import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/model/meeting_model.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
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
import 'package:filter_housing_management_app/src/common/widgets/app_date_picker_header.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as Utils;

// ── Screen ─────────────────────────────────────────────────────────────────────

class MeetingScreen extends ConsumerStatefulWidget {
  const MeetingScreen({super.key});

  @override
  ConsumerState<MeetingScreen> createState() => _MeetingScreenState();
}

class _MeetingScreenState extends ConsumerState<MeetingScreen> {
  final Set<String> _expandedDates = {};
  DateTime? _selectedDate;
  int _limit = 20;
  bool _isMoreLoading = false;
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
                      AppAssets.meetingBnb,
                      width: 4.w,
                      height: 4.w,
                      colorFilter: ColorFilter.mode(
                          AppColors.primary, BlendMode.srcIn),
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
          builder: (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
            if (snapshot.hasData) {
              List<Meeting> meetings = snapshot.data!.docs
                  .map((d) => Meeting.fromMap(d.data() as Map<String, dynamic>))
                  .toList()
                ..sort((a, b) => a.startDate.compareTo(b.startDate));

              if (_selectedDate != null) {
                meetings = meetings.where((m) {
                  final d = DateTime.tryParse(m.startDate) ?? DateTime.now();
                  return Utils.isSameDay(d, _selectedDate!);
                }).toList();
              }

              final hasMore = meetings.length > _limit;
              final paginatedMeetings = meetings.take(_limit).toList();
              final grouped = paginatedMeetings.sortList();

              return Column(
                children: [
                  AppDatePickerHeader(
                    selectedDate: _selectedDate,
                    allLabel: 'All Meetings',
                    onDateChanged: (newDate) {
                      setState(() {
                        _selectedDate = newDate;
                        _limit = 20;
                      });
                    },
                  ),
                  Expanded(
                    child: AppPaginatedListView<dynamic>(
                      customItemCount: grouped.length,
                      isLoading: false,
                      isMoreLoading: _isMoreLoading,
                      hasMore: hasMore,
                      onRefresh: () async {
                        ref.invalidate(meetingControllerProvider);
                      },
                      onLoadMore: () async {
                        if (hasMore && !_isMoreLoading) {
                          setState(() => _isMoreLoading = true);
                          await Future.delayed(
                              const Duration(milliseconds: 400));
                          if (mounted) {
                            setState(() {
                              _limit += 20;
                              _isMoreLoading = false;
                            });
                          }
                        }
                      },
                      emptyBuilder: (_) => _buildEmptyState(),
                      customItemBuilder: (context, index) {
                        final date = grouped[index].keys.first;
                        final meetingList = grouped[index][date];
                        final isExpanded = _expandedDates.contains(date);
                        final hasMoreThanFour = (meetingList?.length ?? 0) > 4;
                        final toShow = isExpanded
                            ? meetingList
                            : hasMoreThanFour
                                ? meetingList!.sublist(0, 4)
                                : meetingList;

                        return Column(
                          children: [
                            SectionLabel(title: date),
                            Container(
                              margin: EdgeInsets.only(
                                  bottom: 1.8.h, top: 0.5.h),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              padding: EdgeInsets.symmetric(
                                  horizontal: 3.5.w, vertical: 1.2.h),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  if (hasMoreThanFour)
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: GestureDetector(
                                        onTap: () => _toggleDateExpansion(date),
                                        child: Container(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 2.5.w, vertical: 0.5.h),
                                          margin: EdgeInsets.only(bottom: 0.3.h),
                                          decoration: BoxDecoration(
                                            color: AppColors.teal.withValues(alpha: 0.08),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                isExpanded ? 'See less' : 'See more',
                                                style: TextStyle(
                                                  fontSize: 9.5.rf,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.teal,
                                                ),
                                              ),
                                              SizedBox(width: 0.8.w),
                                              Icon(
                                                isExpanded
                                                    ? Icons.keyboard_arrow_up_rounded
                                                    : Icons.keyboard_arrow_down_rounded,
                                                color: AppColors.teal,
                                                size: 13,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ..._buildMeetingItems(
                                      toShow ?? <Meeting>[]),
                                  if (!isExpanded && hasMoreThanFour)
                                    Padding(
                                      padding: EdgeInsets.only(top: 0.8.h),
                                      child: Center(
                                        child: GestureDetector(
                                          onTap: () => _toggleDateExpansion(date),
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                                horizontal: 3.w, vertical: 0.7.h),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF4F7FB),
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              '+${meetingList!.length - 4} more',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textMuted,
                                                fontSize: 10.rf,
                                              ),
                                            ),
                                          ),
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
            child: Center(
              child: SvgPicture.asset(
                AppAssets.meetingBnb,
                colorFilter:
                    ColorFilter.mode(AppColors.primary, BlendMode.srcIn),
                width: 8.w,
                height: 8.w,
              ),
            ),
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
