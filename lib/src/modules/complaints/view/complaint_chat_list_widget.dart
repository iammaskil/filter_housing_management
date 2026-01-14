// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/complaint_chat_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:sizer/sizer.dart';

import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/build_status_widget.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart'; // Add this import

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
          .toList();

      conversations.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      children.add(
        InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => ComplaintChatScreen(
                  users: widget.users,
                  complaint: complaint,
                  complaintConversation: conversations,
                ),
              ),
            );
          },
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: 0.5.h,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Dot indicator (you can customize this if complaints have a viewed status)
                Container(
                  margin: EdgeInsets.only(
                    right: 3.w,
                    top: 1.5.h,
                  ),
                  height: 8,
                  width: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors
                        .transparent, // Change this if you add a viewed status
                  ),
                ),
                // Complaint icon
                Container(
                  height: 40,
                  width: 40,
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primary,
                    ),
                  ),
                  child: SvgPicture.asset(
                    AppAssets.complaints,
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(width: 3.w),
                // Complaint content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        complaint.subjectOfMatter,
                        style: AppTextStyles.cardTitle.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.rf,
                          height: 1.3,
                        ),
                      ),
                      if (conversations.isNotEmpty) ...[
                        SizedBox(height: 0.4.h),
                        Text(
                          conversations.first.message,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.estateInfoCardText.copyWith(
                            fontWeight: FontWeight.w400,
                            color: AppColors.greyText,
                            height: 1.4,
                          ),
                        ),
                      ],
                      SizedBox(height: 0.8.h),
                      Row(
                        children: [
                          Text(
                            'Status - ',
                            style: AppTextStyles.smallLabel.copyWith(
                              color: AppColors.greyText.withOpacity(0.7),
                              letterSpacing: 0.1,
                            ),
                          ),
                          buildStatusWidget(complaint.status),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      if (i != complaints.length - 1) {
        children.add(
          FadingDivider(horizontalPadding: 3.w, verticalPadding: 0.8.h),
        );
      }
    }

    return children;
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      itemCount: widget.complaints.sortList().length,
      itemBuilder: (context, index) {
        final date = widget.complaints.sortList()[index].keys.first;
        final complaintsList = widget.complaints.sortList()[index][date];

        final bool isExpanded = _expandedDates.contains(date);
        final bool hasMoreThanFour = (complaintsList?.length ?? 0) > 4;
        final complaintsToShow = isExpanded
            ? complaintsList
            : hasMoreThanFour
                ? complaintsList!.sublist(0, 4)
                : complaintsList;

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
                  color: Colors.black.withOpacity(0.08),
                  offset: const Offset(0, 2),
                  blurRadius: 8,
                ),
              ],
            ),
            margin: EdgeInsets.only(bottom: 1.8.h, top: 0.5.h),
            padding: EdgeInsets.symmetric(
              horizontal: 3.w,
              vertical: 1.h,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                1.sH(),
                Padding(
                  padding: EdgeInsets.only(
                    left: 2.w,
                    bottom: 1.2.h,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        date,
                        style: AppTextStyles.cardTitle.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.greyText,
                          letterSpacing: -0.1,
                        ),
                      ),
                      if (hasMoreThanFour)
                        InkWell(
                          onTap: () => _toggleDateExpansion(date),
                          child: Text(
                            isExpanded ? 'See less' : 'See more',
                            style: AppTextStyles.textButton,
                          ),
                        ),
                    ],
                  ),
                ),
                Column(
                  children: _buildComplaintItems(
                    complaintsToShow ?? <Complaint>[],
                  ),
                ),
                // show count when collapsed
                if (!isExpanded && hasMoreThanFour)
                  Padding(
                    padding: EdgeInsets.only(top: 0.8.h),
                    child: Center(
                      child: Text(
                        '+ ${complaintsList!.length - 4} more complaints',
                        style: AppTextStyles.cardTitle.copyWith(
                          fontWeight: FontWeight.w400,
                          fontSize: 12.rf,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
