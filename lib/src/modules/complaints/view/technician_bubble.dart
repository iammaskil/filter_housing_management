import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/stacked_image_grid.dart';
import 'package:filter_housing_management_app/src/common/widgets/voice_note_player.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';

class TechnicianBubble extends StatelessWidget {
  final Complaint complaint;
  final ComplaintConversation conversation;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final VoidCallback? onLongPress;
  final void Function(String messageId)? onReplyTap;

  const TechnicianBubble({
    super.key,
    required this.complaint,
    required this.conversation,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    this.onLongPress,
    this.onReplyTap,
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
    final showImage = hasImages;
    final hasMessage = conversation.message.isNotEmpty;
    final hasReply = conversation.repliedToMsgId != null;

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
                              style: TextStyle(
                                fontSize: 10.rf,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                                letterSpacing: 0.2,
                              ),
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
                                        style: TextStyle(
                                          fontSize: 9.rf,
                                          fontWeight: FontWeight.bold,
                                          color: accentColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        conversation.repliedToText ?? '',
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.rf,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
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
                                loadingColor: Colors.amber.shade50,
                              ),

                            // ── Voice Note ──
                            if (hasVoiceNote)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                                child: VoiceNotePlayer(
                                  audioUrl: conversation.voiceNoteUrl!,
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

                            // ── Timestamp ──
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 3, 10, 6),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (conversation.isEdited)
                                      Text(
                                        'edited · ',
                                        style: TextStyle(
                                          color: Colors.grey.shade500,
                                          fontSize: 7.rf,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    Text(
                                      conversation.createdAt.getTimeInAmAndPm(),
                                      style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 8.rf,
                                        fontWeight: FontWeight.w500,
                                      ),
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
  const _MessageText({required this.text, required this.accentColor, this.maxTextWidth});

  @override
  State<_MessageText> createState() => _MessageTextState();
}

class _MessageTextState extends State<_MessageText> {
  bool _expanded = false;
  static const int _collapseThreshold = 20;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: const Color(0xFF1F2937),
      fontSize: 12.5.rf,
      height: 1.4,
    );

    final screenWidth = MediaQuery.sizeOf(context).width;
    final bubbleLimit = (screenWidth * 0.72).clamp(260.0, 480.0);
    final availableWidth = widget.maxTextWidth ?? (bubbleLimit - 28.0);

    final textPainter = TextPainter(
      text: TextSpan(text: widget.text, style: style),
      maxLines: _collapseThreshold,
      textDirection: TextDirection.ltr,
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
          overflow:
              _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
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
                color: widget.accentColor,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
                decorationColor: widget.accentColor.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
