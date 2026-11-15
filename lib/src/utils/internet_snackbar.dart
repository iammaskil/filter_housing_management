import 'package:filter_housing_management_app/src/constants/network_state.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/network_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _barBgColor = Color(0xFF27272A);
const _staleColor = Color(0xFFF59E0B);

/// Minimal, non-overlay top network status banner.
///
/// - Positioned at the very top of the app in a [Column], physically pushing down the app.
/// - Single standard minimal neutral gray background across all states (no loud color switching).
/// - Hidden on pre-dashboard routes (splash, onboarding, login, forgot password, welcome terms).
/// - Activated from the dashboard onwards when inside the application.
/// - States:
///     - Offline: "No internet connection"
///     - Slow: "Slow network"
///     - Back online: "Back online" (auto-hides after 3s, collapsing and returning the app to the top)
/// - Typography strictly adheres to [AppTextStyles.subtitleRegular].
class NetworkOverlayWidget extends ConsumerStatefulWidget {
  final Widget child;

  const NetworkOverlayWidget({super.key, required this.child});

  @override
  ConsumerState<NetworkOverlayWidget> createState() =>
      _NetworkOverlayWidgetState();
}

class _NetworkOverlayWidgetState extends ConsumerState<NetworkOverlayWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  String _lastTitle = 'No internet connection';
  IconData _lastIcon = Icons.wifi_off_rounded;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
    router.routerDelegate.addListener(_onRouteChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _checkAndUpdateBannerState(ref.read(networkProvider));
    });
  }

  @override
  void dispose() {
    router.routerDelegate.removeListener(_onRouteChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onRouteChanged() {
    if (!mounted) return;
    _checkAndUpdateBannerState(ref.read(networkProvider));
    // setState(() {});
  }

  void _checkAndUpdateBannerState(NetworkState state) {
    final currentRoute = _getCurrentRoute();
    final isInApp = !_isPreDashboardRoute(currentRoute);
    final shouldShow =
        isInApp && (!state.isOnline || state.isSlow || state.showSnackbar);

    if (shouldShow) {
      if (_controller.value < 1.0) {
        _controller.forward();
      }
    } else {
      if (_controller.value > 0.0) {
        _controller.reverse();
      }
    }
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
    ref.listen<NetworkState>(networkProvider, (_, next) {
      _checkAndUpdateBannerState(next);
    });

    final networkState = ref.watch(networkProvider);
    final isOnline = networkState.isOnline;
    final isSlow = networkState.isSlow;

    final String title;
    final IconData icon;

    if (!isOnline) {
      title = 'No internet connection';
      icon = Icons.wifi_off_rounded;
    } else if (isSlow) {
      title = 'Slow network';
      icon = Icons.network_check_rounded;
    } else if (networkState.showSnackbar) {
      title = 'Back online';
      icon = Icons.wifi_rounded;
    } else {
      title = _lastTitle;
      icon = _lastIcon;
    }

    _lastTitle = title;
    _lastIcon = icon;

    final mq = MediaQuery.of(context);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, _) {
          final animValue = _animation.value;
          final adjustedTopPadding = mq.padding.top * (1.0 - animValue);

          return Column(
            children: [
              if (animValue > 0.0)
                ClipRect(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    heightFactor: animValue,
                    child: Container(
                      width: double.infinity,
                      color: _barBgColor,
                      padding: EdgeInsets.only(
                        top: mq.padding.top,
                        bottom: 6,
                        left: 16,
                        right: 16,
                      ),
                      child: SizedBox(
                        height: 24,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(icon, size: 15, color: Colors.white),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.subtitleRegular.copyWith(
                                  color: Colors.white,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: MediaQuery(
                  data: mq.copyWith(
                    padding: mq.padding.copyWith(top: adjustedTopPadding),
                  ),
                  child: widget.child,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Inline per-screen banner for data served from the Firestore cache.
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
                        color: _staleColor,
                        decoration: TextDecoration.none,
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
