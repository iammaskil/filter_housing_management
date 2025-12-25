// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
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

class ComplaintChatListWidget extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      itemCount: complaints.sortList().length,
      itemBuilder: (context, index) {
        final date = complaints.sortList()[index].keys.first;
        final complaintsList = complaints.sortList()[index][date];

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
                    color: Colors.black.withOpacity(0.2),
                    offset: const Offset(0, 6),
                    blurRadius: 15,
                  ),
                ]),
            margin: EdgeInsets.only(bottom: 1.5.h, top: 1.h),
            padding: EdgeInsets.symmetric(
              horizontal: 2.w,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                2.sH(),
                Padding(
                  padding: EdgeInsets.only(left: 4.w),
                  child: Text(
                    date,
                    style: AppTextStyles.cardTitle.copyWith(
                      color: AppColors.greyText,
                    ),
                  ),
                ),
                Column(
                  children: complaintsList!.map(
                    (complaint) {
                      final conversations = complaintConversation
                          .where((e) => e.complaintId == complaint.complaintId)
                          .toList();

                      conversations.sort(
                        (a, b) => b.createdAt.compareTo(a.createdAt),
                      );

                      return Padding(
                        padding: EdgeInsets.only(
                          top: 1.h,
                          left: 3.w,
                          right: 2.w,
                          bottom: 1.5.h,
                        ),
                        child: InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => ComplaintChatScreen(
                                  users: users,
                                  complaint: complaint,
                                  complaintConversation: conversations,
                                ),
                              ),
                            );
                          },
                          child: Row(
                            children: [
                              Container(
                                height: 45,
                                width: 45,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.primary,
                                  ),
                                ),
                                child: SvgPicture.asset(
                                  AppAssets.complaints,
                                  // ignore: deprecated_member_use
                                  color: AppColors.primary,
                                ),
                              ),
                              3.sW(),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      complaint.subjectOfMatter,
                                      style: AppTextStyles.cardTitle,
                                    ),
                                    conversations.isEmpty
                                        ? const SizedBox.shrink()
                                        : Text(
                                            conversations.first.message,
                                            maxLines: 2,
                                            style: AppTextStyles
                                                .estateInfoCardText
                                                .copyWith(
                                              // fontSize: 10.sp,
                                              color: AppColors.greyText,
                                            ),
                                          ),
                                    0.5.sH(),
                                    Row(
                                      children: [
                                        Text(
                                          'Status - ',
                                          style: AppTextStyles
                                              .estateInfoCardText
                                              .copyWith(
                                            fontSize: 9.sp,
                                          ),
                                        ),
                                        buildStatusWidget(
                                          complaint.status,
                                        )
                                      ],
                                    )
                                  ],
                                ),
                              )
                            ],
                          ),
                        ),
                      );
                    },
                  ).toList(),
                ),
                2.sH()
              ],
            ),
          ),
        );
      },
    );
  }
}
