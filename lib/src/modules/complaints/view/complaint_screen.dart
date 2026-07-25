// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/modules/complaints/controller/complaint_controller.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/complaint_chat_list_widget.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/meetings/view/meeting_screen.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_date_picker_header.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as Utils;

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
  Widget build(BuildContext context) {
    final userNotifier = ref.read(userProvider.notifier);
    final complaintNotifier = ref.read(complainrControllerProvider.notifier);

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
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: complaintNotifier.getComplaints,
          builder:
              (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
            if (snapshot.hasError) {
              return Center(
                  child: Text('ERROR ${snapshot.error}',
                      style: TextStyle(color: Colors.red.shade700)));
            }

            if (!snapshot.hasData) {
              return const LoadingMeetingTile();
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

                    _autoCloseOldNormalComplaints(
                        complaints, conversations);

                    List<Complaint> filteredComplaints = complaints;
                    if (_selectedDate != null) {
                      filteredComplaints = complaints.where((c) {
                        return Utils.isSameDay(
                            c.createdAt, _selectedDate!);
                      }).toList();
                    }

                    final hasMore = filteredComplaints.length > _limit;
                    final List<Complaint> paginatedComplaints =
                        filteredComplaints.take(_limit).toList();
                    final paginatedGrouped =
                        paginatedComplaints.sortList();

                    return Column(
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
                          child: AppPaginatedListView<dynamic>(
                            customItemCount: paginatedGrouped.length,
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
                                    const Duration(milliseconds: 400));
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
                              final date = paginatedGrouped[index]
                                  .keys
                                  .first;
                              final complaintList =
                                  paginatedGrouped[index][date] ?? [];

                              return ComplaintChatListWidget(
                                date: date,
                                complaints: complaintList,
                                users: users,
                                complaintConversation: conversations,
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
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
              border: Border.all(color: AppColors.teal.withOpacity(0.3)),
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

  void _autoCloseOldNormalComplaints(List<Complaint> complaints, List<ComplaintConversation> conversations) {
    final now = DateTime.now();
    for (final complaint in complaints) {
      if (complaint.isFacilityMaintenance) continue;

      final isActive = complaint.status == StatusType.open ||
                       complaint.status == StatusType.unread ||
                       complaint.status == StatusType.acknowledged;
      if (!isActive) continue;

      final compConversations = conversations
          .where((c) => c.complaintId == complaint.complaintId)
          .toList();
      compConversations.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      final lastMessageTime = compConversations.isNotEmpty
          ? compConversations.first.createdAt
          : complaint.updatedAt;

      final diffFromOpen = now.difference(complaint.updatedAt).inHours;
      final diffFromLastMsg = now.difference(lastMessageTime).inHours;

      if (diffFromOpen >= 24 || diffFromLastMsg >= 24) {
        FirebaseFirestore.instance
            .collection('estates')
            .doc(complaint.estateId)
            .collection('complaints')
            .doc(complaint.complaintId)
            .update({'status': StatusType.close}).catchError((e) {
          debugPrint('Failed to auto close normal complaint: $e');
        });
      }
    }
  }
}
