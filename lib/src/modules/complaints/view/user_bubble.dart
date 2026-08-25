import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/widgets/full_screen_photo_viewer.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class UserBubble extends StatelessWidget {
  final EstateUser user;
  final Complaint complaint;
  final ComplaintConversation conversation;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final VoidCallback? onLongPress;
  final void Function(String messageId)? onReplyTap;
  const UserBubble({
    super.key,
    required this.user,
    required this.complaint,
    required this.conversation,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    this.onLongPress,
    this.onReplyTap,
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
    final isUploadingImage = conversation.imageUrl.isEmpty && conversation.message.isEmpty;
    final showImage = hasImage || isUploadingImage;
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
                      onLongPress: onLongPress,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: showImage ? 1.5.w : 3.5.w,
                          vertical: showImage ? 1.5.w : 1.3.h,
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
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(18),
                            bottomLeft: const Radius.circular(18),
                            topRight: Radius.circular(isFirstInGroup ? 18 : 4),
                            bottomRight: Radius.circular((isLastInGroup && !isFirstInGroup) ? 18 : 4),
                          ),
                         
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (conversation.repliedToMsgId != null)
                            GestureDetector(
                              onTap: () {
                                if (conversation.repliedToMsgId != null) {
                                  onReplyTap?.call(conversation.repliedToMsgId!);
                                }
                              },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                  border: const Border(
                                    left: BorderSide(
                                      color: Colors.white70,
                                      width: 3,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            conversation.repliedToSenderName == 'Manager' ? 'Manager' : 'You',
                                            style: TextStyle(
                                              fontSize: 9.5.rf,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            _replyPreviewText(conversation.repliedToText, conversation.repliedToImageUrl),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 9.5.rf,
                                              color: Colors.white.withOpacity(0.8),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (conversation.repliedToImageUrl != null &&
                                        conversation.repliedToImageUrl!.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: CachedNetworkImage(
                                          imageUrl: conversation.repliedToImageUrl!,
                                          width: 30,
                                          height: 30,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            if (showImage) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Stack(
                                  children: [
                                    if (hasImage)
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
                                      )
                                    else
                                      Container(
                                        height: 20.h,
                                        width: double.infinity,
                                        color: Colors.white.withOpacity(0.15),
                                        child: const LoadingImage(),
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
                                      _MessageText(text: conversation.message, color: Colors.white),
                                ),
                              if (hasMessage) SizedBox(height: 0.3.h),
                            ] else if (hasMessage)
                              _MessageText(text: conversation.message, color: Colors.white),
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
                         if (conversation.isEdited == true) ...[
                           Text(
                             '(edited)  ',
                             style: AppTextStyles.smallLabel.copyWith(
                               color: Colors.grey.shade500,
                               fontSize: 10.sp,
                               fontStyle: FontStyle.italic,
                             ),
                           ),
                         ],
                         Text(
                           conversation.createdAt.getTimeInAmAndPm(),
                           style: AppTextStyles.smallLabel.copyWith(
                             color: Colors.grey.shade500,
                             fontSize: 12.sp,
                           ),
                         ),
                        SizedBox(width: 1.w),
                        if (conversation.isFailed == true)
                          GestureDetector(
                            onTap: () {},
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.error_outline_rounded, size: 14, color: Colors.red.shade400),
                                const SizedBox(width: 3),
                                Text('Tap to retry', style: TextStyle(fontSize: 9.sp, color: Colors.red.shade400)),
                              ],
                            ),
                          )
                        else
                          Icon(
                            conversation.isPending
                                ? Icons.access_time_rounded
                                : (conversation.isRead
                                    ? Icons.done_all_rounded
                                    : Icons.done_rounded),
                            size: 14,
                            color: conversation.isPending
                                ? Colors.grey.shade400
                                : (conversation.isRead
                                    ? AppColors.primary
                                    : Colors.grey.shade400),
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

String _replyPreviewText(String? text, String? imageUrl) {
  if (text != null && text.isNotEmpty && text != 'Photo') return text;
  if (imageUrl != null && imageUrl.isNotEmpty) return '📷 Photo';
  if (text == 'Photo') return '📷 Photo';
  return '';
}

class _MessageText extends StatefulWidget {
  final String text;
  final Color color;
  const _MessageText({required this.text, required this.color});

  @override
  State<_MessageText> createState() => _MessageTextState();
}

class _MessageTextState extends State<_MessageText> {
  bool _expanded = false;
  static const int _collapseThreshold = 8;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.estateInfoCardText.copyWith(
      color: widget.color,
      fontSize: 13.5.sp,
      height: 1.4,
    );

    // Check if text is long enough to need truncation
    final textPainter = TextPainter(
      text: TextSpan(text: widget.text, style: style),
      maxLines: _collapseThreshold,
      textDirection: ui.TextDirection.ltr,
    )..layout(maxWidth: double.infinity);

    final isLong = textPainter.didExceedMaxLines;

    if (!isLong) {
      return Text(widget.text, style: style);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.text,
          style: style,
          maxLines: _expanded ? null : 6,
          overflow: _expanded ? TextOverflow.visible : TextOverflow.fade,
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Text(
            _expanded ? 'Show less' : 'Read more',
            style: TextStyle(
              fontSize: 10.5.sp,
              color: widget.color.withOpacity(0.7),
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
              decorationColor: widget.color.withOpacity(0.5),
            ),
          ),
        ),
      ],
    );
  }
}
