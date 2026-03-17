// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/complaint_chat_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:sizer/sizer.dart';

import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/build_status_widget.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
// ── Widget ─────────────────────────────────────────────────────────────────────

class ComplaintChatListWidget extends StatefulWidget {
  final List<EstateUser> users;
  final List<Complaint> complaints;
  final List<ComplaintConversation> complaintConversation;

  const ComplaintChatListWidget({
    super.key,
    required this.complaints,
    required this.complaintConversation,
    required this.users,
  });

  @override
  State<ComplaintChatListWidget> createState() =>
      _ComplaintChatListWidgetState();
}

class _ComplaintChatListWidgetState extends State<ComplaintChatListWidget> {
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

  List<Widget> _buildComplaintItems(List<Complaint> complaints) {
    final List<Widget> children = [];

    for (int i = 0; i < complaints.length; i++) {
      final complaint = complaints[i];
      final conversations = widget.complaintConversation
          .where((e) => e.complaintId == complaint.complaintId)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      children.add(
        InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ComplaintChatScreen(
                users: widget.users,
                complaint: complaint,
                complaintConversation: conversations,
              ),
            ),
          ),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 1.h),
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
                    border: Border.all(color: AppColors.teal.withOpacity(0.35)),
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      AppAssets.complaints,
                      width: 4.w,
                      height: 4.w,
                      color: AppColors.teal,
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

                      if (conversations.isNotEmpty) ...[
                        SizedBox(height: 0.3.h),
                        Text(
                          conversations.first.message,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11.rf,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w400,
                              height: 1.4),
                        ),
                      ],

                      SizedBox(height: 0.6.h),

                      // Status row
                      Row(
                        children: [
                          Text(
                            'Status',
                            style: TextStyle(
                                fontSize: 10.rf,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w500),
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

                // ── Chevron ──────────────────────────────────────
                Padding(
                  padding: EdgeInsets.only(top: 0.8.h),
                  child: Icon(Icons.chevron_right_rounded,
                      size: 5.w, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ),
      );

      if (i != complaints.length - 1) {
        children
            .add(FadingDivider(horizontalPadding: 0, verticalPadding: 0.3.h));
      }
    }

    return children;
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(top: 0.5.h, bottom: 3.h),
      itemCount: widget.complaints.sortList().length,
      itemBuilder: (context, index) {
        final date = widget.complaints.sortList()[index].keys.first;
        final complaintsList = widget.complaints.sortList()[index][date];
        final isExpanded = _expandedDates.contains(date);
        final hasMore = (complaintsList?.length ?? 0) > 4;
        final toShow = isExpanded
            ? complaintsList
            : hasMore
                ? complaintsList!.sublist(0, 4)
                : complaintsList;

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 5.w),
          child: Column(
            children: [
              SectionLabel(title: date),
              Container(
                margin: EdgeInsets.only(bottom: 1.8.h, top: 0.5.h),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  //
                ),
                padding:
                    EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.2.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Complaint items ──────────────────────────────
                    ..._buildComplaintItems(toShow ?? <Complaint>[]),

                    // ── Overflow count ───────────────────────────────
                    if (!isExpanded && hasMore)
                      InkWell(
                        onTap: () => _toggleDateExpansion(date),
                        child: Padding(
                          padding: EdgeInsets.only(top: 1.h),
                          child: Center(
                            child: Text(
                              '+ ${complaintsList!.length - 4} more',
                              style: TextStyle(
                                  fontSize: 11.rf,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.teal),
                            ),
                          ),
                        ),
                      ),
                    if (isExpanded && hasMore)
                      InkWell(
                        onTap: () => _toggleDateExpansion(date),
                        child: Padding(
                          padding: EdgeInsets.only(top: 1.h),
                          child: Center(
                            child: Text(
                              'See Less',
                              style: TextStyle(
                                  fontSize: 11.rf,
                                  fontWeight: FontWeight.w600,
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
    );
  }
}
