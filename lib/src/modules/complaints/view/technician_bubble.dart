import 'dart:io';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/services/chat_media_storage_service.dart';
import 'package:filter_housing_management_app/src/common/widgets/rich_chat_text.dart';
import 'package:filter_housing_management_app/src/common/widgets/reply_media_thumbnail.dart';
import 'package:filter_housing_management_app/src/common/widgets/stacked_image_grid.dart';
import 'package:filter_housing_management_app/src/common/widgets/full_screen_photo_viewer.dart';
import 'package:filter_housing_management_app/src/common/widgets/chat_link_preview.dart';
import 'package:filter_housing_management_app/src/common/widgets/voice_note_player.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

class TechnicianBubble extends StatelessWidget {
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

  const TechnicianBubble({
    super.key,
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
    final isOutgoing = conversation.uid == complaint.assignedTechnicianId;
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
    final repliedMediaUrl = conversation.repliedToImageUrls.isNotEmpty
        ? conversation.repliedToImageUrls.first
        : conversation.repliedToImageUrl ?? '';
    final isRepliedVideo =
        ChatMediaStorageService.isVideoPath(repliedMediaUrl) ||
            ChatMediaStorageService.isVideoPath(
              conversation.repliedToLocalMediaPath ?? '',
            ) ||
            (conversation.repliedToThumbUrl?.isNotEmpty == true);

    final techName =
        conversation.authorName != null && conversation.authorName!.isNotEmpty
            ? conversation.authorName!
            : (complaint.assignedTechnicianName ?? 'Technician');

    final topLeft = isFirstInGroup ? 18.0 : 4.0;
    final bottomLeft = isLastInGroup ? 18.0 : 4.0;
    const topRight = 18.0;
    const bottomRight = 18.0;

    const accentColor = Color(0xFFD97706); // Amber / Technician color

    // Clamped bubble width so bubbles don't stretch excessively on tablets
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxBubbleWidth = (screenWidth * 0.72).clamp(260.0, 480.0);

    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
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
                  // ── Technician Header / Badge (above bubble) ──
                  if (isFirstInGroup)
                    Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.handyman_rounded,
                            size: 13,
                            color: accentColor,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'Technician • $techName',
                              style: AppTextStyles.titleRegular.copyWith(
                                  color: accentColor, letterSpacing: 0.2),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),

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
                            // ── Reply strip ──
                            if (hasReply)
                              GestureDetector(
                                onTap: () => onReplyTap
                                    ?.call(conversation.repliedToMsgId!),
                                child: Container(
                                  margin: const EdgeInsets.all(8),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    borderRadius: BorderRadius.circular(8),
                                    border: const Border(
                                      left: BorderSide(
                                        color: accentColor,
                                        width: 3,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        conversation.repliedToSenderName ?? '',
                                        style: AppTextStyles.titleRegular
                                            .copyWith(color: accentColor),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        conversation.repliedToText
                                                    ?.isNotEmpty ==
                                                true
                                            ? conversation.repliedToText!
                                            : (isRepliedVideo
                                                ? 'Video'
                                                : (repliedMediaUrl.isNotEmpty
                                                    ? 'Photo'
                                                    : 'Voice note')),
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.subtitleRegular
                                            .copyWith(
                                                color: Colors.grey.shade700),
                                      ),
                                      if (repliedMediaUrl.isNotEmpty ||
                                          conversation.repliedToThumbUrl
                                                  ?.isNotEmpty ==
                                              true ||
                                          conversation.repliedToLocalMediaPath
                                                  ?.isNotEmpty ==
                                              true) ...[
                                        const SizedBox(height: 6),
                                        ReplyMediaThumbnail(
                                          mediaUrl: repliedMediaUrl,
                                          thumbUrl:
                                              conversation.repliedToThumbUrl,
                                          localMediaPath: conversation
                                              .repliedToLocalMediaPath,
                                          isVideo: isRepliedVideo,
                                          size: 36,
                                        ),
                                      ],
                                    ],
                                  ),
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
                                mediaSizeText: mediaSizeText,
                                onDownload: onDownload,
                                onCancelDownload: onCancelDownload,
                                isDownloaded: remoteUrls.isNotEmpty &&
                                    localValid.length == remoteUrls.length,
                                blurRemoteMedia:
                                    remoteUrls.isNotEmpty && !hasAllLocalMedia,
                                loadLocalFile: loadLocalFile,
                                resolveLocalFile: resolveLocalFile,
                                loadingColor: Colors.amber.shade50,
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
                                  primaryColor: accentColor,
                                  buttonColor: accentColor,
                                  iconColor: accentColor,
                                  trackColor: const Color(0xFFD1D5DB),
                                  textColor: const Color(0xFF1F2937),
                                ),
                              ),

                            // ── Text Message ──
                            if (hasMessage)
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  14,
                                  showImage || hasVoiceNote ? 8 : 10,
                                  14,
                                  0,
                                ),
                                child: _MessageText(
                                  text: conversation.message,
                                  accentColor: accentColor,
                                  maxTextWidth: maxBubbleWidth - 28.0,
                                ),
                              ),
                            if (hasMessage)
                              ChatLinkPreview(
                                text: conversation.message,
                                padding:
                                    const EdgeInsets.fromLTRB(10, 6, 10, 0),
                              ),

                            // ── Timestamp ──
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 0, 10, 6),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (conversation.isEdited)
                                      Text(
                                        'edited · ',
                                        style: AppTextStyles.subtitleRegular
                                            .copyWith(
                                                // fontSize: 9.rf,
                                                color: Colors.grey.shade500,
                                                fontStyle: FontStyle.italic),
                                      ),
                                    Text(
                                      conversation.createdAt.getTimeInAmAndPm(),
                                      style: AppTextStyles.subtitleRegular
                                          .copyWith(
                                              // fontSize: 9.rf,
                                              color: Colors.grey.shade500),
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
        ],
      ),
    );
  }
}

class _MessageText extends StatefulWidget {
  final String text;
  final Color accentColor;
  final double? maxTextWidth;
  const _MessageText(
      {required this.text, required this.accentColor, this.maxTextWidth});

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
      color: const Color(0xFF1F2937),
      height: 1.4,
    );

    final screenWidth = MediaQuery.sizeOf(context).width;
    final bubbleLimit = (screenWidth * 0.72).clamp(260.0, 480.0);
    final availableWidth = widget.maxTextWidth ?? (bubbleLimit - 28.0);

    final textPainter = TextPainter(
      text: TextSpan(text: message, style: style),
      maxLines: _collapseThreshold,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: availableWidth);

    if (!textPainter.didExceedMaxLines) {
      return RichChatText(
        text: message,
        defaultStyle: style,
        linkColor: widget.accentColor,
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
          linkColor: widget.accentColor,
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
                  color: widget.accentColor,
                  decoration: TextDecoration.underline,
                  decorationColor: widget.accentColor.withValues(alpha: 0.5)),
            ),
          ),
        ),
      ],
    );
  }
}
