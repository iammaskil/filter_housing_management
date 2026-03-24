import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/model/polls.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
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
import 'package:sizer/sizer.dart';
import '../../../common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import '../../meetings/view/meeting_screen.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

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
      final endDate = DateTime.parse(poll.endDate);
      final now = DateTime.now();
      final isEnded = endDate.isBefore(now);

      final userHasViewed = poll.usersViewed.contains(
        ref.read(userProvider).user.value!.uid,
      );

      children.add(
        InkWell(
          onTap: () {
            final userHasVoted = poll.usersVotedId.any(
              (id) => id == ref.read(userProvider).user.value!.uid,
            );
            if (!userHasViewed) {
              pollNotifier.addUserToViewedUsersList(
                pollId: poll.id,
                userId: ref.read(userProvider).user.value!.uid,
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
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 1.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ── Unread dot ────────────────────────────────
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: EdgeInsets.only(right: 2.w),
                  height: 7,
                  width: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: userHasViewed ? Colors.transparent : AppColors.teal,
                  ),
                ),

                // ── Icon bubble ───────────────────────────────
                Container(
                  width: 10.5.w,
                  height: 10.5.w,
                  decoration: BoxDecoration(
                    color: isEnded ? AppColors.bgBase : AppColors.tealLight,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: isEnded
                            ? AppColors.border
                            : AppColors.teal.withOpacity(0.35)),
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      AppAssets.poll,
                      width: 5.w,
                      height: 5.w,
                      color: isEnded ? AppColors.textMuted : AppColors.teal,
                    ),
                  ),
                ),
                SizedBox(width: 3.w),

                // ── Content ───────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        poll.question,
                        style: TextStyle(
                          fontSize: 12.5.rf,
                          fontWeight:
                              userHasViewed ? FontWeight.w500 : FontWeight.w700,
                          color: isEnded
                              ? AppColors.textSecondary
                              : AppColors.textPrimary,
                          height: 1.3,
                        ),
                      ),
                      SizedBox(height: 0.4.h),
                      // Status pill
                      Text(
                        isEnded ? 'Ended' : 'Ongoing',
                        style: TextStyle(
                          fontSize: 9.rf,
                          fontWeight: FontWeight.w700,
                          color:
                              isEnded ? AppColors.statusError : AppColors.amber,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Chevron ───────────────────────────────────
                Icon(Icons.chevron_right_rounded,
                    size: 7.w, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      );

      if (i != polls.length - 1) {
        children
            .add(FadingDivider(horizontalPadding: 0, verticalPadding: 0.3.h));
      }
    }

    return children;
  }

  @override
  Widget build(BuildContext context) {
    final pollNotifier = ref.read(pollControllerProvider.notifier);
    final isMember = ref.read(isMemberProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(title: 'POLLS', subtitle: 'Community Decisions'),
      body: FeatureAccessGuard(
        feature: FeatureName.polls,
        isMember: isMember,
        child: SafeArea(
          child: StreamBuilder<QuerySnapshot>(
            stream: pollNotifier.pollStream,
            builder:
                (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
              if (snapshot.hasData) {
                List<Poll> polls = snapshot.data!.docs
                    .map((d) => Poll.fromMap(d.data() as Map<String, dynamic>))
                    .toList()
                  ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

                return Column(
                  children: [
                    // ── Info banner ────────────────────────────
                    ScreenNote(
                      margin: EdgeInsets.symmetric(
                          horizontal: 3.w, vertical: 1.5.h),
                      text:
                          'Participate in polls and view ongoing or ended polls.',
                    ),
                    Expanded(
                      child: polls.isEmpty
                          ? _buildEmptyState()
                          : ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              padding: EdgeInsets.only(top: 0.5.h, bottom: 3.h),
                              itemCount: polls.sortList().length,
                              itemBuilder: (context, index) {
                                final dateKey =
                                    polls.sortList()[index].keys.first;
                                final pollList =
                                    polls.sortList()[index][dateKey];
                                final isExpanded =
                                    _expandedDates.contains(dateKey);
                                final hasMore = (pollList?.length ?? 0) > 4;
                                final toShow = isExpanded
                                    ? pollList
                                    : hasMore
                                        ? pollList!.sublist(0, 4)
                                        : pollList;

                                return Padding(
                                  padding:
                                      EdgeInsets.symmetric(horizontal: 5.w),
                                  child: Column(
                                    children: [
                                      SectionLabel(title: dateKey),
                                      Container(
                                        margin: EdgeInsets.only(
                                            bottom: 1.8.h, top: 0.5.h),
                                        decoration: BoxDecoration(
                                          color: AppColors.surface,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                              color: AppColors.border),
                                          //
                                        ),
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 3.5.w, vertical: 1.2.h),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            ..._buildPollItems(
                                                toShow ?? <Poll>[],
                                                pollNotifier),
                                            if (!isExpanded && hasMore)
                                              InkWell(
                                                child: Padding(
                                                  padding:
                                                      EdgeInsets.only(top: 1.h),
                                                  child: Center(
                                                    child: Text(
                                                        '+ ${pollList!.length - 4} more',
                                                        style: TextStyle(
                                                            fontSize: 11.rf,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: AppColors
                                                                .teal)),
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
            child: Icon(Icons.poll_outlined, size: 8.w, color: AppColors.teal),
          ),
          SizedBox(height: 2.h),
          Text('No polls yet',
              style: TextStyle(
                  fontSize: 13.rf,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          SizedBox(height: 0.8.h),
          Text('Active polls will appear here',
              style:
                  TextStyle(fontSize: 10.rf, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
