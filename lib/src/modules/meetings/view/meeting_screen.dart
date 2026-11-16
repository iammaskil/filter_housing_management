import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/model/meeting_model.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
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

import '../../../common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_date_picker_header.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as utils;
import 'package:intl/intl.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class MeetingScreen extends ConsumerStatefulWidget {
  const MeetingScreen({super.key});

  @override
  ConsumerState<MeetingScreen> createState() => _MeetingScreenState();
}

class _MeetingScreenState extends ConsumerState<MeetingScreen> {
  DateTime? _selectedDate;
  int _limit = 20;
  bool _isMoreLoading = false;
  bool _showDatePicker = true;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_MeetingListItem> _buildFlatItems(List<Meeting> meetings) {
    final grouped = meetings.sortList();
    final List<_MeetingListItem> items = [];
    for (int g = 0; g < grouped.length; g++) {
      final date = grouped[g].keys.first;
      final list = grouped[g][date] ?? [];
      items.add(_MeetingDateHeaderItem(date: date, isFirst: g == 0));
      for (int i = 0; i < list.length; i++) {
        items.add(_MeetingEntryItem(
          meeting: list[i],
          isFirstInGroup: i == 0,
          isLastInGroup: i == list.length - 1,
        ));
      }
    }
    return items;
  }

  Widget _buildMeetingEntry(
    BuildContext context,
    Meeting meeting, {
    required bool isFirstInGroup,
    required bool isLastInGroup,
  }) {
    BorderRadius borderRadius = BorderRadius.zero;
    BoxBorder border;
    EdgeInsets margin = EdgeInsets.zero;

    if (isFirstInGroup && isLastInGroup) {
      borderRadius = BorderRadius.circular(16);
      border = Border.all(color: AppColors.border);
      margin = const EdgeInsets.only(bottom: 12);
    } else if (isFirstInGroup) {
      borderRadius = const BorderRadius.vertical(top: Radius.circular(16));
      border = Border(
        top: BorderSide(color: AppColors.border),
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
    } else if (isLastInGroup) {
      borderRadius = const BorderRadius.vertical(bottom: Radius.circular(16));
      border = Border(
        bottom: BorderSide(color: AppColors.border),
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
      margin = const EdgeInsets.only(bottom: 12);
    } else {
      border = Border(
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: borderRadius,
        border: border,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => MeetingDetails(model: meeting)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // ── Icon bubble ────────────────────────────────
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.tealLight,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppColors.teal.withValues(alpha: 0.35)),
                      ),
                      child: Center(
                        child: SvgPicture.asset(
                          AppAssets.meetingBnb,
                          width: 18,
                          height: 18,
                          colorFilter: ColorFilter.mode(
                              AppColors.primary, BlendMode.srcIn),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // ── Content ────────────────────────────────────
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  meeting.topic,
                                  style: AppTextStyles.subtitleRegular,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (meeting.isInProgress) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD1FAE5),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.radio_button_checked,
                                          size: 9, color: Color(0xFF16A34A)),
                                      const SizedBox(width: 3),
                                      Text(
                                        'In Progress',
                                        style: AppTextStyles.subtitleRegular.copyWith(
                                          color: const Color(0xFF16A34A),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            meeting.createdAt.getTimeInAmAndPm(),
                            style: AppTextStyles.subtitleRegular.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── Chevron ────────────────────────────────────
                    Icon(Icons.chevron_right_rounded,
                        color: AppColors.textMuted, size: 20),
                  ],
                ),
              ),
            ),
            if (!isLastInGroup)
              FadingDivider(horizontalPadding: 0, verticalPadding: 0),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meetingNotifier = ref.read(meetingControllerProvider.notifier);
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
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: child,
                    );
                  },
                  child: _showDatePicker
                      ? KeyedSubtree(
                          key: const ValueKey('housing_meeting_date_picker_header'),
                          child: AppDatePickerHeader(
                            selectedDate: _selectedDate,
                            allLabel: 'All Meetings',
                            lastDate:
                                DateTime.now().add(const Duration(days: 365)),
                            onDateChanged: (newDate) {
                              setState(() {
                                _selectedDate = newDate;
                                _limit = 20;
                              });
                            },
                            trailing: GestureDetector(
                              onTap: () {
                                setState(() => _showDatePicker = false);
                              },
                              child: Tooltip(
                                message: 'Switch to Search',
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _searchQuery.isNotEmpty
                                        ? AppColors.tealLight
                                        : AppColors.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _searchQuery.isNotEmpty
                                          ? AppColors.teal
                                          : AppColors.border,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.search_rounded,
                                        size: 16,
                                        color: _searchQuery.isNotEmpty
                                            ? AppColors.teal
                                            : AppColors.textMuted,
                                      ),
                                      if (_searchQuery.isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        ConstrainedBox(
                                          constraints:
                                              const BoxConstraints(maxWidth: 80),
                                          child: Text(
                                            _searchQuery,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTextStyles.titleRegular
                                                .copyWith(color: AppColors.teal),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      : KeyedSubtree(
                          key: const ValueKey('housing_meeting_search_bar_header'),
                          child: Container(
                            color: AppColors.bgBase,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: AppTextFormField(
                                    controller: _searchController,
                                    hint: 'Search by topic, summary, venue...',
                                    borderRadius: 12,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    prefixIcon: Padding(
                                      padding:
                                          const EdgeInsets.only(left: 12, right: 8),
                                      child: Icon(
                                        Icons.search_rounded,
                                        color: AppColors.textMuted,
                                        size: 20,
                                      ),
                                    ),
                                    prefixIconConstraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 20,
                                    ),
                                    suffixIcon:
                                        _searchController.text.isNotEmpty
                                            ? IconButton(
                                                onPressed: () {
                                                  _searchController.clear();
                                                  utils.closeKeyboard(context);
                                                  setState(() {
                                                    _searchQuery = '';
                                                    _limit = 20;
                                                  });
                                                },
                                                icon: Icon(
                                                  Icons.close_rounded,
                                                  size: 18,
                                                  color: AppColors.textMuted,
                                                ),
                                              )
                                            : null,
                                    onChanged: (val) {
                                      setState(() {
                                        _searchQuery = val;
                                        _limit = 20;
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () {
                                    utils.closeKeyboard(context);
                                    setState(() => _showDatePicker = true);
                                  },
                                  child: Tooltip(
                                    message: 'Filter by Date',
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _selectedDate != null
                                            ? AppColors.tealLight
                                            : AppColors.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: _selectedDate != null
                                              ? AppColors.teal
                                              : AppColors.border,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.calendar_today_rounded,
                                            size: 16,
                                            color: _selectedDate != null
                                                ? AppColors.teal
                                                : AppColors.textMuted,
                                          ),
                                          if (_selectedDate != null) ...[
                                            const SizedBox(width: 6),
                                            Text(
                                              utils.isSameDay(
                                                      _selectedDate!,
                                                      DateTime.now())
                                                  ? 'Today'
                                                  : DateFormat('MMM d')
                                                      .format(_selectedDate!),
                                              style: AppTextStyles.titleRegular
                                                  .copyWith(color: AppColors.teal),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
                Expanded(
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
                            return utils.isSameDay(d, _selectedDate!);
                          }).toList();
                        }

                        if (_searchQuery.trim().isNotEmpty) {
                          final q = _searchQuery.trim().toLowerCase();
                          meetings = meetings.where((m) {
                            final topic = m.topic.toLowerCase();
                            final summary = m.meetingSummary.toLowerCase();
                            final venue = m.venue.toLowerCase();
                            return topic.contains(q) ||
                                summary.contains(q) ||
                                venue.contains(q);
                          }).toList();
                        }

                        final hasMore = meetings.length > _limit;
                        final paginatedMeetings = meetings.take(_limit).toList();
                        final flatItems = _buildFlatItems(paginatedMeetings);

                        return AppPaginatedListView<_MeetingListItem>(
                          customItemCount: flatItems.length,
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
                                  const Duration(milliseconds: 200));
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
                            final item = flatItems[index];
                            if (item is _MeetingDateHeaderItem) {
                              return Padding(
                                padding: EdgeInsets.only(
                                  top: item.isFirst ? 4 : 16,
                                  bottom: 8,
                                ),
                                child: SectionLabel(title: item.date),
                              );
                            } else if (item is _MeetingEntryItem) {
                              return _buildMeetingEntry(
                                context,
                                item.meeting,
                                isFirstInGroup: item.isFirstInGroup,
                                isLastInGroup: item.isLastInGroup,
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        );
                      } else if (snapshot.hasError) {
                        return Center(
                            child: Text('ERROR ${snapshot.error}',
                                style: AppTextStyles.subtitleRegular.copyWith(color: Colors.red.shade700)));
                      } else {
                        return AppShimmer(
                            child: AppShimmer.groupedList(
                                dynamicTilesPerGroup: [1, 4, 3]));
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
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
            width: 72,
            height: 72,
            decoration: BoxDecoration(
                color: AppColors.tealLight,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.teal.withValues(alpha: 0.3))),
            child: Center(
              child: SvgPicture.asset(
                AppAssets.meetingBnb,
                colorFilter:
                    ColorFilter.mode(AppColors.primary, BlendMode.srcIn),
                width: 32,
                height: 32,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty
                ? 'No meetings match "$_searchQuery"'
                : _selectedDate == null
                    ? 'No meetings yet'
                    : 'No meetings on this date',
            style: AppTextStyles.titleRegular,
          ),
          const SizedBox(height: 6),
          Text(
            _searchQuery.isNotEmpty
                ? 'Try a different search term or clear the filter'
                : 'Upcoming meetings will appear here',
            style: AppTextStyles.subtitleRegular,
          ),
        ],
      ),
    );
  }
}

sealed class _MeetingListItem {}

class _MeetingDateHeaderItem extends _MeetingListItem {
  final String date;
  final bool isFirst;
  _MeetingDateHeaderItem({required this.date, required this.isFirst});
}

class _MeetingEntryItem extends _MeetingListItem {
  final Meeting meeting;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  _MeetingEntryItem({
    required this.meeting,
    required this.isFirstInGroup,
    required this.isLastInGroup,
  });
}

// ── Loading shimmer ────────────────────────────────────────────────────────────

class LoadingMeetingTile extends StatelessWidget {
  const LoadingMeetingTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Fake Date Picker Header
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Shimmer.fromColors(
                  baseColor: Colors.grey.shade100,
                  highlightColor: Colors.grey.shade200,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Shimmer.fromColors(
                baseColor: Colors.grey.shade100,
                highlightColor: Colors.grey.shade200,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fake Section Label
                Shimmer.fromColors(
                  baseColor: Colors.grey.shade100,
                  highlightColor: Colors.grey.shade200,
                  child: Container(
                    width: 120,
                    height: 16,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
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
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            border: j != 2
                                ? Border(
                                    bottom: BorderSide(
                                        color: Colors.grey.shade200))
                                : null,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                        height: 12,
                                        width: 180,
                                        decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(6))),
                                    const SizedBox(height: 4),
                                    Container(
                                        height: 10,
                                        width: 90,
                                        decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(6))),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
