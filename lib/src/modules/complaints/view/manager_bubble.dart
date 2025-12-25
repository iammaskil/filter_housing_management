// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

class ManagerBubble extends StatelessWidget {
  final EstateUser manager;
  final Complaint complaint;
  final ComplaintConversation conversation;
  const ManagerBubble({
    super.key,
    required this.manager,
    required this.complaint,
    required this.conversation,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        width: 80.w,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 5),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.greyLight,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(15),
                  bottomLeft: Radius.circular(15),
                  bottomRight: Radius.circular(15),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  conversation.imageUrl.isNotEmpty
                      ? Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          height: 30.w,
                          width: 50.w,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: CachedNetworkImage(
                              imageUrl: conversation.imageUrl,
                              fit: BoxFit.cover,
                              placeholder: (context, url) =>
                                  const LoadingImage(),
                              errorWidget: (context, url, error) =>
                                  const Icon(Icons.error),
                            ),
                          ),
                        )
                      : const SizedBox(),
                  Text(
                    conversation.message,
                    style: AppTextStyles.estateInfoCardText.copyWith(
                      color: AppColors.textColor,
                    ),
                    textAlign: TextAlign.end,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                conversation.createdAt.getTimeInAmAndPm(),
                style: AppTextStyles.estateInfoCardText.copyWith(
                    // fontSize: 6.sp,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w400),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
