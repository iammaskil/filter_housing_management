import 'dart:ui';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/services/biometric_service.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/activation_guard/activation_guard_provider.dart';
import 'package:filter_housing_management_app/src/modules/auth/repository/auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:sizer/sizer.dart';

final appLockProvider = StateProvider<bool>((ref) => false);

// ── Lifecycle observer ────────────────────────────────────────────────────────

class AppLifecycleObserver extends ConsumerStatefulWidget {
  final Widget child;
  const AppLifecycleObserver({super.key, required this.child});

  @override
  ConsumerState<AppLifecycleObserver> createState() =>
      _AppLifecycleObserverState();
}

class _AppLifecycleObserverState extends ConsumerState<AppLifecycleObserver>
    with WidgetsBindingObserver {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    final isLocked = ref.read(appLockProvider);

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive || 
        state == AppLifecycleState.detached ) {
      final service = ref.read(biometricServiceProvider);
      final enabled = await service.isBiometricEnabled();
      if (enabled) {
        ref.read(appLockProvider.notifier).state = true;
      }
    }

    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        ref.read(activationControllerProvider).validateSessionOnResume(
              ref.read(authRepositoryProvider),
              context,
            );
      }
      if (isLocked) {
        _authenticate();
      }
    }
  }

  Future<void> _authenticate() async {
    final auth = LocalAuthentication();
    try {
      final success = await auth.authenticate(
        localizedReason: 'Authenticate to continue',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
      if (success && mounted) {
        ref.read(appLockProvider.notifier).state = false;
      }
    } catch (_) {
      // stays locked
    }
  }

  @override
  Widget build(BuildContext context) {
    // ── Realtime Global Single-Device Watcher ──────────────────────────────
    // Immediately catches server-side active_device_id changes across all screens
    ref.listen<AsyncValue<String?>>(userActiveDeviceStreamProvider, (previous, next) {
      if (next.hasValue && next.value != null && mounted) {
        ref.read(activationControllerProvider).takeAction(
              ref.read(authRepositoryProvider),
              context,
            );
      }
    });

    return widget.child;
  }
}

// ── Lock guard ────────────────────────────────────────────────────────────────
class LockGuard extends ConsumerWidget {
  final Widget child;
  const LockGuard({super.key, required this.child});
 
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLocked = ref.watch(appLockProvider);
 
    return Stack(children: [
      child,
      if (isLocked)
        Positioned.fill(
          child: _LockScreen(
            onUnlock: () async {
              final auth = LocalAuthentication();
              try {
                final success = await auth.authenticate(
                  localizedReason: 'Authenticate to continue',
                  options: const AuthenticationOptions(
                    biometricOnly: false,
                    stickyAuth: true,
                  ),
                );
                if (success) {
                  ref.read(appLockProvider.notifier).state = false;
                }
              } catch (_) {}
            },
          ),
        ),
    ]);
  }
}
 
// ── Lock screen ───────────────────────────────────────────────────────────────
 
class _LockScreen extends StatefulWidget {
  final VoidCallback onUnlock;
  const _LockScreen({required this.onUnlock});
 
  @override
  State<_LockScreen> createState() => _LockScreenState();
}
 
class _LockScreenState extends State<_LockScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double>   _pulseAnimation;
 
  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }
 
  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }
 
  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      // Material here is what fixes the yellow double-underline on Text widgets.
      // Without a Material ancestor, DefaultTextStyle from the app bleeds through
      // and applies its debug decoration to bare Text nodes.
      child: Material(
        color: Colors.black.withValues(alpha: 0.72),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
 
              // App name
              Text(
                'FILTER ESTATE',
                style: TextStyle(
                  fontSize: 11.rf,
                  fontWeight: FontWeight.w800,
                  color: Colors.white.withValues(alpha: 0.5),
                  letterSpacing: 3.5,
                ),
              ),
              SizedBox(height: 5.h),
 
              // Pulsing fingerprint button
              GestureDetector(
                onTap: widget.onUnlock,
                child: ScaleTransition(
                  scale: _pulseAnimation,
                  child: Container(
                    width: 28.w, height: 28.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Container(
                        width: 20.w, height: 20.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              AppColors.teal.withValues(alpha: 0.9),
                              AppColors.tealDark,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.teal.withValues(alpha: 0.45),
                              blurRadius: 24,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.fingerprint_rounded,
                          size: 10.w,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
 
              SizedBox(height: 4.h),
 
              Text(
                'App locked',
                style: TextStyle(
                  fontSize: 18.rf,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              SizedBox(height: 0.8.h),
              Text(
                'Tap to authenticate and continue',
                style: TextStyle(
                  fontSize: 11.rf,
                  color: Colors.white.withValues(alpha: 0.55),
                  height: 1.5,
                ),
              ),
 
              const Spacer(),
 
              Padding(
                padding: EdgeInsets.only(bottom: 4.h),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shield_outlined,
                        size: 3.5.w, color: Colors.white.withValues(alpha: 0.35)),
                    SizedBox(width: 1.5.w),
                    Text(
                      'Secured by biometric authentication',
                      style: TextStyle(
                        fontSize: 10.rf,
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}