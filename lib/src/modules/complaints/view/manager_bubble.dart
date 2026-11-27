import 'dart:io';
import 'dart:ui' as ui;
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/services/chat_media_storage_service.dart';
import 'package:filter_housing_management_app/src/common/widgets/rich_chat_text.dart';
import 'package:filter_housing_management_app/src/common/widgets/reply_media_thumbnail.dart';
import 'package:filter_housing_management_app/src/common/widgets/voice_note_player.dart';
import 'package:filter_housing_management_app/src/common/widgets/stacked_image_grid.dart';
import 'package:filter_housing_management_app/src/common/widgets/full_screen_photo_viewer.dart';
import 'package:filter_housing_management_app/src/common/widgets/chat_link_preview.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

class ManagerBubble extends StatelessWidget {
  final EstateUser manager;
  final Complaint complaint;
  final ComplaintConversation conversation;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final VoidCallback? onLongPress;
  final void Function(String messageId)? onReplyTap;
  final VoidCallback? onDownload;
  final VoidCallback? onCancelDownload;
  final bool isDownloading;
  final double? downloadProgress;
  final String? mediaSizeText;

  const ManagerBubble({
    super.key,
    required this.manager,
    required this.complaint,
    required this.conversation,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    this.onLongPress,
    this.onReplyTap,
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
    final showImage = hasImages;
    final hasMessage = conversation.message.isNotEmpty;
    final hasReply = conversation.repliedToMsgId != null;
    final isOutgoing = conversation.uid == manager.uid;
    final readers = conversation.readByUids
        .where((uid) =>
            uid != conversation.uid && conversation.recipientUids.contains(uid))
        .toSet();
    final readerNames = readers.map((uid) {
      if (uid == complaint.userId) return 'Resident';
      if (uid == complaint.assignedTechnicianId) {
        return complaint.assignedTechnicianName ?? 'Technician';
      }
      return 'Manager';
    }).toList();

    // Dynamic cluster corners — left side adapts, right always round
    final topLeft = isFirstInGroup ? 18.0 : 4.0;
    final bottomLeft = isLastInGroup ? 18.0 : 4.0;
    final managerName =
        conversation.authorName != null && conversation.authorName!.isNotEmpty
            ? conversation.authorName!
            : (manager.name.isNotEmpty ? manager.name : 'Estate Management');

    final bool hasTechnician = complaint.assignedTechnicianId != null &&
        complaint.assignedTechnicianId!.trim().isNotEmpty;
    final bool showIdentifier = hasTechnician && isFirstInGroup;

    const topRight = 18.0;
    const bottomRight = 18.0;

    // Clamped bubble width so bubbles don't stretch excessively on tablets
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxBubbleWidth = (screenWidth * 0.72).clamp(260.0, 480.0);

    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        // min so the Row never fills the full width and overflows
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // IntrinsicWidth: bubble is only as wide as content (WhatsApp-style)
          IntrinsicWidth(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: maxBubbleWidth,
                minWidth: 0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Manager Header (only when technician is assigned and first in group) ──
                  if (showIdentifier)
                    Padding(
                      padding: const EdgeInsets.only(left: 6, bottom: 3),
                      child: Text(
                        managerName,
                        style: AppTextStyles.titleRegular.copyWith(
                            color: AppColors.primary, letterSpacing: 0.2),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                  // ── Bubble (long-press for options) ──
                  GestureDetector(
                    onLongPress: onLongPress,
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(topLeft),
                        bottomLeft: Radius.circular(bottomLeft),
                        topRight: const Radius.circular(topRight),
                        bottomRight: const Radius.circular(bottomRight),
                      ),
                      child: Container(
                        color: const Color(0xFFECEFF4),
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
                                          ? 'Manager'
                                          : (conversation.repliedToSenderName ??
                                              ''),
                                  text: conversation.repliedToText,
                                  imageUrl: conversation.repliedToImageUrl,
                                  imageUrls: conversation.repliedToImageUrls,
                                  thumbUrl: conversation.repliedToThumbUrl,
                                  localMediaPath:
                                      conversation.repliedToLocalMediaPath,
                                  accentColor: AppColors.primary,
                                  nameColor: AppColors.primary,
                                  textColor: const Color(0xFF6B7280),
                                  bgColor:
                                      AppColors.primary.withValues(alpha: 0.09),
                                  topLeftRadius: topLeft,
                                ),
                              ),

                            // ── Stacked Images (tap = full-screen slideshow) ──
                            if (showImage)
                              StackedImageGrid(
                                imageUrls: validImages,
                                timestamp: conversation.createdAt,
                                description: conversation.message,
                                isUploading: false,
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
                                loadingColor: const Color(0xFFDDE1E9),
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
                                  primaryColor: AppColors.primary,
                                  buttonColor: AppColors.primary,
                                  iconColor: AppColors.primary,
                                  trackColor: const Color(0xFFD1D5DB),
                                  textColor: const Color(0xFF1F2937),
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
                                  color: const Color(0xFF1C1E24),
                                  maxTextWidth: maxBubbleWidth - 30.0,
                                ),
                              ),
                            if (hasMessage)
                              ChatLinkPreview(
                                text: conversation.message,
                                padding:
                                    const EdgeInsets.fromLTRB(10, 6, 10, 0),
                              ),

                            //  Timestamp (inside bubble, right-aligned)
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
                                                color: const Color(0xFF9CA3AF),
                                                fontStyle: FontStyle.italic),
                                      ),
                                    Text(
                                      conversation.createdAt.getTimeInAmAndPm(),
                                      style: AppTextStyles.subtitleRegular
                                          .copyWith(
                                              // fontSize: 9.rf,
                                              
                                              color: const Color(0xFF9CA3AF)),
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
          // No trailing SizedBox   Align handles the left positioning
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

// ─────────────────────────────────────────────────────────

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
        linkColor: AppColors.primary,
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
          linkColor: AppColors.primary,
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
                  color: AppColors.primary,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.primary.withValues(alpha: 0.5)),
            ),
          ),
        ),
      ],
    );
  }
}
