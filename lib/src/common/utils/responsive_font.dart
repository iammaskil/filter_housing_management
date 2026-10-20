import 'dart:math';

import 'package:sizer/sizer.dart';

/// Utility that keeps typography in a tight range across devices.
/// Uses the shortest screen side so phones and tablets share a similar base.
class ResponsiveFont {
  const ResponsiveFont._();

  static const double _designShortestSide = 390.0; // Reference width (iPhone 13/14)

  static double scale(double base) {
    final width = Device.width;
    final height = Device.height;

    if (width == 0 || height == 0) {
      return base;
    }

    final shortestSide = min(width, height);

    // Keep phone scaling within a tight, tested range
    final factor =
        (shortestSide / _designShortestSide).clamp(0.94, 1.04).toDouble();

    // Explicit tablet boost applied post-clamp so it is never swallowed
    final tabletBoost = Device.screenType == ScreenType.tablet ? 1.08 : 1.0;

    return base * factor * tabletBoost;
  }
}

extension ResponsiveFontExtension on num {
  double get rf => ResponsiveFont.scale(toDouble());
}
