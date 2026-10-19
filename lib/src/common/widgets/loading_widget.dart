import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';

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

  /// Switches the spinner to a done checkmark icon, displays the success message,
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

class LoadingWidget extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final bool isSuccess = status == LoadingStatus.success;
    final bool isError = status == LoadingStatus.error;

    return Positioned.fill(
      child: Material(
        type: MaterialType.transparency,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0),
          child: Container(
            color: Colors.black.withValues(alpha: 0.25),
            child: Center(
              child: Container(
                constraints: const BoxConstraints(
                  minWidth: 160,
                  maxWidth: 280,
                ),
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.06),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                    if (isSuccess)
                      BoxShadow(
                        color: const Color(0xFF2E7D32).withValues(alpha: 0.12),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                  ],
                ),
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
                              width: 32,
                              height: 32,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE8F5E9),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: Color(0xFF2E7D32),
                                size: 20,
                              ),
                            )
                          : isError
                              ? Container(
                                  key: const ValueKey('error_icon'),
                                  width: 32,
                                  height: 32,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFFEBEE),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    color: Color(0xFFC62828),
                                    size: 20,
                                  ),
                                )
                              : SizedBox(
                                  key: const ValueKey('spinner'),
                                  height: 26,
                                  child: Center(
                                    child: SpinKitThreeBounce(
                                      color: AppColors.primary,
                                      size: 20.0,
                                    ),
                                  ),
                                ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isSuccess
                            ? const Color(0xFF1B5E20)
                            : isError
                                ? const Color(0xFFB71C1C)
                                : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 11.rf,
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
