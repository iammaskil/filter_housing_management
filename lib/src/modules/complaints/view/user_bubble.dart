import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

class UserBubble extends StatelessWidget {
  final EstateUser user;
  final Complaint complaint;
  final ComplaintConversation conversation;
  const UserBubble({
    super.key,
    required this.user,
    required this.complaint,
    required this.conversation,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Resident avatar
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.grey.shade200,
                width: 2,
              ),
            ),
            child: ClipOval(
              child: user.imageUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: user.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const LoadingImage(),
                      errorWidget: (context, url, error) =>
                          const Icon(Icons.error, size: 16),
                    )
                  : Container(
                      color: Colors.grey.shade300,
                      child: Icon(
                        Icons.person,
                        size: 16,
                        color: Colors.grey.shade600,
                      ),
                    ),
            ),
          ),
          SizedBox(width: 2.w),
          Flexible(
            child: Container(
              constraints: BoxConstraints(maxWidth: 75.w),
              margin: EdgeInsets.only(right: 15.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 4.w,
                      vertical: 1.2.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.grey.shade200,
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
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
                            color: AppColors.textColor,
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 0.5.h, left: 1.w),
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
        ],
      ),
    );
  }
}
