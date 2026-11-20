import 'dart:io';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

class ReplyMediaThumbnail extends StatefulWidget {
  const ReplyMediaThumbnail({
    super.key,
    required this.mediaUrl,
    required this.isVideo,
    this.thumbUrl,
    this.localMediaPath,
    this.size = 36,
    this.remainingCount,
  });

  final String mediaUrl;
  final String? thumbUrl;
  final String? localMediaPath;
  final bool isVideo;
  final double size;
  final int? remainingCount;

  @override
  State<ReplyMediaThumbnail> createState() => _ReplyMediaThumbnailState();
}

class _ReplyMediaThumbnailState extends State<ReplyMediaThumbnail> {
  Future<Uint8List?>? _localVideoThumbnail;

  @override
  void initState() {
    super.initState();
    _loadLocalVideoThumbnail();
  }

  @override
  void didUpdateWidget(covariant ReplyMediaThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.localMediaPath != widget.localMediaPath ||
        oldWidget.isVideo != widget.isVideo) {
      _loadLocalVideoThumbnail();
    }
  }

  void _loadLocalVideoThumbnail() {
    final path = widget.localMediaPath;
    if (!widget.isVideo ||
        path == null ||
        path.isEmpty ||
        !File(path).existsSync()) {
      _localVideoThumbnail = null;
      return;
    }
    _localVideoThumbnail = VideoThumbnail.thumbnailData(
      video: path,
      imageFormat: ImageFormat.JPEG,
      maxWidth: 160,
      quality: 70,
    );
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.localMediaPath;
    final hasLocalFile =
        path != null && path.isNotEmpty && File(path).existsSync();
    final remotePreview = widget.thumbUrl?.isNotEmpty == true
        ? widget.thumbUrl!
        : (!widget.isVideo ? widget.mediaUrl : '');

    Widget image;
    if (hasLocalFile && widget.isVideo && _localVideoThumbnail != null) {
      image = FutureBuilder<Uint8List?>(
        future: _localVideoThumbnail,
        builder: (context, snapshot) => snapshot.data != null
            ? Image.memory(snapshot.data!, fit: BoxFit.cover)
            : _placeholder(),
      );
    } else if (hasLocalFile) {
      image = Image.file(File(path), fit: BoxFit.cover);
    } else if (remotePreview.isNotEmpty) {
      image = CachedNetworkImage(
        imageUrl: remotePreview,
        fit: BoxFit.cover,
        placeholder: (context, url) => _placeholder(),
        errorWidget: (context, url, error) => _placeholder(),
      );
    } else {
      image = _placeholder();
    }

    return SizedBox.square(
      dimension: widget.size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: Stack(
          fit: StackFit.expand,
          children: [
            image,
            if (widget.isVideo)
              Center(
                child: Icon(
                  Icons.play_circle_fill_rounded,
                  size: widget.size * 0.55,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            if (widget.remainingCount != null && widget.remainingCount! > 0)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                  color: Colors.black.withValues(alpha: 0.7),
                  child: Text(
                    '+${widget.remainingCount}',
                    style: const TextStyle(color: Colors.white, fontSize: 9),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
        color: Colors.black.withValues(alpha: 0.1),
        child: Icon(
          widget.isVideo ? Icons.videocam_rounded : Icons.photo_rounded,
          color: Colors.grey.shade700,
        ),
      );
}
