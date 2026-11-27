import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

enum LoadingStatus { loading, success, error }

class LoadingDialogState {
  final String message;
  final LoadingStatus status;

  const LoadingDialogState({
    required this.message,
    this.status = LoadingStatus.loading,
  });
}

class LoadingDialogController {
  final ValueNotifier<LoadingDialogState> stateNotifier;
  final BuildContext context;
  bool _isDismissed = false;

  LoadingDialogController(this.context, String initialMessage)
      : stateNotifier = ValueNotifier<LoadingDialogState>(
          LoadingDialogState(message: initialMessage),
        );

  void update(String newMessage) {
    if (!_isDismissed) {
      stateNotifier.value = LoadingDialogState(message: newMessage);
    }
  }

  /// Switches the indicator to a done checkmark icon, displays the success message,
  /// waits for [duration], and automatically dismisses the dialog.
  Future<void> showSuccess({
    String message = 'Success!',
    Duration duration = const Duration(milliseconds: 600),
  }) async {
    if (_isDismissed) return;
    stateNotifier.value = LoadingDialogState(
      message: message,
      status: LoadingStatus.success,
    );
    await Future.delayed(duration);
    dismiss();
  }

  void dismiss() {
    if (!_isDismissed) {
      _isDismissed = true;
      if (Navigator.of(context, rootNavigator: true).canPop()) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }
}

class LoadingWidget extends StatefulWidget {
  final String message;
  final LoadingStatus status;

  const LoadingWidget({
    super.key,
    this.message = 'Please wait...',
    this.status = LoadingStatus.loading,
  });

  static LoadingDialogController show(
    BuildContext context, {
    String message = 'Please wait...',
  }) {
    final controller = LoadingDialogController(context, message);
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      useRootNavigator: true,
      builder: (dialogCtx) => Stack(
        children: [
          ValueListenableBuilder<LoadingDialogState>(
            valueListenable: controller.stateNotifier,
            builder: (ctx, currentState, _) {
              return LoadingWidget(
                message: currentState.message,
                status: currentState.status,
              );
            },
          ),
        ],
      ),
    );
    return controller;
  }

  static void hide(BuildContext context) {
    if (Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  /// Exposes a compact SpinKit spinner for list tiles, inline cards, or small spaces.
  static Widget small({Color? color, double size = 18.0}) {
    return SizedBox(
      width: size * 3.0,
      height: size,
      child: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SpinKitThreeBounce(
            color: color ?? AppColors.primary,
            size: size,
          ),
        ),
      ),
    );
  }

  /// Exposes the same unified spinner style for button/inline loaders.
  static Widget spinner({Color? color, double size = 20.0}) {
    return SpinKitThreeBounce(
      color: color ?? AppColors.primary,
      size: size,
    );
  }

  @override
  State<LoadingWidget> createState() => _LoadingWidgetState();
}

class _LoadingWidgetState extends State<LoadingWidget>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _spinController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
    final curved = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );
    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.06).animate(curved);
    _opacityAnimation = Tween<double>(begin: 0.74, end: 1.0).animate(curved);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isSuccess = widget.status == LoadingStatus.success;
    final bool isError = widget.status == LoadingStatus.error;

    return Positioned.fill(
      child: Material(
        type: MaterialType.transparency,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6.0, sigmaY: 6.0),
          child: Container(
            color: Colors.black.withValues(alpha: 0.48),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: animation,
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: isSuccess
                          ? Container(
                              key: const ValueKey('done_icon'),
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE8F5E9),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: Color(0xFF2E7D32),
                                size: 28,
                              ),
                            )
                          : isError
                              ? Container(
                                  key: const ValueKey('error_icon'),
                                  width: 48,
                                  height: 48,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFFEBEE),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    color: Color(0xFFC62828),
                                    size: 28,
                                  ),
                                )
                              : SizedBox(
                                  key: const ValueKey('pulsing_logo_ring'),
                                  width: 84,
                                  height: 84,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      const Positioned.fill(
                                        child: CustomPaint(
                                          painter: _RingTrackPainter(),
                                        ),
                                      ),
                                      Positioned.fill(
                                        child: RotationTransition(
                                          turns: _spinController,
                                          child: const CustomPaint(
                                            painter: _RingArcPainter(),
                                          ),
                                        ),
                                      ),
                                      ScaleTransition(
                                        scale: _scaleAnimation,
                                        child: FadeTransition(
                                          opacity: _opacityAnimation,
                                          child: Image.asset(
                                            'assets/images/app_logo_transparent.png',
                                            width: 44,
                                            height: 44,
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.message,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.titleRegular.copyWith(
                        color: isSuccess
                            ? const Color(0xFFA5D6A7)
                            : isError
                                ? const Color(0xFFEF9A9A)
                                : Colors.white,
                        height: 1.35,
                        letterSpacing: -0.1,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingTrackPainter extends CustomPainter {
  const _RingTrackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 3.0;
    final rect = const Offset(strokeWidth / 2, strokeWidth / 2) &
        Size(size.width - strokeWidth, size.height - strokeWidth);
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawOval(rect, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RingArcPainter extends CustomPainter {
  const _RingArcPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 3.0;
    final rect = const Offset(strokeWidth / 2, strokeWidth / 2) &
        Size(size.width - strokeWidth, size.height - strokeWidth);
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 0.5, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
