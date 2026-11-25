// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:io';
import 'dart:ui' as ui;
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/services/chat_media_storage_service.dart';
import 'package:filter_housing_management_app/src/common/widgets/voice_note_player.dart';
import 'package:filter_housing_management_app/src/common/widgets/stacked_image_grid.dart';
import 'package:filter_housing_management_app/src/common/widgets/full_screen_photo_viewer.dart';
import 'package:filter_housing_management_app/src/common/widgets/chat_link_preview.dart';
import 'package:filter_housing_management_app/src/common/widgets/rich_chat_text.dart';
import 'package:filter_housing_management_app/src/common/widgets/reply_media_thumbnail.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

class UserBubble extends StatelessWidget {
  final EstateUser user;
  final Complaint complaint;
  final ComplaintConversation conversation;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final VoidCallback? onLongPress;
  final void Function(String messageId)? onReplyTap;
  final VoidCallback? onCancelUpload;
  final VoidCallback? onRetrySend;
  final double? uploadProgress;
  final String? uploadSizeText;
  final VoidCallback? onDownload;
  final VoidCallback? onCancelDownload;
  final bool isDownloading;
  final double? downloadProgress;
  final String? mediaSizeText;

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
    this.onRetrySend,
    this.uploadProgress,
    this.uploadSizeText,
    this.onDownload,
    this.onCancelDownload,
    this.isDownloading = false,
    this.downloadProgress,
    this.mediaSizeText,
  });

  @override
  Widget build(BuildContext context) {
    final localValid = conversation.localMediaPaths.where((p) {
      try {
        return File(p).existsSync();
      } catch (_) {
        return false;
      }
    }).toList();

    final remoteUrls = ChatMediaStorageService.orderedMediaUrls(
      imageUrls: conversation.imageUrls,
      imageUrl: conversation.imageUrl,
      videoUrls: conversation.videoUrls,
    );
    final hasAllLocalMedia =
        remoteUrls.isNotEmpty && localValid.length == remoteUrls.length;
    final List<String> validImages;
    if (conversation.isVoiceNote) {
      validImages = const <String>[];
    } else if (remoteUrls.isNotEmpty) {
      validImages = hasAllLocalMedia ? localValid : remoteUrls;
    } else {
      validImages = localValid;
    }
    final LocalGalleryFileLoader? loadLocalFile = remoteUrls.isEmpty
        ? null
        : (index, onProgress, onWaiting, shouldCancel) {
            final url = remoteUrls[index];
            return ChatMediaStorageService.instance.ensureAttachmentDownloaded(
              url: url,
              type: ChatMediaStorageService.isVideoPath(url)
                  ? ChatMediaType.video
                  : ChatMediaType.image,
              messageId: conversation.id,
              index: index,
              onProgress: onProgress,
              shouldCancel: shouldCancel,
            );
          };
    final LocalGalleryFileResolver? resolveLocalFile = remoteUrls.isEmpty
        ? null
        : (index) {
            final url = remoteUrls[index];
            return ChatMediaStorageService.instance.findExistingAttachment(
              url: url,
              type: ChatMediaStorageService.isVideoPath(url)
                  ? ChatMediaType.video
                  : ChatMediaType.image,
              messageId: conversation.id,
              index: index,
            );
          };

    final hasImages = validImages.isNotEmpty;
    final hasVoiceNote = (conversation.voiceNoteUrl != null &&
            conversation.voiceNoteUrl!.isNotEmpty) ||
        (conversation.isVoiceNote && localValid.isNotEmpty);
    final voiceAudioUrl = (conversation.isVoiceNote && localValid.isNotEmpty)
        ? localValid.first
        : (conversation.voiceNoteUrl ?? '');
    final isUploadingImage =
        !hasImages && conversation.message.isEmpty && !hasVoiceNote;
    final showImage = hasImages || isUploadingImage;
    final hasMessage = conversation.message.isNotEmpty;
    final hasReply = conversation.repliedToMsgId != null;
    final readers = conversation.readByUids
        .where((uid) =>
            uid != conversation.uid && conversation.recipientUids.contains(uid))
        .toSet();
    final readerNames = readers.map((uid) {
      if (uid == complaint.assignedTechnicianId) {
        return complaint.assignedTechnicianName ?? 'Technician';
      }
      return 'Manager';
    }).toList();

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
              constraints:
                  BoxConstraints(maxWidth: maxBubbleWidth, minWidth: 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                                  thumbUrl: conversation.repliedToThumbUrl,
                                  localMediaPath:
                                      conversation.repliedToLocalMediaPath,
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
                                uploadSizeText: uploadSizeText,
                                isDownloading: isDownloading,
                                downloadProgress: downloadProgress,
                                mediaSizeText: mediaSizeText ??
                                    (conversation.fileSizeBytes == null
                                        ? null
                                        : ChatMediaStorageService.formatBytes(
                                            conversation.fileSizeBytes!)),
                                onDownload: onDownload,
                                onCancelDownload: onCancelDownload,
                                isDownloaded: remoteUrls.isNotEmpty &&
                                    localValid.length == remoteUrls.length,
                                blurRemoteMedia:
                                    remoteUrls.isNotEmpty && !hasAllLocalMedia,
                                loadLocalFile: loadLocalFile,
                                resolveLocalFile: resolveLocalFile,
                                loadingColor:
                                    Colors.white.withValues(alpha: 0.14),
                                thumbUrl: conversation.thumbUrl,
                                videoDurationSeconds:
                                    conversation.videoDurationSeconds,
                              ),

                            // ── Voice Note ──
                            if (hasVoiceNote)
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(10, 8, 10, 0),
                                child: VoiceNotePlayer(
                                  audioUrl: voiceAudioUrl,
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
                            if (hasMessage)
                              ChatLinkPreview(
                                text: conversation.message,
                                padding:
                                    const EdgeInsets.fromLTRB(10, 6, 10, 0),
                              ),

                            //  Timestamp + ticks (inside bubble)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 0, 10, 6),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (conversation.isEdited == true)
                                      Text(
                                        'edited ',
                                        style: AppTextStyles.subtitleRegular
                                            .copyWith(
                                                // fontSize: 9.rf,
                                                color: Colors.white
                                                    .withValues(alpha: 0.6),
                                                fontStyle: FontStyle.italic),
                                      ),
                                    Text(
                                      conversation.createdAt.getTimeInAmAndPm(),
                                      style: AppTextStyles.subtitleRegular
                                          .copyWith(
                                              // fontSize: 9.rf,
                                              color: Colors.white
                                                  .withValues(alpha: 0.65)),
                                    ),
                                    const SizedBox(width: 3),
                                    if (conversation.isFailed &&
                                        onRetrySend != null) ...[
                                      Text(
                                        'Retry',
                                        style: AppTextStyles.subtitleRegular
                                            .copyWith(
                                          // fontSize: 9.rf,
                                          color: Colors.redAccent,
                                        ),
                                      ),
                                      Tooltip(
                                        message: conversation.lastError ??
                                            'Tap to retry',
                                        child: IconButton(
                                          onPressed: onRetrySend,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(
                                            minWidth: 18,
                                            minHeight: 18,
                                          ),
                                          icon: const Icon(
                                            Icons.refresh_rounded,
                                            size: 14,
                                            color: Colors.redAccent,
                                          ),
                                        ),
                                      ),
                                    ] else
                                      Icon(
                                        conversation.isPending
                                            ? Icons.access_time_rounded
                                            : (conversation.isRead
                                                ? Icons.done_all_rounded
                                                : Icons.done_rounded),
                                        size: 13,
                                        color: conversation.isPending
                                            ? Colors.white
                                                .withValues(alpha: 0.4)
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
                  if (conversation.uid == user.uid &&
                      !conversation.isPending &&
                      !conversation.isFailed &&
                      conversation.recipientUids.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: SizedBox(
                        width: double.infinity,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            readerNames.isEmpty
                                ? (conversation.isRead
                                    ? 'Seen'
                                    : 'Not seen')
                                : 'Seen by ${readerNames.join(', ')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.subtitleRegular.copyWith(
                              fontSize: 9.rf,
                              color: AppColors.textMuted,
                            ),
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
  final String? thumbUrl;
  final String? localMediaPath;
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
    this.thumbUrl,
    this.localMediaPath,
    required this.accentColor,
    required this.nameColor,
    required this.textColor,
    required this.bgColor,
    required this.topLeftRadius,
  });

  @override
  Widget build(BuildContext context) {
    final allImages = imageUrls.isNotEmpty
        ? imageUrls
        : (imageUrl != null && imageUrl!.isNotEmpty ? [imageUrl!] : <String>[]);
    final previewUrl = allImages.isNotEmpty ? allImages.first : '';
    final isVideoReply = ChatMediaStorageService.isVideoPath(
          localMediaPath ?? previewUrl,
        ) ||
        (thumbUrl?.isNotEmpty == true);
    final hasImg = allImages.isNotEmpty ||
        (thumbUrl?.isNotEmpty == true) ||
        (localMediaPath?.isNotEmpty == true);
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
                            style: AppTextStyles.titleRegular
                                .copyWith(color: nameColor),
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
                              else if (isVideoReply ||
                                  _isVideoReply(text, imageUrl))
                                Padding(
                                  padding:
                                      const EdgeInsets.only(right: 4, top: 1),
                                  child: Icon(Icons.videocam_rounded,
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
                                  style: AppTextStyles.subtitleRegular
                                      .copyWith(color: textColor),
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
                          ReplyMediaThumbnail(
                            mediaUrl: previewUrl,
                            thumbUrl: thumbUrl,
                            localMediaPath: localMediaPath,
                            isVideo: isVideoReply,
                            size: 36,
                          ),
                          if (allImages.length > 1)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 3, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.7),
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(4),
                                    bottomRight: Radius.circular(5),
                                  ),
                                ),
                                child: Text(
                                  '+${allImages.length}',
                                  style: AppTextStyles.titleRegular.copyWith(
                                      fontSize: 9.rf, color: Colors.white),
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

bool _isVideoReply(String? text, String? imageUrl) =>
    text == 'Video' ||
    (text != null && RegExp(r'^\d+ Videos$').hasMatch(text)) ||
    (imageUrl != null && ChatMediaStorageService.isVideoPath(imageUrl));

bool _isPhotoReply(String? text, String? imageUrl) =>
    (imageUrl != null &&
        imageUrl.isNotEmpty &&
        !ChatMediaStorageService.isVideoPath(imageUrl)) ||
    (text != null &&
        (text == 'Photo' || RegExp(r'^\d+ Photos$').hasMatch(text)));

String _replyPreviewText(String? text, String? imageUrl,
    [List<String>? imageUrls]) {
  if (_isVoiceNoteReply(text)) return text!;
  if (_isVideoReply(text, imageUrl)) {
    if (text != null &&
        text.isNotEmpty &&
        text != 'Photo' &&
        text != 'Video' &&
        !RegExp(r'^\d+ (Photos|Videos)$').hasMatch(text)) {
      return text;
    }
    return 'Video';
  }
  final count = (imageUrls != null && imageUrls.isNotEmpty)
      ? imageUrls.length
      : ((imageUrl != null && imageUrl.isNotEmpty) ? 1 : 0);
  if (count > 0 || _isPhotoReply(text, imageUrl)) {
    if (text != null &&
        text.isNotEmpty &&
        text != 'Photo' &&
        !RegExp(r'^\d+ Photos$').hasMatch(text)) return text;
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
    const heightBehavior =
        TextHeightBehavior(applyHeightToLastDescent: false);
    final message = widget.text.trim();
    final style = AppTextStyles.chatRegular(
      color: widget.color,
      height: 1.48,
    );

    final screenWidth = MediaQuery.sizeOf(context).width;
    final bubbleLimit = (screenWidth * 0.72).clamp(260.0, 480.0);
    final availableWidth = widget.maxTextWidth ?? (bubbleLimit - 30.0);

    final textPainter = TextPainter(
      text: TextSpan(text: message, style: style),
      maxLines: _collapseThreshold,
      textDirection: ui.TextDirection.ltr,
    )..layout(maxWidth: availableWidth);

    if (!textPainter.didExceedMaxLines) {
      return RichChatText(
        text: message,
        defaultStyle: style,
        linkColor: const Color(0xFFFDE047),
        isDeleted: false,
        textHeightBehavior: heightBehavior,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        RichChatText(
          text: message,
          defaultStyle: style,
          linkColor: const Color(0xFFFDE047),
          isDeleted: false,
          textHeightBehavior: heightBehavior,
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(
              _expanded ? 'See less' : 'Read more',
              style: AppTextStyles.titleRegular.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                  decoration: TextDecoration.underline,
                  decorationColor: Colors.white.withValues(alpha: 0.5)),
            ),
          ),
        ),
      ],
    );
  }
}
