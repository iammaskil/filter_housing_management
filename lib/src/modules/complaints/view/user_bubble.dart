import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/widgets/full_screen_photo_viewer.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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

  // ---- UNCHANGED ----
  void _showFullPhotoDialog(
      BuildContext context, String imageUrl, DateTime timestamp) {
    FullScreenPhotoViewer.open(
      context,
      imageProvider: CachedNetworkImageProvider(imageUrl),
      description: '',
      timestamp: timestamp,
    );
  }

  // ---- UI ONLY BELOW ----

  @override
  Widget build(BuildContext context) {
    final hasImage = conversation.imageUrl.isNotEmpty;
    final hasMessage = conversation.message.isNotEmpty;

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
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: hasImage
                          ? () => _showFullPhotoDialog(
                                context,
                                conversation.imageUrl,
                                conversation.createdAt,
                              )
                          : null,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: hasImage ? 1.5.w : 3.5.w,
                          vertical: hasImage ? 1.5.w : 1.3.h,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.primary,
                              AppColors.primary.withOpacity(0.88),
                            ],
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(18),
                            topRight: Radius.circular(18),
                            bottomLeft: Radius.circular(18),
                            bottomRight: Radius.circular(4),
                          ),
                         
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (hasImage) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Stack(
                                  children: [
                                    CachedNetworkImage(
                                      imageUrl: conversation.imageUrl,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      height: 20.h,
                                      placeholder: (context, url) => Container(
                                        height: 20.h,
                                        color: Colors.white.withOpacity(0.15),
                                        child: const LoadingImage(),
                                      ),
                                      errorWidget: (context, url, error) =>
                                          Container(
                                        height: 20.h,
                                        color: Colors.white.withOpacity(0.15),
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          color: Colors.white.withOpacity(0.8),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      right: 8,
                                      bottom: 8,
                                      child: Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.4),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.zoom_in_rounded,
                                          size: 15,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (hasMessage) SizedBox(height: 1.h),
                              if (hasMessage)
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 2.w,
                                    vertical: 0.3.h,
                                  ),
                                  child:
                                      _MessageText(text: conversation.message),
                                ),
                              if (hasMessage) SizedBox(height: 0.3.h),
                            ] else if (hasMessage)
                              _MessageText(text: conversation.message),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 0.6.h, right: 1.w),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          conversation.createdAt.getTimeInAmAndPm(),
                          style: AppTextStyles.smallLabel.copyWith(
                            color: Colors.grey.shade500,
                            fontSize: 12.sp,
                          ),
                        ),
                        SizedBox(width: 1.w),
                        Icon(
                          conversation.isRead
                              ? Icons.done_all_rounded
                              : Icons.done_rounded,
                          size: 14,
                          color: conversation.isRead
                              ? AppColors.primary
                              : Colors.grey.shade400,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}

class _MessageText extends StatelessWidget {
  final String text;
  const _MessageText({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTextStyles.estateInfoCardText.copyWith(
        color: Colors.white,
        fontSize: 13.5.sp,
        height: 1.4,
      ),
    );
  }
}
