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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Flexible(
            child: Container(
              constraints: BoxConstraints(maxWidth: 75.w),
              margin: EdgeInsets.only(left: 15.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 4.w,
                      vertical: 1.2.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (conversation.imageUrl.isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: CachedNetworkImage(
                              imageUrl: conversation.imageUrl,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              placeholder: (context, url) =>
                                  const LoadingImage(),
                              errorWidget: (context, url, error) => Container(
                                height: 30.w,
                                color: Colors.grey.shade300,
                                child: const Icon(Icons.error),
                              ),
                            ),
                          ),
                          SizedBox(height: 1.h),
                        ],
                        Text(
                          conversation.message,
                          style: AppTextStyles.estateInfoCardText.copyWith(
                            color: Colors.white,
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 0.5.h, right: 1.w),
                    child: Text(
                      conversation.createdAt.getTimeInAmAndPm(),
                      style: AppTextStyles.smallLabel.copyWith(
                        color: Colors.grey.shade500,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: 2.w),
          // Manager avatar
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: ClipOval(
              child: manager.imageUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: manager.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const LoadingImage(),
                      errorWidget: (context, url, error) =>
                          const Icon(Icons.error, size: 16),
                    )
                  : Container(
                      color: AppColors.primary.withOpacity(0.2),
                      child: Icon(
                        Icons.business,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
