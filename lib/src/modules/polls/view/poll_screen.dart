import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/model/polls.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/polls/controller/poll_controller.dart';
import 'package:filter_housing_management_app/src/modules/polls/view/poll_result_screen.dart';
import 'package:filter_housing_management_app/src/modules/polls/view/poll_selection_page.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import '../../../common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:shimmer/shimmer.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_date_picker_header.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as utils;
import 'package:intl/intl.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class PollScreen extends ConsumerStatefulWidget {
  const PollScreen({super.key});

  @override
  ConsumerState<PollScreen> createState() => _PollScreenState();
}

class _PollScreenState extends ConsumerState<PollScreen> {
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

  List<_PollListItem> _buildFlatItems(List<Poll> polls) {
    final grouped = polls.sortList();
    final List<_PollListItem> items = [];
    for (int g = 0; g < grouped.length; g++) {
      final date = grouped[g].keys.first;
      final list = grouped[g][date] ?? [];
      items.add(_PollDateHeaderItem(date: date, isFirst: g == 0));
      for (int i = 0; i < list.length; i++) {
        items.add(_PollEntryItem(
          poll: list[i],
          isFirstInGroup: i == 0,
          isLastInGroup: i == list.length - 1,
        ));
      }
    }
    return items;
  }

  Widget _buildPollEntry(
    BuildContext context,
    Poll poll,
    dynamic pollNotifier, {
    required bool isFirstInGroup,
    required bool isLastInGroup,
  }) {
    final endDate = DateTime.parse(poll.endDate);
    final now = DateTime.now();
    final isEnded = endDate.isBefore(now);
    final currentUserId = ref.read(userProvider).user.value?.uid ?? '';
    final userHasViewed = poll.usersViewed.contains(currentUserId);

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
              onTap: () {
                final userHasVoted = poll.usersVotedId.any(
                  (id) => id == currentUserId,
                );
                if (!userHasViewed) {
                  pollNotifier.addUserToViewedUsersList(
                    pollId: poll.id,
                    userId: currentUserId,
                  );
                }
                if (userHasVoted || isEnded) {
                  Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => PollResultScreen(poll.id)));
                } else {
                  Navigator.of(context).push(MaterialPageRoute(
                       builder: (_) => PollSelectionPage(poll: poll)));
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // ── Unread dot ────────────────────────────────
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.only(right: 8),
                      height: 7,
                      width: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            userHasViewed ? Colors.transparent : AppColors.teal,
                      ),
                    ),

                    // ── Icon bubble ───────────────────────────────
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: isEnded ? AppColors.bgBase : AppColors.tealLight,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: isEnded
                                ? AppColors.border
                                : AppColors.teal.withValues(alpha: 0.35)),
                      ),
                      child: Center(
                        child: SvgPicture.asset(
                          AppAssets.poll,
                          width: 20,
                          height: 20,
                          colorFilter: ColorFilter.mode(
                            isEnded ? AppColors.textMuted : AppColors.teal,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // ── Content ───────────────────────────────────
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            poll.question,
                            style: AppTextStyles.titleRegular.copyWith(
                              fontWeight: userHasViewed
                                  ? FontWeight.w500
                                  : FontWeight.w600,
                              color: isEnded
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Status pill
                          Text(
                            isEnded ? 'Ended' : 'Ongoing',
                            style: AppTextStyles.subtitleRegular.copyWith(
                              fontWeight: FontWeight.w700,
                              color: isEnded
                                  ? AppColors.statusError
                                  : AppColors.amber,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── Chevron ───────────────────────────────────
                    Icon(Icons.chevron_right_rounded,
                        size: 24, color: AppColors.textMuted),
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
    final pollNotifier = ref.read(pollControllerProvider.notifier);
    final isMember = ref.read(isMemberProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: const CustomAppBar(title: 'POLLS', subtitle: 'Community Decisions'),
      body: FeatureAccessGuard(
        feature: FeatureName.polls,
        isMember: isMember,
        child: SafeArea(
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
                            key: const ValueKey('housing_poll_date_picker_header'),
                            child: AppDatePickerHeader(
                              selectedDate: _selectedDate,
                              allLabel: 'All Polls',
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
                            key: const ValueKey('housing_poll_search_bar_header'),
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
                                      hint: 'Search by poll question...',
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
                      stream: pollNotifier.pollStream,
                      builder:
                          (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
                        if (snapshot.hasData) {
                          List<Poll> polls = snapshot.data!.docs
                              .map((d) => Poll.fromMap(d.data() as Map<String, dynamic>))
                              .toList()
                            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

                          if (_selectedDate != null) {
                            polls = polls.where((p) {
                              final d = DateTime.tryParse(p.createdAt) ?? DateTime.now();
                              return utils.isSameDay(d, _selectedDate!);
                            }).toList();
                          }

                          if (_searchQuery.trim().isNotEmpty) {
                            final q = _searchQuery.trim().toLowerCase();
                            polls = polls.where((p) {
                              final question = p.question.toLowerCase();
                              final matchesOption = p.options
                                  .any((o) => o.text.toLowerCase().contains(q));
                              return question.contains(q) || matchesOption;
                            }).toList();
                          }

                          final hasMore = polls.length > _limit;
                          final paginatedPolls = polls.take(_limit).toList();
                          final flatItems = _buildFlatItems(paginatedPolls);

                          return AppPaginatedListView<_PollListItem>(
                            customItemCount: flatItems.length,
                            isLoading: false,
                            isMoreLoading: _isMoreLoading,
                            hasMore: hasMore,
                            onRefresh: () async {
                              ref.invalidate(pollControllerProvider);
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
                              if (item is _PollDateHeaderItem) {
                                return Padding(
                                  padding: EdgeInsets.only(
                                    top: item.isFirst ? 4 : 16,
                                    bottom: 8,
                                  ),
                                  child: SectionLabel(title: item.date),
                                );
                              } else if (item is _PollEntryItem) {
                                return _buildPollEntry(
                                  context,
                                  item.poll,
                                  pollNotifier,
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
            child: Icon(Icons.poll_outlined, size: 32, color: AppColors.teal),
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty
                ? 'No polls match "$_searchQuery"'
                : _selectedDate == null
                    ? 'No polls yet'
                    : 'No polls on this date',
            style: AppTextStyles.titleRegular,
          ),
          const SizedBox(height: 6),
          Text(
            _searchQuery.isNotEmpty
                ? 'Try a different search term or clear the filter'
                : 'Active polls will appear here',
            style: AppTextStyles.subtitleRegular,
          ),
        ],
      ),
    );
  }
}

sealed class _PollListItem {}

class _PollDateHeaderItem extends _PollListItem {
  final String date;
  final bool isFirst;
  _PollDateHeaderItem({required this.date, required this.isFirst});
}

class _PollEntryItem extends _PollListItem {
  final Poll poll;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  _PollEntryItem({
    required this.poll,
    required this.isFirstInGroup,
    required this.isLastInGroup,
  });
}

// ── Loading shimmer ────────────────────────────────────────────────────────────

class LoadingPollTile extends StatelessWidget {
  const LoadingPollTile({super.key});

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
                  margin: const EdgeInsets.only(bottom: 16),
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
                              horizontal: 14, vertical: 12),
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
                                width: 7,
                                height: 7,
                                margin: const EdgeInsets.only(right: 8),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Container(
                                width: 40,
                                height: 40,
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
                                    const SizedBox(height: 6),
                                    Container(
                                        height: 10,
                                        width: 60,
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
