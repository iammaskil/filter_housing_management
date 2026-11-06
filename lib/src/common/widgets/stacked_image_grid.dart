import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/full_screen_photo_viewer.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

class StackedImageGrid extends StatelessWidget {
  final List<String> imageUrls;
  final DateTime timestamp;
  final String description;
  final bool isUploading;
  final double? uploadProgress;
  final VoidCallback? onCancelUpload;
  final String? uploadSizeText;
  final Color loadingColor;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const StackedImageGrid({
    super.key,
    required this.imageUrls,
    required this.timestamp,
    this.description = '',
    this.isUploading = false,
    this.uploadProgress,
    this.onCancelUpload,
    this.uploadSizeText,
    this.loadingColor = const Color(0xFFDDE1E9),
    this.width,
    this.height,
    this.borderRadius,
  });

  bool _isLocal(String path) {
    return !path.startsWith('http://') && !path.startsWith('https://');
  }

  void _openGallery(BuildContext context, int index) {
    if (isUploading || imageUrls.isEmpty) return;
    FullScreenPhotoViewer.openGallery(
      context,
      imageUrls: imageUrls,
      initialIndex: index,
      description: description,
      timestamp: timestamp,
    );
  }

  Widget _buildSingleTile(
    BuildContext context,
    String url,
    int index, {
    int? remainingCount,
  }) {
    final isLocal = _isLocal(url);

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
            CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                color: loadingColor,
                child: const Center(child: LoadingImage()),
              ),
              errorWidget: (_, __, ___) => Container(
                color: loadingColor,
                child:
                    const Icon(Icons.broken_image_outlined, color: Colors.grey),
              ),
            ),
          if (!isUploading && remainingCount != null && remainingCount > 0)
            Container(
              color: Colors.black.withValues(alpha: 0.58),
              child: Center(
                child: Text(
                  '+$remainingCount',
                  style: AppTextStyles.titleRegular.copyWith(fontSize: 16.rf, color: Colors.white, letterSpacing: 0.5),
                ),
              ),
            ),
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
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    value: uploadProgress,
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
    final effectiveWidth = width ??
        (MediaQuery.sizeOf(context).width * 0.66).clamp(240.0, 360.0);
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
      final isLocal = _isLocal(singleUrl);

      Widget singleBubble;
      if (height != null) {
        singleBubble = SizedBox(
          width: effectiveWidth,
          height: height,
          child: Stack(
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
              if (isUploading)
                Container(
                  color: Colors.black.withValues(alpha: 0.35),
                  child: Center(child: _buildCancelLoader()),
                ),
            ],
          ),
        );
      } else {
        singleBubble = _AdaptiveAspectImage(
          url: singleUrl,
          isLocal: isLocal,
          builder: (context, ratio) {
            return SizedBox(
              width: effectiveWidth,
              child: AspectRatio(
                aspectRatio: ratio,
                child: Stack(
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
                    if (isUploading)
                      Container(
                        color: Colors.black.withValues(alpha: 0.35),
                        child: Center(child: _buildCancelLoader()),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      }

      if (borderRadius != null) {
        return ClipRRect(
          borderRadius: borderRadius!,
          child: singleBubble,
        );
      }
      return singleBubble;
    }

    // ── Multi-image layouts (2, 3, 4+ images) ──
    final effectiveHeight =
        height ?? (validUrls.length == 2 ? 160.0 : 200.0);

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

class _AdaptiveAspectImage extends StatefulWidget {
  final String url;
  final bool isLocal;
  final Widget Function(BuildContext context, double ratio) builder;

  const _AdaptiveAspectImage({
    required this.url,
    required this.isLocal,
    required this.builder,
  });

  static const double defaultRatio = 4 / 3;
  static final Map<String, double> _ratioCache = {};

  static void _cacheRatio(String url, double ratio) {
    if (_ratioCache.length > 500) {
      _ratioCache.remove(_ratioCache.keys.first);
    }
    _ratioCache[url] = ratio;
  }

  @override
  State<_AdaptiveAspectImage> createState() => _AdaptiveAspectImageState();
}

class _AdaptiveAspectImageState extends State<_AdaptiveAspectImage> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  late double _ratio;

  @override
  void initState() {
    super.initState();
    _ratio = _AdaptiveAspectImage._ratioCache[widget.url] ??
        _AdaptiveAspectImage.defaultRatio;
    _resolve();
  }

  @override
  void didUpdateWidget(covariant _AdaptiveAspectImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _cleanup();
      _ratio = _AdaptiveAspectImage._ratioCache[widget.url] ??
          _AdaptiveAspectImage.defaultRatio;
      _resolve();
    }
  }

  void _cleanup() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _cleanup();
    super.dispose();
  }

  void _resolve() {
    if (_AdaptiveAspectImage._ratioCache.containsKey(widget.url)) {
      _ratio = _AdaptiveAspectImage._ratioCache[widget.url]!;
      return;
    }
    try {
      final ImageProvider<Object> provider;
      if (widget.isLocal) {
        provider = FileImage(File(widget.url));
      } else {
        provider = CachedNetworkImageProvider(widget.url);
      }

      final stream = provider.resolve(const ImageConfiguration());
      _stream = stream;
      _listener = ImageStreamListener(
        (ImageInfo info, bool synchronousCall) {
          final w = info.image.width;
          final h = info.image.height;
          if (h > 0) {
            final raw = w / h;
            final clamped = raw.clamp(0.6, 1.8).toDouble();
            _AdaptiveAspectImage._cacheRatio(widget.url, clamped);
            if (synchronousCall) {
              _ratio = clamped;
            } else if (mounted) {
              setState(() {
                _ratio = clamped;
              });
            }
          }
          _cleanup();
        },
        onError: (_, __) {
          _cleanup();
        },
      );
      stream.addListener(_listener!);
    } catch (_) {
      // Graceful fallback to defaultRatio
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _ratio);
  }
}
