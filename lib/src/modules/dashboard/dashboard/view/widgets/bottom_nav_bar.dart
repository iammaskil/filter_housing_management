import 'dart:math';
import 'dart:async';
import 'package:filter_housing_management_app/src/common/model/panic_model.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/panic/controller/panic_controller.dart';
import 'package:filter_housing_management_app/src/modules/panic/state/panic_state.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import '../../../../../common/assets.dart';
import '../../../../../common/colors.dart';
import '../../../../../common/theme/text_style.dart';
import '../../../../../routes/app_routes.dart';
import '../../../../../common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'panic_logs_screen.dart';

class BottomNavBar extends ConsumerWidget {
  const BottomNavBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final panicNotifier = ref.read(panicControllerProvider.notifier);
    final panicState = ref.watch(panicControllerProvider);
    final userState = ref.watch(userProvider);
    final liveUser =
        ref.watch(unitUserStreamProvider).value ?? userState.user.value;
    final estateState = ref.watch(estateProvider);
    final estateFeatures = estateState.estate.valueOrNull?.features;

    // Get feature flags from Estate (configured in Admin App)
    final meetingsEnabled = estateFeatures?.meetings ?? true;
    final invitationsEnabled = estateFeatures?.invitations ?? true;
    final panicEnabled = estateFeatures?.panic ?? true;

    // Member-specific restrictions
    final isMember = liveUser?.isMember ?? false;
    final isInUnit = liveUser?.isInUnit ?? false;
    final isRestrictedByPrincipal = liveUser?.isRestrictedByPrincipal ?? false;

    // Members not in a unit: disable everything except Panic and Settings
    // Members in a unit but restricted by principal: also disable everything except Panic and Settings
    final memberBlocked = isMember && (!isInUnit || isRestrictedByPrincipal);

    // pilot mode
    final pilotSettings = estateState.estate.valueOrNull?.pilotSettings;
    final bool isPilotModeEnabled = pilotSettings?.isEnabled ?? false;
    final bool communityLocked =
        isPilotModeEnabled && (pilotSettings?.communityLocked ?? false);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Pilot Mode pill ──────────────────────────────────────────
        if (isPilotModeEnabled)
          Container(
            // margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.tealDark, AppColors.teal],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.tealDark.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.rocket_launch_rounded,
                    color: Colors.white, size: 13),
                const SizedBox(width: 5),
                Text(
                  'Pilot Mode',
                  style: AppTextStyles.hintText.copyWith(
                    fontSize: 11,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),

        // ── Main nav bar ─────────────────────────────────────────────
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.05),
                    blurRadius: 40,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _NavIcon(
                    active: true,
                    label: 'Home',
                    asset: AppAssets.home,
                    onTap: () {},
                    isEnabled: true,
                  ),
                  _NavIcon(
                    active: false,
                    label: 'Meetings',
                    asset: AppAssets.meetingBnb,
                    onTap: !communityLocked && meetingsEnabled && !memberBlocked
                        ? () => context.push(AppRoutes.meetings)
                        : null,
                    isEnabled:
                        !communityLocked && meetingsEnabled && !memberBlocked,
                  ),
                  _FloatingAddButton(
                    onTap: invitationsEnabled && !memberBlocked
                        ? () => context.push(AppRoutes.createInvitation)
                        : null,
                    isEnabled: invitationsEnabled && !memberBlocked,
                  ),
                  _NavIcon(
                    active: false,
                    asset: AppAssets.panic,
                    isPanic: true,
                    label: 'Panic',
                    onTap: !communityLocked && panicEnabled
                        ? () => _showModernPanicDialog(
                            context, ref, panicNotifier, panicState)
                        : null,
                    isEnabled: !communityLocked && panicEnabled,
                  ),
                  _NavIcon(
                    active: false,
                    label: 'Settings',
                    asset: AppAssets.settingsBnb,
                    onTap: () => context.push(AppRoutes.settings),
                    isEnabled: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NavIcon extends StatelessWidget {
  final bool active;
  final String asset;
  final VoidCallback? onTap;
  final bool isPanic;
  final String? label;
  final bool isEnabled;

  const _NavIcon({
    required this.active,
    required this.asset,
    required this.onTap,
    this.isPanic = false,
    this.label,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isEnabled
          ? onTap
          : () {
              if (label != null) {
                showInfoSnack(
                  context: context,
                  message: '$label is not available for your estate',
                );
              }
            },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.all(active ? 14 : 12),
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: SvgPicture.asset(
              asset,
              height: 20,
              width: 20,
              colorFilter: ColorFilter.mode(
                isEnabled
                    ? (active
                        ? AppColors.primary
                        : isPanic
                            ? AppColors.error
                            : Colors.grey.shade600)
                    : Colors.grey.shade300,
                BlendMode.srcIn,
              ),
            ),
          ),
          Text(
            label ?? '',
            style: AppTextStyles.hintText.copyWith(
              fontSize: 11.rf,
              color: isEnabled
                  ? (active
                      ? AppColors.primary
                      : isPanic
                          ? AppColors.error
                          : Colors.grey.shade600)
                  : Colors.grey.shade300,
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingAddButton extends StatelessWidget {
  final VoidCallback? onTap;
  final bool isEnabled;

  const _FloatingAddButton({
    required this.onTap,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isEnabled
          ? onTap
          : () {
              showInfoSnack(
                context: context,
                message: 'Invitations are not available for your estate',
              );
            },
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isEnabled
                ? [
                    AppColors.primary,
                    AppColors.primary.withValues(alpha: 0.8),
                  ]
                : [
                    Colors.grey.shade400,
                    Colors.grey.shade300,
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(
          Icons.add_rounded,
          color: isEnabled ? Colors.white : Colors.grey.shade600,
          size: 28,
        ),
      ),
    );
  }
}

void _showModernPanicDialog(
  BuildContext context,
  WidgetRef ref,
  PanicController panicNotifier,
  PanicState panicState,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _PanicBottomSheet(
      ref: ref,
      panicNotifier: panicNotifier,
      panicState: panicState,
    ),
  );
}

class _PanicBottomSheet extends StatefulWidget {
  final WidgetRef ref;
  final PanicController panicNotifier;
  final PanicState panicState;

  const _PanicBottomSheet({
    required this.ref,
    required this.panicNotifier,
    required this.panicState,
  });

  @override
  State<_PanicBottomSheet> createState() => _PanicBottomSheetState();
}

class _PanicBottomSheetState extends State<_PanicBottomSheet> {
  double _dragOffset = 0;
  bool _isActivated = false;
  bool _isSending = false;
  double _dragProgress = 0;
  int _countdown = 5;
  Timer? _timer;

  // Track dimensions
  static const double _buttonSize = 60.0;
  static const double _trackHeight = 70.0;
  static const double _trackPadding = 5.0;

  void _handleDragUpdate(DragUpdateDetails details, double maxDragDistance) {
    if (_isActivated || _isSending) return; // Prevent dragging after activation

    setState(() {
      final newOffset =
          (_dragOffset + details.delta.dx).clamp(0.0, maxDragDistance);
      _dragOffset = newOffset;
      _dragProgress =
          maxDragDistance == 0 ? 0 : (_dragOffset / maxDragDistance);

      // Check if reached the end
      if (_dragOffset >= maxDragDistance && !_isActivated) {
        _isActivated = true;
        HapticFeedback.heavyImpact();
        _triggerPanic();
      } else if (_dragProgress > 0.7) {
        // Medium haptic when getting close
        HapticFeedback.mediumImpact();
      }
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!_isActivated && !_isSending) {
      setState(() {
        _dragOffset = 0;
        _dragProgress = 0;
      });
    }
  }

  void _triggerPanic() async {
    // Show sending state
    setState(() {
      _isSending = true;
      _dragProgress = 1;
      _countdown = 5;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (!_isSending) {
        timer.cancel();
        return;
      }
      setState(() {
        _countdown--;
      });
      if (_countdown <= 0) {
        timer.cancel();
        _executePanic();
      }
    });
  }

  void _executePanic() {
    if (!mounted) return;
    // Send the panic alert
    if (widget.panicState.panicLoadingState == PanicLoadingState.idle) {
      final user = widget.ref.read(userProvider).user.value;
      if (user != null) {
        widget.panicNotifier.createPanic(
          PanicModel(
            uid: user.uid,
            deviceId: 'panic-device-01',
            estateId: user.estateId,
            residentName: user.name,
            address: user.houseNumber ?? '200',
            phoneNumber: user.phoneNumber,
          ),
          context,
        );
      }
    }

    // Close the bottom sheet immediately after sending
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _cancelPanic() {
    _timer?.cancel();
    if (!mounted) return;
    setState(() {
      _isSending = false;
      _isActivated = false;
      _dragOffset = 0;
      _dragProgress = 0;
      _countdown = 5;
    });
  }

  void _showPanicLogs(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PanicLogsScreen(ref: widget.ref),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final rawTrackWidth = max(screenWidth - 64, 0.0);
    final cappedTrackWidth = rawTrackWidth.clamp(0.0, 420.0);

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          // Logs button row
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () => _showPanicLogs(context),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.history_rounded,
                        size: 14, color: Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text(
                      'Logs',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Pulsing icon with scale animation
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: _dragProgress.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            builder: (context, value, child) {
              return Transform.scale(
                scale: 1.0 + (value * 0.1), // Subtle scale effect
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color:
                        AppColors.error.withValues(alpha: 0.1 + (value * 0.15)),
                    border: Border.all(
                      color: AppColors.error
                          .withValues(alpha: 0.3 + (value * 0.5)),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: _isSending
                        ? SizedBox(
                            width: 40,
                            height: 40,
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.error,
                              ),
                              strokeWidth: 3,
                            ),
                          )
                        : SvgPicture.asset(
                            AppAssets.panic,
                            height: 40,
                            colorFilter: ColorFilter.mode(
                              AppColors.error,
                              BlendMode.srcIn,
                            ),
                          ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          Text(
            'Emergency SOS',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: Colors.grey.shade900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isSending
                ? 'Sending in $_countdown...'
                : _isActivated
                    ? 'Emergency alert activated!'
                    : 'Swipe right to alert security',
            style: TextStyle(
              fontSize: 15,
              color: _isSending || _isActivated
                  ? AppColors.error
                  : Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 40),

          // Custom swipe track
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: cappedTrackWidth),
            child: SizedBox(
              height: _trackHeight,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final trackWidth = constraints.maxWidth;
                  final maxDragDistance =
                      max(trackWidth - _buttonSize - (_trackPadding * 2), 0.0);
                  final effectiveOffset = min(_dragOffset, maxDragDistance);
                  final progress = maxDragDistance == 0
                      ? 0.0
                      : (effectiveOffset / maxDragDistance).clamp(0.0, 1.0);

                  if ((progress - _dragProgress).abs() > 0.01 ||
                      (_dragOffset != effectiveOffset)) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      setState(() {
                        _dragOffset = effectiveOffset;
                        _dragProgress = progress;
                      });
                    });
                  }

                  return Stack(
                    children: [
                      Container(
                        height: _trackHeight,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(_trackHeight / 2),
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 100),
                        width:
                            effectiveOffset + _buttonSize + (_trackPadding * 2),
                        height: _trackHeight,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.error.withValues(alpha: 0.2),
                              AppColors.error
                                  .withValues(alpha: 0.3 + (progress * 0.2)),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(_trackHeight / 2),
                        ),
                      ),
                      if (effectiveOffset < 50 && !_isSending)
                        Positioned.fill(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 80),
                              child: Text(
                                'Swipe to activate emergency',
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (effectiveOffset >= 50 && !_isActivated && !_isSending)
                        Positioned.fill(
                          child: Center(
                            child: Text(
                              '${(progress * 100).toInt()}%',
                              style: TextStyle(
                                color: AppColors.error,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      if (_isSending)
                        Positioned.fill(
                          child: Center(
                            child: Text(
                              'Sending...',
                              style: TextStyle(
                                color: AppColors.error,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      AnimatedPositioned(
                        duration: _isActivated || _isSending
                            ? const Duration(milliseconds: 200)
                            : const Duration(milliseconds: 100),
                        curve: Curves.easeOut,
                        left: effectiveOffset + _trackPadding,
                        top: _trackPadding,
                        child: GestureDetector(
                          onHorizontalDragUpdate: (details) =>
                              _handleDragUpdate(details, maxDragDistance),
                          onHorizontalDragEnd: _handleDragEnd,
                          child: Container(
                            width: _buttonSize,
                            height: _buttonSize,
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              shape: BoxShape.circle,
                            ),
                            child: _isSending
                                ? Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: CircularProgressIndicator(
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                      strokeWidth: 3,
                                    ),
                                  )
                                : Icon(
                                    _isActivated
                                        ? Icons.check_rounded
                                        : Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 32),

          // Cancel / Cancel Alert button
          if (_isSending)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: AppButton.outline(
                text: 'Cancel Alert',
                textColor: AppColors.error,
                borderColor: AppColors.error,
                onPressed: _cancelPanic,
              ),
            )
          else if (!_isActivated)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: AppButton.outline(
                text: 'Cancel',
                textColor: Colors.grey.shade700,
                borderColor: Colors.grey.shade300,
                onPressed: () => Navigator.pop(context),
              ),
            ),
          const SizedBox(height: 16),
        ],
      ),
    ),
  ),
);
  }
}
