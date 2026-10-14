import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/full_screen_photo_viewer.dart';

class StackedImageGrid extends StatelessWidget {
  final List<String> imageUrls;
  final DateTime timestamp;
  final String description;
  final bool isUploading;
  final double? uploadProgress;
  final VoidCallback? onCancelUpload;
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
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.rf,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCancelLoader() {
    return GestureDetector(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveWidth = width ?? 66.w;
    final validUrls = imageUrls.where((u) => u.trim().isNotEmpty).toList();
    final effectiveHeight =
        height ?? (validUrls.length == 2 ? 17.h : 22.h);

    if (validUrls.isEmpty) {
      if (isUploading) {
        return Container(
          width: effectiveWidth,
          height: effectiveHeight,
          color: loadingColor,
          child: Center(
            child: _buildCancelLoader(),
          ),
        );
      }
      return const SizedBox.shrink();
    }

    Widget gridContent;

    // 1 Image
    if (validUrls.length == 1) {
      gridContent = Stack(
        fit: StackFit.expand,
        children: [
          _buildSingleTile(context, validUrls.first, 0),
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
        ],
      );
    } else if (validUrls.length == 2) {
      // 2 Images
      gridContent = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _buildSingleTile(context, validUrls[0], 0)),
          const SizedBox(width: 2.5),
          Expanded(child: _buildSingleTile(context, validUrls[1], 1)),
        ],
      );
    } else if (validUrls.length == 3) {
      // 3 Images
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
      // 4 or More Images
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
