import 'dart:async';
import 'dart:io';
import 'dart:ui' show ImageFilter;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/services/chat_media_storage_service.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_video_player_widget.dart';
import 'package:share_plus/share_plus.dart';

typedef LocalGalleryFileLoader = Future<File?> Function(
  int index,
  void Function(double progress, int downloadedBytes, int totalBytes)
      onProgress,
  void Function(bool waiting) onWaiting,
  bool Function() shouldCancel,
);
typedef LocalGalleryFileResolver = Future<File?> Function(int index);

class FullScreenPhotoViewer extends StatefulWidget {
  final ImageProvider? imageProvider;
  final List<String>? imageUrls;
  final List<String?>? thumbnailUrls;
  final int initialIndex;
  final String description;
  final DateTime timestamp;
  final bool localFilesOnly;
  final LocalGalleryFileLoader? loadLocalFile;
  final LocalGalleryFileResolver? resolveLocalFile;

  const FullScreenPhotoViewer({
    super.key,
    this.imageProvider,
    this.imageUrls,
    this.thumbnailUrls,
    this.initialIndex = 0,
    required this.description,
    required this.timestamp,
    this.localFilesOnly = false,
    this.loadLocalFile,
    this.resolveLocalFile,
  }) : assert(imageProvider != null ||
            (imageUrls != null && imageUrls.length > 0));

  static void open(
    BuildContext context, {
    required ImageProvider imageProvider,
    required String description,
    required DateTime timestamp,
  }) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: true,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (context, animation, secondaryAnimation) {
          return FadeTransition(
            opacity: animation,
            child: FullScreenPhotoViewer(
              imageProvider: imageProvider,
              description: description,
              timestamp: timestamp,
            ),
          );
        },
      ),
    );
  }

  static void openGallery(
    BuildContext context, {
    required List<String> imageUrls,
    List<String?>? thumbnailUrls,
    int initialIndex = 0,
    String description = '',
    required DateTime timestamp,
    bool localFilesOnly = false,
    LocalGalleryFileLoader? loadLocalFile,
    LocalGalleryFileResolver? resolveLocalFile,
  }) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: true,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (context, animation, secondaryAnimation) {
          return FadeTransition(
            opacity: animation,
            child: FullScreenPhotoViewer(
              imageUrls: imageUrls,
              thumbnailUrls: thumbnailUrls,
              initialIndex: initialIndex,
              description: description,
              timestamp: timestamp,
              localFilesOnly: localFilesOnly,
              loadLocalFile: loadLocalFile,
              resolveLocalFile: resolveLocalFile,
            ),
          );
        },
      ),
    );
  }

  @override
  State<FullScreenPhotoViewer> createState() => _FullScreenPhotoViewerState();
}

class _FullScreenPhotoViewerState extends State<FullScreenPhotoViewer> {
  bool _expanded = false;
  bool _chromeVisible = true;
  late int _currentIndex;
  PageController? _pageController;
  final Map<int, String> _localGalleryPaths = {};
  final Set<int> _loadingGalleryIndices = {};
  final Set<int> _failedGalleryIndices = {};
  final Set<int> _cancelledGalleryIndices = {};
  final Map<int, double?> _galleryProgress = {};
  final Map<int, String> _gallerySizeText = {};

  static const int _collapsedMaxLines = 2;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    if (widget.imageUrls != null && widget.imageUrls!.isNotEmpty) {
      _pageController = PageController(initialPage: widget.initialIndex);
      if (widget.localFilesOnly) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_resolveLocalGalleryFile(_currentIndex));
        });
      }
    }
  }

  Future<void> _resolveLocalGalleryFile(int index) async {
    final urls = widget.imageUrls;
    if (!widget.localFilesOnly ||
        urls == null ||
        index < 0 ||
        index >= urls.length ||
        _localGalleryPaths.containsKey(index)) {
      return;
    }
    final url = urls[index];
    if (!url.startsWith('http') && File(url).existsSync()) {
      if (mounted) setState(() => _localGalleryPaths[index] = url);
      return;
    }
    try {
      final file = await (widget.resolveLocalFile?.call(index) ??
          ChatMediaStorageService.instance.findExistingAttachment(
            url: url,
            type: ChatMediaStorageService.isVideoPath(url)
                ? ChatMediaType.video
                : ChatMediaType.image,
            index: index,
          ));
      if (mounted && file != null && file.existsSync()) {
        setState(() => _localGalleryPaths[index] = file.path);
      }
    } catch (error, stackTrace) {
      debugPrint('Failed to resolve local complaint media: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) setState(() => _failedGalleryIndices.add(index));
    }
  }

  Future<void> _downloadLocalGalleryFile(int index) async {
    final urls = widget.imageUrls;
    if (!widget.localFilesOnly ||
        urls == null ||
        index < 0 ||
        index >= urls.length ||
        _loadingGalleryIndices.contains(index)) {
      return;
    }
    setState(() {
      _loadingGalleryIndices.add(index);
      _failedGalleryIndices.remove(index);
      _cancelledGalleryIndices.remove(index);
      _galleryProgress[index] = null;
      _gallerySizeText[index] = 'Preparing file';
    });
    try {
      final file = await (widget.loadLocalFile?.call(
            index,
            (progress, downloaded, total) {
              if (!mounted) return;
              setState(() {
                _galleryProgress[index] = progress;
                _gallerySizeText[index] = total > 0
                    ? '${ChatMediaStorageService.formatBytes(downloaded)} / '
                        '${ChatMediaStorageService.formatBytes(total)}'
                    : 'Downloading file';
              });
            },
            (waiting) {
              if (!mounted) return;
              setState(() {
                _galleryProgress[index] = null;
                _gallerySizeText[index] =
                    waiting ? 'Waiting for download' : 'Downloading file';
              });
            },
            () => _cancelledGalleryIndices.contains(index),
          ) ??
          ChatMediaStorageService.instance.ensureAttachmentDownloaded(
            url: urls[index],
            type: ChatMediaStorageService.isVideoPath(urls[index])
                ? ChatMediaType.video
                : ChatMediaType.image,
            index: index,
            onProgress: (progress, downloaded, total) {
              if (!mounted) return;
              setState(() {
                _galleryProgress[index] = progress;
                _gallerySizeText[index] =
                    '${ChatMediaStorageService.formatBytes(downloaded)} / '
                    '${ChatMediaStorageService.formatBytes(total)}';
              });
            },
            shouldCancel: () => _cancelledGalleryIndices.contains(index),
          ));
      if (mounted) {
        if (file != null && file.existsSync()) {
          setState(() {
            _localGalleryPaths[index] = file.path;
            _failedGalleryIndices.remove(index);
          });
        } else if (!_cancelledGalleryIndices.contains(index)) {
          setState(() => _failedGalleryIndices.add(index));
        }
      }
    } catch (error, stackTrace) {
      debugPrint('Failed to download local complaint media: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) setState(() => _failedGalleryIndices.add(index));
    } finally {
      if (mounted) {
        setState(() {
          _loadingGalleryIndices.remove(index);
          _cancelledGalleryIndices.remove(index);
          _galleryProgress.remove(index);
          _gallerySizeText.remove(index);
        });
      }
    }
  }

  Widget _buildLocalOnlyPlaceholder(int index) {
    final isLoading = _loadingGalleryIndices.contains(index);
    final failed = _failedGalleryIndices.contains(index);
    final isVideo = ChatMediaStorageService.isVideoPath(
      widget.imageUrls![index],
    );
    final thumbnailUrl =
        widget.thumbnailUrls != null && index < widget.thumbnailUrls!.length
            ? widget.thumbnailUrls![index]
            : null;
    final previewUrl = thumbnailUrl?.isNotEmpty == true
        ? thumbnailUrl
        : (isVideo ? null : widget.imageUrls![index]);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (previewUrl != null &&
            (previewUrl.startsWith('http://') ||
                previewUrl.startsWith('https://')))
          ClipRect(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: CachedNetworkImage(
                imageUrl: previewUrl,
                fit: BoxFit.contain,
                errorWidget: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
        if (isLoading || failed)
          Container(color: Colors.black.withValues(alpha: 0.25)),
        Center(
          child: isLoading
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 42,
                      height: 42,
                      child: CircularProgressIndicator(
                        value: _galleryProgress[index],
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _cancelledGalleryIndices.contains(index)
                          ? 'Cancelling download'
                          : _gallerySizeText[index] ?? 'Downloading file',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    IconButton(
                      tooltip: 'Cancel download',
                      onPressed: () {
                        setState(() => _cancelledGalleryIndices.add(index));
                      },
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isVideo ? Icons.videocam_outlined : Icons.image_outlined,
                      color: Colors.white70,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      failed
                          ? 'Error downloading file '
                          : 'This file is not downloaded',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () =>
                          unawaited(_downloadLocalGalleryFile(index)),
                      icon: Icon(
                        failed ? Icons.refresh_rounded : Icons.download_rounded,
                      ),
                      label: Text(failed ? 'Retry' : 'Download'),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _shareCurrentMedia() async {
    final urls = widget.imageUrls;
    if (urls == null || urls.isEmpty) {
      final provider = widget.imageProvider;
      if (provider is FileImage && provider.file.existsSync()) {
        await Share.shareXFiles([XFile(provider.file.path)]);
      } else if (provider is NetworkImage) {
        await Share.share(provider.url);
      }
      return;
    }
    final localPath = _localGalleryPaths[_currentIndex] ??
        (urls[_currentIndex].startsWith('http') ? null : urls[_currentIndex]);
    if (localPath != null && File(localPath).existsSync()) {
      await Share.shareXFiles([XFile(localPath)]);
    } else {
      await Share.share(urls[_currentIndex]);
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasDescription = widget.description.trim().isNotEmpty;
    final isGallery = widget.imageUrls != null && widget.imageUrls!.isNotEmpty;
    final totalCount = isGallery ? widget.imageUrls!.length : 1;

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      body: GestureDetector(
        onTap: () => setState(() => _chromeVisible = !_chromeVisible),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ── Full-bleed image / Slideshow ──────────────────────────────
            Positioned.fill(
              child: isGallery
                  ? PageView.builder(
                      controller: _pageController,
                      itemCount: totalCount,
                      onPageChanged: (idx) {
                        setState(() => _currentIndex = idx);
                        if (widget.localFilesOnly) {
                          unawaited(_resolveLocalGalleryFile(idx));
                        }
                      },
                      itemBuilder: (context, index) {
                        final url = widget.imageUrls![index];
                        final displayUrl = _localGalleryPaths[index] ?? url;
                        if (widget.localFilesOnly &&
                            _localGalleryPaths[index] == null) {
                          return _buildLocalOnlyPlaceholder(index);
                        }
                        final isVideo =
                            ChatMediaStorageService.isVideoPath(displayUrl);

                        if (isVideo) {
                          return Center(
                            child: AppVideoPlayerWidget(
                              videoPath: displayUrl,
                              autoPlay: index == _currentIndex,
                            ),
                          );
                        }

                        final isLocal = !displayUrl.startsWith('http://') &&
                            !displayUrl.startsWith('https://');

                        return InteractiveViewer(
                          clipBehavior: Clip.none,
                          minScale: 1.0,
                          maxScale: 5.0,
                          child: Center(
                            child: isLocal
                                ? Image.file(
                                    File(displayUrl),
                                    fit: BoxFit.contain,
                                    width: double.infinity,
                                    height: double.infinity,
                                    errorBuilder: (_, __, ___) => const Center(
                                      child: Icon(Icons.broken_image_rounded,
                                          color: Colors.white38, size: 56),
                                    ),
                                  )
                                : CachedNetworkImage(
                                    imageUrl: displayUrl,
                                    fit: BoxFit.contain,
                                    width: double.infinity,
                                    height: double.infinity,
                                    placeholder: (_, __) => const Center(
                                      child: AppShimmer(
                                        child: SizedBox(
                                          width: double.infinity,
                                          height: double.infinity,
                                        ),
                                      ),
                                    ),
                                    errorWidget: (_, __, ___) => const Center(
                                      child: Icon(Icons.broken_image_rounded,
                                          color: Colors.white38, size: 56),
                                    ),
                                  ),
                          ),
                        );
                      },
                    )
                  : InteractiveViewer(
                      clipBehavior: Clip.none,
                      minScale: 1.0,
                      maxScale: 5.0,
                      child: Center(
                        child: Image(
                          image: widget.imageProvider!,
                          fit: BoxFit.contain,
                          width: double.infinity,
                          height: double.infinity,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const Center(
                              child: AppShimmer(
                                child: SizedBox(
                                  width: double.infinity,
                                  height: double.infinity,
                                ),
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            return const Center(
                              child: Icon(Icons.broken_image_rounded,
                                  color: Colors.white38, size: 56),
                            );
                          },
                        ),
                      ),
                    ),
            ),

            // ── Top bar overlay (back + counter + date) ────────────────────
            AnimatedPositioned(
              duration: const Duration(milliseconds: 180),
              top: _chromeVisible ? 0 : -80,
              left: 0,
              right: 0,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: _chromeVisible ? 1 : 0,
                child: Container(
                  padding: EdgeInsets.only(
                    top: MediaQuery.of(context).padding.top + 8,
                    bottom: 12,
                    left: 8,
                    right: 16,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.75),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_rounded,
                            color: Colors.white),
                      ),
                      if (isGallery || widget.imageProvider != null)
                        IconButton(
                          onPressed: () => unawaited(_shareCurrentMedia()),
                          icon: const Icon(Icons.share_rounded,
                              color: Colors.white),
                          tooltip: 'Share',
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isGallery && totalCount > 1)
                              Text(
                                '${_currentIndex + 1} of $totalCount',
                                style: AppTextStyles.titleRegular
                                    .copyWith(color: Colors.white),
                              ),
                            Text(
                              DateFormat('MMM dd, yyyy · hh:mm a')
                                  .format(widget.timestamp),
                              style: AppTextStyles.subtitleRegular
                                  .copyWith(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Bottom caption overlay (WhatsApp-style) ──────────────────
            if (hasDescription)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 180),
                bottom: _chromeVisible ? 0 : -220,
                left: 0,
                right: 0,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: _chromeVisible ? 1 : 0,
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.only(
                      left: 18,
                      right: 18,
                      top: 48,
                      bottom: MediaQuery.of(context).padding.bottom + 20,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.85),
                          Colors.black.withValues(alpha: 0.55),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedSize(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                          alignment: Alignment.topLeft,
                          child: Text(
                            widget.description,
                            maxLines: _expanded ? null : _collapsedMaxLines,
                            overflow: _expanded
                                ? TextOverflow.visible
                                : TextOverflow.ellipsis,
                            style: AppTextStyles.subtitleRegular
                                .copyWith(color: Colors.white, height: 1.45),
                          ),
                        ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: () => setState(() => _expanded = !_expanded),
                          child: Text(
                            _expanded ? 'Show less' : 'Show more',
                            style: AppTextStyles.subtitleRegular
                                .copyWith(color: Colors.white70),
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
    );
  }
}
