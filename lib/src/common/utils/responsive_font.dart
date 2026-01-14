import 'dart:math';

import 'package:sizer/sizer.dart';

/// Utility that keeps typography in a tight range across devices.
/// Uses the shortest screen side so phones and tablets share a similar base.
class ResponsiveFont {
  const ResponsiveFont._();

  static double scale(double base) {
    final width = Device.width;
    final height = Device.height;

    if (width == 0 || height == 0) {
      return base;
    }

    final shortestSide = min(width, height);
    const designShortestSide = 390.0; // iPhone 13/14 width in logical px.

    var scale = shortestSide / designShortestSide;

    if (Device.screenType == ScreenType.tablet) {
      scale *= 1.18; // Tablet screens can afford slightly larger text.
    }

    final normalizedScale = scale.clamp(0.94, 1.04).toDouble();

    return base * normalizedScale;
  }
}

extension ResponsiveFontExtension on num {
  double get rf => ResponsiveFont.scale(toDouble());
}
