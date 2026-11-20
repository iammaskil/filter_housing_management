import 'dart:io';
import 'dart:ui' show ImageFilter;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/full_screen_photo_viewer.dart';
import 'package:filter_housing_management_app/src/common/services/chat_media_storage_service.dart';

class StackedImageGrid extends StatelessWidget {
  final List<String> imageUrls;
  final DateTime timestamp;
  final String description;
  final bool isUploading;
  final double? uploadProgress;
  final VoidCallback? onCancelUpload;
  final String? uploadSizeText;
  final bool isDownloading;
  final double? downloadProgress;
  final String? mediaSizeText;
  final VoidCallback? onDownload;
  final VoidCallback? onCancelDownload;
  final LocalGalleryFileLoader? loadLocalFile;
  final LocalGalleryFileResolver? resolveLocalFile;
  final bool isDownloaded;
  final bool blurRemoteMedia;
  final Color loadingColor;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  // Optional pre-generated thumbnail URL for the first (or only) video.
  final String? thumbUrl;
  final int? videoDurationSeconds;

  const StackedImageGrid({
    super.key,
    required this.imageUrls,
    required this.timestamp,
    this.description = '',
    this.isUploading = false,
    this.uploadProgress,
    this.onCancelUpload,
    this.uploadSizeText,
    this.isDownloading = false,
    this.downloadProgress,
    this.mediaSizeText,
    this.onDownload,
    this.onCancelDownload,
    this.loadLocalFile,
    this.resolveLocalFile,
    this.isDownloaded = true,
    this.blurRemoteMedia = false,
    this.loadingColor = const Color(0xFFDDE1E9),
    this.width,
    this.height,
    this.borderRadius,
    this.thumbUrl,
    this.videoDurationSeconds,
  });

  bool _isLocal(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return false;
    try {
      return File(path).existsSync();
    } catch (_) {
      return false;
    }
  }

  void _openGallery(BuildContext context, int index) {
    if (isUploading || isDownloading || imageUrls.isEmpty) return;
    FullScreenPhotoViewer.openGallery(
      context,
      imageUrls: imageUrls,
      thumbnailUrls: List<String?>.generate(
        imageUrls.length,
        (index) => ChatMediaStorageService.isVideoPath(imageUrls[index])
            ? thumbUrl
            : null,
      ),
      initialIndex: index,
      description: description,
      timestamp: timestamp,
      localFilesOnly: true,
      loadLocalFile: loadLocalFile,
      resolveLocalFile: resolveLocalFile,
    );
  }

  Widget _buildSingleTile(
    BuildContext context,
    String url,
    int index, {
    int? remainingCount,
  }) {
    final isLocal = _isLocal(url);
    final isVideo = ChatMediaStorageService.isVideoPath(url);

    if (isVideo) {
      return _VideoThumbnailTile(
        videoPath: url,
        thumbUrl: thumbUrl,
        isBlurred: blurRemoteMedia && !isLocal,
        durationSeconds: videoDurationSeconds,
        onTap: () => _openGallery(context, index),
        remainingCount: remainingCount,
      );
    }

    return GestureDetector(
      onTap: () => _openGallery(context, index),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (isLocal)
            Image.file(
              File(url),
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: loadingColor,
                child:
                    const Icon(Icons.broken_image_outlined, color: Colors.grey),
              ),
            )
          else
            ClipRect(
              child: ImageFiltered(
                imageFilter: blurRemoteMedia
                    ? ImageFilter.blur(sigmaX: 10, sigmaY: 10)
                    : ImageFilter.blur(sigmaX: 0, sigmaY: 0),
                child: CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: loadingColor,
                    child: const Center(child: LoadingImage()),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: loadingColor,
                    child: const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ),
            ),
          if (!isUploading && remainingCount != null && remainingCount > 0)
            Container(
              color: Colors.black.withValues(alpha: 0.58),
              child: Center(
                child: Text(
                  '+$remainingCount',
                  style: AppTextStyles.titleRegular.copyWith(
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCentralizedDownloadOverlay() {
    if (isUploading || (isDownloaded && !isDownloading) || onDownload == null) {
      return const SizedBox.shrink();
    }

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap:
                isDownloading ? (onCancelDownload ?? onDownload) : onDownload,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.62),
                shape: BoxShape.circle,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (isDownloading)
                    SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        value: downloadProgress,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                        backgroundColor: Colors.white30,
                      ),
                    ),
                  Icon(
                    isDownloading
                        ? Icons.close_rounded
                        : Icons.arrow_downward_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (mediaSizeText?.isNotEmpty == true) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                mediaSizeText!,
                style: AppTextStyles.titleRegular.copyWith(
                  color: Colors.white,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCancelLoader() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: onCancelUpload,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.62),
              shape: BoxShape.circle,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                    value: uploadProgress,
                    backgroundColor: Colors.white30,
                  ),
                ),
                const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (uploadSizeText != null && uploadSizeText!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              uploadSizeText!,
              style: AppTextStyles.titleRegular.copyWith(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveWidth =
        width ?? (MediaQuery.sizeOf(context).width * 0.66).clamp(240.0, 360.0);
    final validUrls = imageUrls.where((u) => u.trim().isNotEmpty).toList();

    if (validUrls.isEmpty) {
      if (isUploading) {
        final loader = Container(
          width: effectiveWidth,
          height: height ?? 180.0,
          color: loadingColor,
          child: Center(
            child: _buildCancelLoader(),
          ),
        );
        return borderRadius != null
            ? ClipRRect(borderRadius: borderRadius!, child: loader)
            : loader;
      }
      return const SizedBox.shrink();
    }

    // ── 1 Image: Adaptive aspect ratio clamped between 0.6 and 1.8 ──
    if (validUrls.length == 1) {
      final singleUrl = validUrls.first;
      final mediaContent = Stack(
        fit: StackFit.expand,
        children: [
          _buildSingleTile(context, singleUrl, 0),
          if (!isUploading)
            Positioned(
              right: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.zoom_out_map_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          if (!isUploading && !isDownloaded && onDownload != null)
            Positioned.fill(
              child: _buildCentralizedDownloadOverlay(),
            ),
          if (isUploading)
            Container(
              color: Colors.black.withValues(alpha: 0.35),
              child: Center(child: _buildCancelLoader()),
            ),
        ],
      );
      final singleBubble = SizedBox(
        width: effectiveWidth,
        height: height,
        child: height == null
            ? AspectRatio(aspectRatio: 4 / 3, child: mediaContent)
            : mediaContent,
      );

      if (borderRadius != null) {
        return ClipRRect(
          borderRadius: borderRadius!,
          child: singleBubble,
        );
      }
      return singleBubble;
    }

    // ── Multi-image layouts (2, 3, 4+ images) ──
    final effectiveHeight = height ?? (validUrls.length == 2 ? 160.0 : 200.0);

    Widget gridContent;
    if (validUrls.length == 2) {
      gridContent = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _buildSingleTile(context, validUrls[0], 0)),
          const SizedBox(width: 2.5),
          Expanded(child: _buildSingleTile(context, validUrls[1], 1)),
        ],
      );
    } else if (validUrls.length == 3) {
      gridContent = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 3,
            child: _buildSingleTile(context, validUrls[0], 0),
          ),
          const SizedBox(width: 2.5),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildSingleTile(context, validUrls[1], 1)),
                const SizedBox(height: 2.5),
                Expanded(child: _buildSingleTile(context, validUrls[2], 2)),
              ],
            ),
          ),
        ],
      );
    } else {
      final remaining = validUrls.length > 4 ? validUrls.length - 3 : null;
      gridContent = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildSingleTile(context, validUrls[0], 0)),
                const SizedBox(width: 2.5),
                Expanded(child: _buildSingleTile(context, validUrls[1], 1)),
              ],
            ),
          ),
          const SizedBox(height: 2.5),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildSingleTile(context, validUrls[2], 2)),
                const SizedBox(width: 2.5),
                Expanded(
                  child: _buildSingleTile(
                    context,
                    validUrls[3],
                    3,
                    remainingCount: remaining,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final box = SizedBox(
      width: effectiveWidth,
      height: effectiveHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          gridContent,
          if (isUploading)
            Container(
              color: Colors.black.withValues(alpha: 0.35),
              child: Center(
                child: _buildCancelLoader(),
              ),
            ),
          if (!isUploading && !isDownloaded && onDownload != null)
            Positioned.fill(
              child: _buildCentralizedDownloadOverlay(),
            ),
        ],
      ),
    );

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: box,
      );
    }
    return box;
  }
}

class VideoThumbnailPreview extends StatelessWidget {
  final String videoPath;
  final String? thumbUrl;
  final int? durationSeconds;
  final double? size;
  final VoidCallback? onTap;
  final int? remainingCount;
  final bool isBlurred;

  const VideoThumbnailPreview({
    super.key,
    required this.videoPath,
    this.thumbUrl,
    this.durationSeconds,
    this.size,
    this.onTap,
    this.remainingCount,
    this.isBlurred = false,
  });

  @override
  Widget build(BuildContext context) {
    final preview = _VideoThumbnailTile(
      key: ValueKey('$videoPath|$thumbUrl'),
      videoPath: videoPath,
      thumbUrl: thumbUrl,
      durationSeconds: durationSeconds,
      onTap: onTap,
      remainingCount: remainingCount,
      isBlurred: isBlurred,
    );
    return size == null
        ? preview
        : SizedBox.square(dimension: size, child: preview);
  }
}

// ── In-memory cache for locally generated thumbnails ────────────────────────
final _thumbCache = <String, String?>{};

class _VideoThumbnailTile extends StatefulWidget {
  final String videoPath;
  final String? thumbUrl;
  final int? durationSeconds;
  final VoidCallback? onTap;
  final int? remainingCount;
  final bool isBlurred;

  const _VideoThumbnailTile({
    super.key,
    required this.videoPath,
    this.thumbUrl,
    this.durationSeconds,
    this.onTap,
    this.remainingCount,
    this.isBlurred = false,
  });

  @override
  State<_VideoThumbnailTile> createState() => _VideoThumbnailTileState();
}

class _VideoThumbnailTileState extends State<_VideoThumbnailTile> {
  String? _localThumbPath;
  bool _generating = false;

  @override
  void initState() {
    super.initState();
    if (widget.thumbUrl == null || widget.thumbUrl!.isEmpty) {
      _resolveLocalThumb();
    }
  }

  @override
  void didUpdateWidget(covariant _VideoThumbnailTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoPath != widget.videoPath ||
        oldWidget.thumbUrl != widget.thumbUrl) {
      _localThumbPath = null;
      if (widget.thumbUrl == null || widget.thumbUrl!.isEmpty) {
        _resolveLocalThumb();
      }
    }
  }

  Future<void> _resolveLocalThumb() async {
    final path = widget.videoPath;
    if (_thumbCache.containsKey(path)) {
      if (mounted) setState(() => _localThumbPath = _thumbCache[path]);
      return;
    }
    if (_generating) return;
    _generating = true;
    try {
      final uri = Uri.tryParse(path);
      final isRemote = uri?.scheme == 'http' || uri?.scheme == 'https';
      final isFileUri = uri?.scheme == 'file';
      final localPath = isFileUri ? uri!.toFilePath() : path;

      if (!isRemote && !File(localPath).existsSync()) {
        _thumbCache[path] = null;
        return;
      }

      final generated = await ChatMediaStorageService.generateVideoThumbnail(
        isRemote ? path : localPath,
      );
      _thumbCache[path] = generated?.path;
      if (mounted) setState(() => _localThumbPath = generated?.path);
    } catch (e) {
      _thumbCache[path] = null;
      debugPrint('VideoThumbnailTile generation error: $e');
    } finally {
      _generating = false;
    }
  }

  String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final effectiveThumb = widget.thumbUrl?.isNotEmpty == true
        ? widget.thumbUrl!
        : _localThumbPath;

    return GestureDetector(
      onTap: widget.onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: const Color(0xFF1E242B)),
          if (effectiveThumb != null)
            ClipRect(
              child: ImageFiltered(
                imageFilter: widget.isBlurred
                    ? ImageFilter.blur(sigmaX: 10, sigmaY: 10)
                    : ImageFilter.blur(sigmaX: 0, sigmaY: 0),
                child: _buildThumbImage(effectiveThumb),
              ),
            )
          else if (_generating)
            const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white38),
                ),
              ),
            ),
          Container(color: Colors.black.withValues(alpha: 0.22)),
          Center(
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white70, width: 1.5),
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
          if (widget.durationSeconds != null || effectiveThumb != null)
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.videocam_rounded,
                        size: 12, color: Colors.white),
                    const SizedBox(width: 3),
                    Text(
                      widget.durationSeconds != null
                          ? _formatDuration(widget.durationSeconds!)
                          : 'VIDEO',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (widget.remainingCount != null && widget.remainingCount! > 0)
            Container(
              color: Colors.black.withValues(alpha: 0.55),
              child: Center(
                child: Text(
                  '+${widget.remainingCount}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildThumbImage(String thumb) {
    final isRemote = thumb.startsWith('http');
    if (isRemote) {
      return CachedNetworkImage(
        imageUrl: thumb,
        fit: BoxFit.cover,
      );
    }
    if (File(thumb).existsSync()) {
      return Image.file(File(thumb), fit: BoxFit.cover);
    }
    return const SizedBox.shrink();
  }
}
