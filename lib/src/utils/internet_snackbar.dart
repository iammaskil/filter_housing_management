// network_overlay_widget.dart
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/utils/network_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common/theme/text_style.dart';

class NetworkOverlayWidget extends ConsumerWidget {
  final Widget child;

  const NetworkOverlayWidget({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final networkState = ref.watch(networkProvider);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          child,
          if (networkState.showSnackbar)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(left: 10, right: 10, top: 20),
                  child: Center(
                    child: _NetworkSnackbar(
                      isOnline: networkState.isOnline,
                      message: networkState.message,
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

class _NetworkSnackbar extends StatelessWidget {
  final bool isOnline;
  final String message;

  const _NetworkSnackbar({
    required this.isOnline,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isOnline ? AppColors.primary : const Color(0xFFF44336),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 6,
      ),
      child: Text(
        message,
        style: AppTextStyles.caption.copyWith(color: Colors.white),
        textAlign: TextAlign.center,
      ),
    );
  }
}
