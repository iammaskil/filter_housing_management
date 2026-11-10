import 'dart:ui' show ImageFilter;
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/network_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _offlineColor = Color(0xFFEF4444);
const _onlineColor = Color(0xFF10B981);
const _staleColor = Color(0xFFF59E0B);
const _surface = Color(0xFF18181B);

/// Non-blocking network status banner.
///
/// - Hidden on pre-auth routes (splash, onboarding, login, forgot password, welcome terms).
/// - Activated from the dashboard onwards when inside the application.
/// - Caps at 540px width on wider screens (tablets/foldables/desktop) for responsive balance.
/// - Switches to a green "Back online" state, then hides (driven by `networkState.showSnackbar`).
/// - [IgnorePointer] keeps navigation and taps completely undisturbed.
class NetworkOverlayWidget extends ConsumerStatefulWidget {
  final Widget child;

  const NetworkOverlayWidget({super.key, required this.child});

  @override
  ConsumerState<NetworkOverlayWidget> createState() =>
      _NetworkOverlayWidgetState();
}

class _NetworkOverlayWidgetState extends ConsumerState<NetworkOverlayWidget> {
  @override
  void initState() {
    super.initState();
    router.routerDelegate.addListener(_onRouteChanged);
  }

  @override
  void dispose() {
    router.routerDelegate.removeListener(_onRouteChanged);
    super.dispose();
  }

  void _onRouteChanged() {
    if (mounted) setState(() {});
  }

  bool _isPreDashboardRoute(String path) {
    if (path.isEmpty || path == '/' || path == '/splash') return true;
    final normalized = path.toLowerCase();
    const excludedPrefixes = [
      '/splash',
      '/onboarding',
      '/login',
      '/forget-password',
      '/welcome-terms',
      '/force-update',
      '/estate-picker',
      '/device-challenge-wait',
      '/device-approval',
    ];
    for (final prefix in excludedPrefixes) {
      if (normalized == prefix || normalized.startsWith('$prefix/')) {
        return true;
      }
    }
    return false;
  }

  String _getCurrentRoute() {
    try {
      return router.routerDelegate.currentConfiguration.uri.path;
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final networkState = ref.watch(networkProvider);
    final isOnline = networkState.isOnline;
    final currentRoute = _getCurrentRoute();
    final isInApp = !_isPreDashboardRoute(currentRoute);
    final shouldShow = isInApp && (!isOnline || networkState.showSnackbar);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              ignoring: true,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 540),
                      child: AnimatedSlide(
                        offset:
                            shouldShow ? Offset.zero : const Offset(0, -1.6),
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                        child: AnimatedOpacity(
                          opacity: shouldShow ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 220),
                          child: Semantics(
                            liveRegion: true,
                            child: _NetworkBanner(isOnline: isOnline),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NetworkBanner extends StatelessWidget {
  final bool isOnline;

  const _NetworkBanner({required this.isOnline});

  @override
  Widget build(BuildContext context) {
    final accent = isOnline ? _onlineColor : _offlineColor;
    final title = isOnline ? 'Back online' : "You're offline";
    final subtitle = isOnline
        ? 'Connection restored'
        : 'Showing saved data. Some actions need internet.';

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: _surface.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accent.withValues(alpha: 0.5), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              _StatusIcon(
                icon: isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                color: accent,
                pulse: !isOnline,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Column(
                    key: ValueKey(isOnline),
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.subtitleRegular.copyWith(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppTextStyles.subtitleRegular.copyWith(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w400,
                          decoration: TextDecoration.none,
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
    );
  }
}

class _StatusIcon extends StatefulWidget {
  final IconData icon;
  final Color color;
  final bool pulse;

  const _StatusIcon({
    required this.icon,
    required this.color,
    required this.pulse,
  });

  @override
  State<_StatusIcon> createState() => _StatusIconState();
}

class _StatusIconState extends State<_StatusIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.pulse) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _StatusIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulse && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.pulse && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color.withValues(alpha: 0.14 + 0.1 * _controller.value),
            boxShadow: widget.pulse
                ? [
                    BoxShadow(
                      color: widget.color
                          .withValues(alpha: 0.35 * _controller.value),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Icon(widget.icon, size: 18, color: widget.color),
        );
      },
    );
  }
}

/// Inline per-screen banner for data served from the Firestore cache.
///
/// Usage, with a snapshot from `snapshots(includeMetadataChanges: true)`:
/// ```dart
/// Column(children: [
///   StaleDataBanner(visible: snapshot.metadata.isFromCache),
///   Expanded(child: list),
/// ]);
/// ```
class StaleDataBanner extends StatelessWidget {
  final bool visible;
  final String message;

  const StaleDataBanner({
    super.key,
    required this.visible,
    this.message = 'Showing saved data. It may be out of date.',
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: visible
          ? Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _staleColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _staleColor.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.history_rounded,
                      size: 16, color: _staleColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      message,
                      style: AppTextStyles.subtitleRegular.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: _staleColor,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}
