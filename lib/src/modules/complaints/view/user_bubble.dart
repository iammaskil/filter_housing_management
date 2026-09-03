// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/widgets/full_screen_photo_viewer.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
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

  void _showFullPhotoDialog(
      BuildContext context, String imageUrl, DateTime timestamp) {
    FullScreenPhotoViewer.open(
      context,
      imageProvider: CachedNetworkImageProvider(imageUrl),
      description: '',
      timestamp: timestamp,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = conversation.imageUrl.isNotEmpty;
    final isUploadingImage =
        conversation.imageUrl.isEmpty && conversation.message.isEmpty;
    final showImage = hasImage || isUploadingImage;
    final hasMessage = conversation.message.isNotEmpty;
    final hasReply = conversation.repliedToMsgId != null;

    // Dynamic cluster corners â€” right side adapts, left always round
    final topRight = isFirstInGroup ? 18.0 : 4.0;
    final bottomRight = isLastInGroup ? 18.0 : 4.0;
    const topLeft = 18.0;
    const bottomLeft = 18.0;

    return Align(
      alignment: Alignment.centerRight,
      child: Row(
        // min so the Row never fills the full width and overflows
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // IntrinsicWidth: bubble wraps to content, max 68% of screen
          IntrinsicWidth(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 68.w, minWidth: 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // â”€â”€ Bubble (long-press for options) â”€â”€
                  GestureDetector(
                    onLongPress: onLongPress,
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(topLeft),
                        bottomLeft: const Radius.circular(bottomLeft),
                        topRight: Radius.circular(topRight),
                        bottomRight: Radius.circular(bottomRight),
                      ),
                      child: Container(
                        color: AppColors.primary,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // â”€â”€ Reply strip (tap = scroll to quoted msg) â”€â”€
                            if (hasReply)
                              GestureDetector(
                                onTap: () => onReplyTap
                                    ?.call(conversation.repliedToMsgId!),
                                child: _ReplyStrip(
                                  senderLabel:
                                      conversation.repliedToSenderName ==
                                              'Manager'
                                          ? 'You'
                                          : (conversation
                                                  .repliedToSenderName ??
                                              ''),
                                  text: conversation.repliedToText,
                                  imageUrl: conversation.repliedToImageUrl,
                                  accentColor: Colors.white.withOpacity(0.5),
                                  nameColor: Colors.white,
                                  textColor: Colors.white.withOpacity(0.72),
                                  bgColor: Colors.black.withOpacity(0.18),
                                  topLeftRadius: topLeft,
                                ),
                              ),

                            // â”€â”€ Image (tap = full-screen viewer) â”€â”€
                            if (showImage)
                              GestureDetector(
                                onTap: hasImage
                                    ? () => _showFullPhotoDialog(
                                          context,
                                          conversation.imageUrl,
                                          conversation.createdAt,
                                        )
                                    : null,
                                child: _ImageArea(
                                  hasImage: hasImage,
                                  imageUrl: conversation.imageUrl,
                                  loadingColor: Colors.white.withOpacity(0.14),
                                ),
                              ),

                            // â”€â”€ Text â”€â”€
                            if (hasMessage)
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  3.5.w,
                                  showImage
                                      ? 0.8.h
                                      : (hasReply ? 0.6.h : 1.h),
                                  5.w,
                                  0,
                                ),
                                child: _MessageText(
                                  text: conversation.message,
                                  color: Colors.white,
                                ),
                              ),

                            // â”€â”€ Timestamp + ticks (inside bubble) â”€â”€
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                  8.w, 0.3.h, 2.5.w, 0.8.h),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (conversation.isEdited == true)
                                      Text(
                                        'edited Â· ',
                                        style: TextStyle(
                                          color:
                                              Colors.white.withOpacity(0.6),
                                          fontSize: 7.rf,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    Text(
                                      conversation.createdAt
                                          .getTimeInAmAndPm(),
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.65),
                                        fontSize: 8.rf,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    Icon(
                                      conversation.isPending
                                          ? Icons.access_time_rounded
                                          : (conversation.isRead
                                              ? Icons.done_all_rounded
                                              : Icons.done_rounded),
                                      size: 13,
                                      color: conversation.isPending
                                          ? Colors.white.withOpacity(0.4)
                                          : (conversation.isRead
                                              ? Colors.white
                                              : Colors.white.withOpacity(0.5)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // No leading SizedBox â€” Align(centerRight) handles positioning
        ],
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _ReplyStrip extends StatelessWidget {
  final String senderLabel;
  final String? text;
  final String? imageUrl;
  final Color accentColor;
  final Color nameColor;
  final Color textColor;
  final Color bgColor;
  final double topLeftRadius;

  const _ReplyStrip({
    required this.senderLabel,
    required this.text,
    required this.imageUrl,
    required this.accentColor,
    required this.nameColor,
    required this.textColor,
    required this.bgColor,
    required this.topLeftRadius,
  });

  @override
  Widget build(BuildContext context) {
    final hasImg = imageUrl != null && imageUrl!.isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(topLeftRadius),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            senderLabel,
                            style: TextStyle(
                              fontSize: 9.5.rf,
                              fontWeight: FontWeight.w700,
                              color: nameColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _replyPreviewText(text, imageUrl),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9.rf,
                              color: textColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasImg) ...[
                      const SizedBox(width: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: CachedNetworkImage(
                          imageUrl: imageUrl!,
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _ImageArea extends StatelessWidget {
  final bool hasImage;
  final String imageUrl;
  final Color loadingColor;

  const _ImageArea({
    required this.hasImage,
    required this.imageUrl,
    required this.loadingColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 65.w,
      height: 20.h,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasImage)
            CachedNetworkImage(
              imageUrl: imageUrl,
              fit: BoxFit.cover,
              placeholder: (_, __) =>
                  Container(color: loadingColor, child: const LoadingImage()),
              errorWidget: (_, __, ___) => Container(
                color: loadingColor,
                child: Icon(Icons.broken_image_outlined,
                    color: Colors.white.withOpacity(0.5)),
              ),
            )
          else
            Container(color: loadingColor, child: const LoadingImage()),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 36,
              color: Colors.black.withOpacity(0.22),
            ),
          ),
          Positioned(
            right: 8,
            bottom: 8,
            child: Icon(Icons.zoom_out_map_rounded,
                size: 16, color: Colors.white.withOpacity(0.9)),
          ),
        ],
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

String _replyPreviewText(String? text, String? imageUrl) {
  if (text != null && text.isNotEmpty && text != 'Photo') return text;
  if (imageUrl != null && imageUrl.isNotEmpty) return 'ðŸ“· Photo';
  if (text == 'Photo') return 'ðŸ“· Photo';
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
    final style = TextStyle(
      color: widget.color,
      fontSize: 10.5.rf,
      height: 1.48,
      fontWeight: FontWeight.w500,
    );

    final textPainter = TextPainter(
      text: TextSpan(text: widget.text, style: style),
      maxLines: _collapseThreshold,
      textDirection: ui.TextDirection.ltr,
    )..layout(maxWidth: double.infinity);

    if (!textPainter.didExceedMaxLines) {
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
              fontSize: 10.rf,
              color: Colors.white.withOpacity(0.85),
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
              decorationColor: Colors.white.withOpacity(0.4),
            ),
          ),
        ),
      ],
    );
  }
}
