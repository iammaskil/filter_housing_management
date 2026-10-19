import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';

class FullScreenPhotoViewer extends StatefulWidget {
  final ImageProvider? imageProvider;
  final List<String>? imageUrls;
  final int initialIndex;
  final String description;
  final DateTime timestamp;

  const FullScreenPhotoViewer({
    super.key,
    this.imageProvider,
    this.imageUrls,
    this.initialIndex = 0,
    required this.description,
    required this.timestamp,
  }) : assert(imageProvider != null || (imageUrls != null && imageUrls.length > 0));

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
    int initialIndex = 0,
    String description = '',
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
              imageUrls: imageUrls,
              initialIndex: initialIndex,
              description: description,
              timestamp: timestamp,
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

  static const int _collapsedMaxLines = 2;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    if (widget.imageUrls != null && widget.imageUrls!.isNotEmpty) {
      _pageController = PageController(initialPage: widget.initialIndex);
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
                      },
                      itemBuilder: (context, index) {
                        final url = widget.imageUrls![index];
                        final isLocal = !url.startsWith('http://') &&
                            !url.startsWith('https://');

                        return InteractiveViewer(
                          clipBehavior: Clip.none,
                          minScale: 1.0,
                          maxScale: 5.0,
                          child: Center(
                            child: isLocal
                                ? Image.file(
                                    File(url),
                                    fit: BoxFit.contain,
                                    width: double.infinity,
                                    height: double.infinity,
                                    errorBuilder: (_, __, ___) => const Center(
                                      child: Icon(Icons.broken_image_rounded,
                                          color: Colors.white38, size: 56),
                                    ),
                                  )
                                : CachedNetworkImage(
                                    imageUrl: url,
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
                    top: MediaQuery.of(context).padding.top + 0.8.h,
                    bottom: 1.2.h,
                    left: 2.w,
                    right: 4.w,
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isGallery && totalCount > 1)
                              Text(
                                '${_currentIndex + 1} of $totalCount',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.rf,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            Text(
                              DateFormat('MMM dd, yyyy · hh:mm a')
                                  .format(widget.timestamp),
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 10.5.rf,
                                fontWeight: FontWeight.w500,
                              ),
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
                      left: 4.5.w,
                      right: 4.5.w,
                      top: 6.h,
                      bottom: MediaQuery.of(context).padding.bottom + 2.5.h,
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
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.5.rf,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        SizedBox(height: 0.6.h),
                        GestureDetector(
                          onTap: () => setState(() => _expanded = !_expanded),
                          child: Text(
                            _expanded ? 'Show less' : 'Show more',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11.rf,
                              fontWeight: FontWeight.w700,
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
    );
  }
}
