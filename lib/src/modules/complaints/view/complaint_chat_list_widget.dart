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
import 'package:filter_housing_management_app/src/utils/complaint_preview_helper.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/build_status_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:firebase_auth/firebase_auth.dart';
// ── Widget ─────────────────────────────────────────────────────────────────────

class ComplaintChatListWidget extends StatefulWidget {
  final String date;
  final List<Complaint> complaints;
  final List<EstateUser> users;
  final List<ComplaintConversation> complaintConversation;

  const ComplaintChatListWidget({
    super.key,
    required this.date,
    required this.complaints,
    required this.complaintConversation,
    required this.users,
  });

  @override
  State<ComplaintChatListWidget> createState() =>
      _ComplaintChatListWidgetState();
}

class _ComplaintChatListWidgetState extends State<ComplaintChatListWidget> {
  bool _isExpanded = false;

  List<Widget> _buildComplaintItems(List<Complaint> complaints) {
    final List<Widget> children = [];

    for (int i = 0; i < complaints.length; i++) {
      final complaint = complaints[i];
      final conversations = widget.complaintConversation
          .where((e) => e.complaintId == complaint.complaintId && !e.isInternal)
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
                    border: Border.all(color: AppColors.teal.withValues(alpha: 0.35)),
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      AppAssets.complaints,
                      width: 4.w,
                      height: 4.w,
                      colorFilter:
                          ColorFilter.mode(AppColors.primary, BlendMode.srcIn),
                    ),
                  ),
                ),
                SizedBox(width: 3.w),

                // ── Content ──────────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              complaint.subjectOfMatter,
                              style: TextStyle(
                                  fontSize: 12.5.rf,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                  height: 1.3),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (complaint.unreadCount > 0 &&
                                  complaint.lastSenderId !=
                                      FirebaseAuth.instance.currentUser?.uid)
                                Container(
                                  margin: EdgeInsets.only(top: 0.5.h),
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
                            ],
                          ),
                        ],
                      ),
                      if (conversations.isNotEmpty) ...[
                        SizedBox(height: 0.3.h),
                        Row(
                          children: [
                            if (conversations.first.voiceNoteUrl != null &&
                                conversations.first.voiceNoteUrl!.isNotEmpty) ...[
                              Icon(
                                Icons.mic,
                                size: 4.w,
                                color: AppColors.textMuted,
                              ),
                              SizedBox(width: 1.w),
                            ],
                            if (conversations.first.imageUrls.isNotEmpty ||
                                conversations.first.imageUrl.isNotEmpty) ...[
                              Icon(
                                Icons.photo,
                                size: 4.w,
                                color: AppColors.textMuted,
                              ),
                              SizedBox(width: 1.w),
                            ],
                            Expanded(
                              child: Text(
                                ComplaintPreviewHelper.formatLastMessage(conversations.first),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 11.rf,
                                    color: conversations.first.message.startsWith('system:')
                                        ? AppColors.textMuted
                                        : AppColors.textSecondary,
                                    fontStyle: conversations.first.message.startsWith('system:')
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
                          const Spacer(),
                          Text(
                            conversations.isNotEmpty
                                ? conversations.first.createdAt.getTimeInAmAndPm()
                                : complaint.createdAt.getTimeInAmAndPm(),
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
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
    final hasMore = widget.complaints.length > 4;
    final toShow = _isExpanded
        ? widget.complaints
        : hasMore
            ? widget.complaints.sublist(0, 4)
            : widget.complaints;

    return Column(
      children: [
        SectionLabel(title: widget.date),
        Container(
          margin: EdgeInsets.only(bottom: 1.8.h, top: 0.5.h),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          padding:
              EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.2.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasMore)
                Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: () => setState(() => _isExpanded = !_isExpanded),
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
                            _isExpanded ? 'See less' : 'See more',
                            style: TextStyle(
                              fontSize: 9.5.rf,
                              fontWeight: FontWeight.w700,
                              color: AppColors.teal,
                            ),
                          ),
                          SizedBox(width: 0.8.w),
                          Icon(
                            _isExpanded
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
              // ── Complaint items ──────────────────────────────
              ..._buildComplaintItems(toShow),
    
              // ── Overflow count ───────────────────────────────
              if (!_isExpanded && hasMore)
                Padding(
                  padding: EdgeInsets.only(top: 0.8.h),
                  child: Center(
                    child: GestureDetector(
                      onTap: () => setState(() => _isExpanded = !_isExpanded),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 3.w, vertical: 0.7.h),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F7FB),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '+${widget.complaints.length - 4} more',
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
  }
}
