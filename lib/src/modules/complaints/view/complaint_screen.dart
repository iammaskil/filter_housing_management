// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/utils/complaint_preview_helper.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/modules/complaints/controller/complaint_controller.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shimmer/shimmer.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_date_picker_header.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as Utils;

import 'package:filter_housing_management_app/src/modules/complaints/view/complaint_chat_screen.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/build_status_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class ComplaintScreen extends ConsumerStatefulWidget {
  const ComplaintScreen({super.key});

  @override
  ConsumerState<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends ConsumerState<ComplaintScreen> {
  DateTime? _selectedDate;
  int _limit = 20;
  bool _isMoreLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final estateId = ref.read(userProvider).user.valueOrNull?.estateId;
      if (estateId != null) {
        ref.read(complainrControllerProvider.notifier).autoCloseIdleComplaints(estateId);
      }
    });
  }

  List<_ComplaintListItem> _buildFlatItems(List<Complaint> complaints) {
    final grouped = complaints.sortList();
    final List<_ComplaintListItem> items = [];
    for (int g = 0; g < grouped.length; g++) {
      final date = grouped[g].keys.first;
      final list = grouped[g][date] ?? [];
      items.add(_ComplaintDateHeaderItem(date: date, isFirst: g == 0));
      for (int i = 0; i < list.length; i++) {
        items.add(_ComplaintEntryItem(
          complaint: list[i],
          isFirstInGroup: i == 0,
          isLastInGroup: i == list.length - 1,
        ));
      }
    }
    return items;
  }

  Widget _buildComplaintEntry(
    BuildContext context,
    Complaint complaint,
    List<EstateUser> users,
    List<ComplaintConversation> conversations, {
    required bool isFirstInGroup,
    required bool isLastInGroup,
  }) {
    final compConversations = conversations
        .where((e) => e.complaintId == complaint.complaintId && !e.isInternal)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    BorderRadius borderRadius = BorderRadius.zero;
    BoxBorder border;
    EdgeInsets margin = EdgeInsets.zero;

    if (isFirstInGroup && isLastInGroup) {
      borderRadius = BorderRadius.circular(16);
      border = Border.all(color: AppColors.border);
      margin = EdgeInsets.only(bottom: 1.8.h);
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
      margin = EdgeInsets.only(bottom: 1.8.h);
    } else {
      border = Border(
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
    }

    final entryWidget = Container(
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
                  builder: (_) => ComplaintChatScreen(
                    users: users,
                    complaint: complaint,
                    complaintConversation: compConversations,
                  ),
                ),
              ),
              onLongPress: () => _confirmDeleteComplaintForMe(context, complaint),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 3.5.w,
                  vertical: 1.2.h,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Icon bubble ──────────────────────────────────
                    Container(
                      width: 10.5.w,
                      height: 10.5.w,
                      decoration: BoxDecoration(
                        color: AppColors.tealLight,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppColors.teal.withValues(alpha: 0.35)),
                      ),
                      child: Center(
                        child: SvgPicture.asset(
                          AppAssets.complaints,
                          width: 4.w,
                          height: 4.w,
                          colorFilter: ColorFilter.mode(
                              AppColors.primary, BlendMode.srcIn),
                        ),
                      ),
                    ),
                    SizedBox(width: 3.w),

                    // ── Content ──────────────────────────────────────
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            complaint.subjectOfMatter,
                            style: TextStyle(
                                fontSize: 12.5.rf,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                height: 1.3),
                          ),
                          if (compConversations.isNotEmpty) ...[
                            SizedBox(height: 0.3.h),
                            Row(
                              children: [
                                if (compConversations.first.voiceNoteUrl != null &&
                                    compConversations.first.voiceNoteUrl!.isNotEmpty) ...[
                                  Icon(
                                    Icons.mic,
                                    size: 4.w,
                                    color: AppColors.textMuted,
                                  ),
                                  SizedBox(width: 1.w),
                                ],
                                if (compConversations.first.imageUrls.isNotEmpty ||
                                    compConversations.first.imageUrl.isNotEmpty) ...[
                                  Icon(
                                    Icons.photo,
                                    size: 4.w,
                                    color: AppColors.textMuted,
                                  ),
                                  SizedBox(width: 1.w),
                                ],
                                Expanded(
                                  child: Text(
                                    ComplaintPreviewHelper.formatLastMessage(compConversations.first),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 11.rf,
                                        color: compConversations.first.message.startsWith('system:')
                                            ? AppColors.textMuted
                                            : AppColors.textSecondary,
                                        fontStyle: compConversations.first.message.startsWith('system:')
                                            ? FontStyle.italic
                                            : FontStyle.normal,
                                        fontWeight: FontWeight.w400,
                                        height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          SizedBox(height: 0.6.h),
                          Row(
                            children: [
                              Text(
                                'STATUS:',
                                style: TextStyle(
                                    fontSize: 12.sp,
                                    color: AppColors.textMuted,
                                    fontWeight: FontWeight.w800),
                              ),
                              SizedBox(width: 1.5.w),
                              Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.textMuted)),
                              SizedBox(width: 1.5.w),
                              buildStatusWidget(complaint.status),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // ── Chevron & Unread Badge ──────────────────────
                    Padding(
                      padding: EdgeInsets.only(top: 0.8.h),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (complaint.unreadCount > 0 &&
                              complaint.lastSenderId !=
                                  FirebaseAuth.instance.currentUser?.uid)
                            Container(
                              margin: EdgeInsets.only(right: 2.w),
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${complaint.unreadCount}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          Icon(Icons.chevron_right_rounded,
                              size: 5.w, color: AppColors.textMuted),
                        ],
                      ),
                    ),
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

    return Dismissible(
      key: ValueKey('complaint_${complaint.complaintId}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        return await _confirmDeleteComplaintForMe(context, complaint);
      },
      background: Container(
        margin: margin,
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: borderRadius,
        ),
        alignment: Alignment.centerRight,
        padding: EdgeInsets.symmetric(horizontal: 5.w),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Delete Chat / Ticket',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 10.rf,
              ),
            ),
            SizedBox(width: 2.w),
            const Icon(Icons.delete_outline_rounded, color: Colors.white),
          ],
        ),
      ),
      child: entryWidget,
    );
  }

  Future<bool> _confirmDeleteComplaintForMe(
      BuildContext context, Complaint complaint) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => const ManagerActionConfirmDialog(
        title: 'Delete Chat / Ticket',
        subtitle: 'Hide this chat from your list?',
        description:
            'This ticket conversation will be hidden from your complaints list. Other participants and estate records will still retain it.',
        confirmText: 'Delete Chat / Ticket',
        cancelText: 'Cancel',
        isDelete: true,
      ),
    );

    if (confirm == true) {
      final myUid = ref.read(userProvider).user.value?.uid;
      if (myUid != null && myUid.isNotEmpty) {
        await ref
            .read(complainrControllerProvider.notifier)
            .softDeleteComplaint(complaint.complaintId, myUid);
      }
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final userNotifier = ref.read(userProvider.notifier);
    final complaintNotifier = ref.read(complainrControllerProvider.notifier);
    final isMember = ref.read(isMemberProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
        title: 'COMPLAINTS',
        subtitle: 'Files & Track Issues',
        action: [
          Padding(
            padding: EdgeInsets.only(right: 3.w),
            child: GestureDetector(
              onTap: () => context.push(AppRoutes.addComplaints),
              child: Container(
                width: 9.w,
                height: 9.w,
                decoration: BoxDecoration(
                  color: AppColors.teal,
                  shape: BoxShape.circle,
                ),
                child:
                    Icon(Icons.add_rounded, color: Colors.white, size: 4.5.w),
              ),
            ),
          ),
        ],
      ),
      body: FeatureAccessGuard(
        feature: FeatureName.complaints,
        isMember: isMember,
        child: SafeArea(
        child: SafeArea(
          child: Column(
            children: [
              AppDatePickerHeader(
                selectedDate: _selectedDate,
                allLabel: 'All Complaints',
                onDateChanged: (newDate) {
                  setState(() {
                    _selectedDate = newDate;
                    _limit = 20;
                  });
                },
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: complaintNotifier.getComplaints,
                  builder: (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                          child: Text('ERROR ${snapshot.error}',
                              style: TextStyle(color: Colors.red.shade700)));
                    }

                    if (!snapshot.hasData) {
                      return AppShimmer(child: AppShimmer.groupedList(dynamicTilesPerGroup: [1, 4, 3]));
                    }

                    List<Complaint> complaints = snapshot.data!.docs
                        .map((e) => e.data() as Complaint)
                        .toList()
                      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

            return StreamBuilder(
              stream: userNotifier.usersStream,
              builder: (context, userSnapshot) {
                final users = userSnapshot.hasData
                    ? userSnapshot.data!.docs
                        .map((e) => EstateUser.fromMap(
                            e.data() as Map<String, dynamic>))
                        .toList()
                    : <EstateUser>[];

                return StreamBuilder(
                  stream: complaintNotifier.getComplaintConversation,
                  builder: (context, conversationSnapshot) {
                    final conversations = conversationSnapshot.hasData
                        ? conversationSnapshot.data!.docs
                            .map((e) =>
                                e.data() as ComplaintConversation)
                            .toList()
                        : <ComplaintConversation>[];

                    final myUid = ref.read(userProvider).user.value?.uid ?? '';
                    List<Complaint> filteredComplaints = complaints
                        .where((c) => !c.deletedForUids.contains(myUid))
                        .toList();
                    if (_selectedDate != null) {
                      filteredComplaints = complaints.where((c) {
                        return Utils.isSameDay(
                            c.createdAt, _selectedDate!);
                      }).toList();
                    }

                    final hasMore = filteredComplaints.length > _limit;
                    final List<Complaint> paginatedComplaints =
                        filteredComplaints.take(_limit).toList();
                    final flatItems = _buildFlatItems(paginatedComplaints);

                    return AppPaginatedListView<_ComplaintListItem>(
                            customItemCount: flatItems.length,
                            isLoading: false,
                            isMoreLoading: _isMoreLoading,
                            hasMore: hasMore,
                            onRefresh: () async {
                              ref.invalidate(
                                  complainrControllerProvider);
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
                            emptyBuilder: (_) =>
                                _buildEmptyState(context),
                            customItemBuilder: (context, index) {
                              final item = flatItems[index];
                              if (item is _ComplaintDateHeaderItem) {
                                return Padding(
                                  padding: EdgeInsets.only(
                                    top: item.isFirst ? 0.5.h : 2.2.h,
                                    bottom: 1.h,
                                  ),
                                  child: SectionLabel(title: item.date),
                                );
                              } else if (item is _ComplaintEntryItem) {
                                return _buildComplaintEntry(
                                  context,
                                  item.complaint,
                                  users,
                                  conversations,
                                  isFirstInGroup: item.isFirstInGroup,
                                  isLastInGroup: item.isLastInGroup,
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          );
                  },
                );
              },
            );
          },
        ),
      ),
    ],
   ),
  ),
      ),
    ));
  }

  Widget _buildEmptyState(BuildContext context) {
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
              border: Border.all(color: AppColors.teal.withValues(alpha: 0.3)),
            ),
            child: Center(
              child: SvgPicture.asset(
                AppAssets.complaints,
                colorFilter:
                    ColorFilter.mode(AppColors.primary, BlendMode.srcIn),
                width: 8.w,
                height: 8.w,
              ),
            ),
          ),
          SizedBox(height: 2.h),
          Text('No complaints yet',
              style: TextStyle(
                  fontSize: 13.rf,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          SizedBox(height: 0.8.h),
          Text('Tap + to file a new complaint',
              style:
                  TextStyle(fontSize: 10.rf, color: AppColors.textSecondary)),
          SizedBox(height: 2.h),
          GestureDetector(
            onTap: () => context.push(AppRoutes.addComplaints),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.2.h),
              decoration: BoxDecoration(
                color: AppColors.teal,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, color: Colors.white, size: 4.5.w),
                  SizedBox(width: 1.5.w),
                  Text('File a Complaint',
                      style: TextStyle(
                          fontSize: 11.rf,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

sealed class _ComplaintListItem {}

class _ComplaintDateHeaderItem extends _ComplaintListItem {
  final String date;
  final bool isFirst;
  _ComplaintDateHeaderItem({required this.date, required this.isFirst});
}

class _ComplaintEntryItem extends _ComplaintListItem {
  final Complaint complaint;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  _ComplaintEntryItem({
    required this.complaint,
    required this.isFirstInGroup,
    required this.isLastInGroup,
  });
}

// ── Loading shimmer ────────────────────────────────────────────────────────────

class LoadingComplaintTile extends StatelessWidget {
  const LoadingComplaintTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Fake Date Picker Header
        Container(
          color: Colors.white,
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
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
              SizedBox(width: 3.w),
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
            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fake Section Label
                Shimmer.fromColors(
                  baseColor: Colors.grey.shade100,
                  highlightColor: Colors.grey.shade200,
                  child: Container(
                    width: 30.w,
                    height: 2.h,
                    margin: EdgeInsets.only(bottom: 1.5.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Container(
                  margin: EdgeInsets.only(bottom: 1.8.h),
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
                          padding: EdgeInsets.symmetric(
                              horizontal: 3.5.w, vertical: 1.2.h),
                          decoration: BoxDecoration(
                            border: j != 2
                                ? Border(
                                    bottom: BorderSide(
                                        color: Colors.grey.shade200))
                                : null,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 10.5.w,
                                height: 10.5.w,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              SizedBox(width: 3.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                        height: 12,
                                        width: 50.w,
                                        decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(6))),
                                    SizedBox(height: 0.5.h),
                                    Container(
                                        height: 10,
                                        width: 40.w,
                                        decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(6))),
                                    SizedBox(height: 0.8.h),
                                    Row(
                                      children: [
                                        Container(
                                            height: 10,
                                            width: 15.w,
                                            decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(6))),
                                        SizedBox(width: 2.w),
                                        Container(
                                            height: 20,
                                            width: 20.w,
                                            decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(10))),
                                      ],
                                    ),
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
