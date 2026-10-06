import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/material.dart';

/// A horizontal divider that fades to transparent at both enAppColors.
///
/// Usage:
/// ```dart
/// FadingDivider(horizontalPadding: 3.w);
/// ```
class FadingDivider extends StatelessWidget {
  final double height;
  final Color? color;
  final double horizontalPadding;
  final double verticalPadding;

  const FadingDivider({
    super.key,
    this.height = 1.0,
    this.color,
    this.horizontalPadding = 0.0,
    this.verticalPadding = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final Color base = color ?? AppColors.greyStroke;

    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding, vertical: verticalPadding),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                base.withValues(alpha: 0.0),
                base.withValues(alpha: 0.85),
                base.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        ),
      ),
    );
  }
}

