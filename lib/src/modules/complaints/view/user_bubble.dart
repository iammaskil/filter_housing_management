// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/voice_note_player.dart';
import 'package:filter_housing_management_app/src/common/widgets/stacked_image_grid.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';

class UserBubble extends StatelessWidget {
  final EstateUser user;
  final Complaint complaint;
  final ComplaintConversation conversation;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final VoidCallback? onLongPress;
  final void Function(String messageId)? onReplyTap;
  final VoidCallback? onCancelUpload;
  final double? uploadProgress;

  const UserBubble({
    super.key,
    required this.user,
    required this.complaint,
    required this.conversation,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    this.onLongPress,
    this.onReplyTap,
    this.onCancelUpload,
    this.uploadProgress,
  });

  @override
  Widget build(BuildContext context) {
    final hasImages =
        conversation.imageUrls.isNotEmpty || conversation.imageUrl.isNotEmpty;
    final validImages = conversation.imageUrls.isNotEmpty
        ? conversation.imageUrls
        : (conversation.imageUrl.isNotEmpty
            ? [conversation.imageUrl]
            : const <String>[]);
    final hasVoiceNote = conversation.voiceNoteUrl != null &&
        conversation.voiceNoteUrl!.isNotEmpty;
    final isUploadingImage =
        !hasImages && conversation.message.isEmpty && !hasVoiceNote;
    final showImage = hasImages || isUploadingImage;
    final hasMessage = conversation.message.isNotEmpty;
    final hasReply = conversation.repliedToMsgId != null;

    // Dynamic cluster corners — right side adapts, left always round
    final topRight = isFirstInGroup ? 18.0 : 4.0;
    final bottomRight = isLastInGroup ? 18.0 : 4.0;
    const topLeft = 18.0;
    const bottomLeft = 18.0;

    // Clamped bubble width so bubbles don't stretch excessively on tablets
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxBubbleWidth = (screenWidth * 0.72).clamp(260.0, 480.0);

    return Align(
      alignment: Alignment.centerRight,
      child: Row(
        // min so the Row never fills the full width and overflows
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // IntrinsicWidth: bubble wraps to content, max 72% of screen (clamped for tablets)
          IntrinsicWidth(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxBubbleWidth, minWidth: 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Bubble (long-press for options) ──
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
                            // ── Reply strip (tap = scroll to quoted msg) ──
                            if (hasReply)
                              GestureDetector(
                                onTap: () => onReplyTap
                                    ?.call(conversation.repliedToMsgId!),
                                child: _ReplyStrip(
                                  senderLabel:
                                      conversation.repliedToSenderName ==
                                              'Manager'
                                          ? 'You'
                                          : (conversation.repliedToSenderName ??
                                              ''),
                                  text: conversation.repliedToText,
                                  imageUrl: conversation.repliedToImageUrl,
                                  imageUrls: conversation.repliedToImageUrls,
                                  accentColor:
                                      Colors.white.withValues(alpha: 0.5),
                                  nameColor: Colors.white,
                                  textColor:
                                      Colors.white.withValues(alpha: 0.72),
                                  bgColor: Colors.black.withValues(alpha: 0.18),
                                  topLeftRadius: topLeft,
                                ),
                              ),

                            // ── Stacked Images (tap = full-screen slideshow) ──
                            if (showImage)
                              StackedImageGrid(
                                imageUrls: validImages,
                                timestamp: conversation.createdAt,
                                description: conversation.message,
                                isUploading: conversation.isPending &&
                                    (isUploadingImage ||
                                        validImages
                                            .any((u) => !u.startsWith('http'))),
                                uploadProgress: uploadProgress,
                                onCancelUpload: onCancelUpload,
                                loadingColor:
                                    Colors.white.withValues(alpha: 0.14),
                              ),

                            // ── Voice Note ──
                            if (hasVoiceNote)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                                child: VoiceNotePlayer(
                                  audioUrl: conversation.voiceNoteUrl!,
                                  durationSeconds:
                                      conversation.voiceNoteDurationSeconds,
                                  primaryColor: Colors.white,
                                  buttonColor: Colors.white,
                                  iconColor: Colors.white,
                                  trackColor:
                                      Colors.white.withValues(alpha: 0.35),
                                  textColor: Colors.white,
                                ),
                              ),

                            if (hasMessage)
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  14,
                                  showImage ? 8 : (hasReply ? 6 : 9),
                                  16,
                                  0,
                                ),
                                child: _MessageText(
                                  text: conversation.message,
                                  color: Colors.white,
                                  maxTextWidth: maxBubbleWidth - 30.0,
                                ),
                              ),

                            //  Timestamp + ticks (inside bubble)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 3, 10, 6),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (conversation.isEdited == true)
                                      Text(
                                        'edited Â· ',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.6),
                                          fontSize: 7.rf,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    Text(
                                      conversation.createdAt.getTimeInAmAndPm(),
                                      style: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.65),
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
                                          ? Colors.white.withValues(alpha: 0.4)
                                          : (conversation.isRead
                                              ? Colors.white
                                              : Colors.white
                                                  .withValues(alpha: 0.5)),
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
          // No leading SizedBox   Align(centerRight) handles positioning
        ],
      ),
    );
  }
}

class _ReplyStrip extends StatelessWidget {
  final String senderLabel;
  final String? text;
  final String? imageUrl;
  final List<String> imageUrls;
  final Color accentColor;
  final Color nameColor;
  final Color textColor;
  final Color bgColor;
  final double topLeftRadius;

  const _ReplyStrip({
    required this.senderLabel,
    required this.text,
    required this.imageUrl,
    this.imageUrls = const [],
    required this.accentColor,
    required this.nameColor,
    required this.textColor,
    required this.bgColor,
    required this.topLeftRadius,
  });

  @override
  Widget build(BuildContext context) {
    final allImages = imageUrls.isNotEmpty ? imageUrls : (imageUrl != null && imageUrl!.isNotEmpty ? [imageUrl!] : <String>[]);
    final hasImg = allImages.isNotEmpty;
    final previewUrl = allImages.isNotEmpty ? allImages.first : '';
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_isVoiceNoteReply(text))
                                Padding(
                                  padding:
                                      const EdgeInsets.only(right: 4, top: 1),
                                  child: Icon(Icons.mic_rounded,
                                      size: 12, color: textColor),
                                )
                              else if (_isPhotoReply(text, imageUrl))
                                Padding(
                                  padding:
                                      const EdgeInsets.only(right: 4, top: 1),
                                  child: Icon(Icons.photo_rounded,
                                      size: 12, color: textColor),
                                ),
                              Expanded(
                                child: Text(
                                  _replyPreviewText(text, imageUrl, allImages),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.rf,
                                    color: textColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (hasImg) ...[
                      const SizedBox(width: 8),
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: CachedNetworkImage(
                              imageUrl: previewUrl,
                              width: 36,
                              height: 36,
                              fit: BoxFit.cover,
                            ),
                          ),
                          if (allImages.length > 1)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.7),
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(4),
                                    bottomRight: Radius.circular(5),
                                  ),
                                ),
                                child: Text(
                                  '+${allImages.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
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

bool _isVoiceNoteReply(String? text) =>
    text != null && (text == 'Voice note' || text.startsWith('Voice note ('));

bool _isPhotoReply(String? text, String? imageUrl) =>
    (imageUrl != null && imageUrl.isNotEmpty) ||
    (text != null &&
        (text == 'Photo' || RegExp(r'^\d+ Photos$').hasMatch(text)));

String _replyPreviewText(String? text, String? imageUrl, [List<String>? imageUrls]) {
  if (_isVoiceNoteReply(text)) return text!;
  final count = (imageUrls != null && imageUrls.isNotEmpty)
      ? imageUrls.length
      : ((imageUrl != null && imageUrl.isNotEmpty) ? 1 : 0);
  if (count > 0 || _isPhotoReply(text, imageUrl)) {
    if (text != null && text.isNotEmpty && text != 'Photo' && !RegExp(r'^\d+ Photos$').hasMatch(text)) return text;
    if (count > 1) return '$count Photos';
    return 'Photo';
  }
  if (text != null && text.isNotEmpty) return text;
  return '';
}

class _MessageText extends StatefulWidget {
  final String text;
  final Color color;
  final double? maxTextWidth;
  const _MessageText(
      {required this.text, required this.color, this.maxTextWidth});

  @override
  State<_MessageText> createState() => _MessageTextState();
}

class _MessageTextState extends State<_MessageText> {
  bool _expanded = false;
  static const int _collapseThreshold = 20;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: widget.color,
      fontSize: 10.5.rf,
      height: 1.48,
      fontWeight: FontWeight.w500,
    );

    final screenWidth = MediaQuery.sizeOf(context).width;
    final bubbleLimit = (screenWidth * 0.72).clamp(260.0, 480.0);
    final availableWidth = widget.maxTextWidth ?? (bubbleLimit - 30.0);

    final textPainter = TextPainter(
      text: TextSpan(text: widget.text, style: style),
      maxLines: _collapseThreshold,
      textDirection: ui.TextDirection.ltr,
    )..layout(maxWidth: availableWidth);

    if (!textPainter.didExceedMaxLines) {
      return Text(widget.text, style: style);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.text,
          style: style,
          maxLines: _expanded ? null : _collapseThreshold,
          overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(
              _expanded ? 'See less' : 'Read more',
              style: TextStyle(
                fontSize: 10.rf,
                color: Colors.white.withValues(alpha: 0.9),
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
                decorationColor: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
