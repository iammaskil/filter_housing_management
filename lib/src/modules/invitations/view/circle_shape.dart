import 'package:flutter/material.dart';

class CircleThumbShape extends RangeSliderThumbShape {
  final double thumbRadius;

  const CircleThumbShape({
    this.thumbRadius = 8.0,
  });

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) {
    return Size.fromRadius(thumbRadius);
  }

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    bool? isDiscrete,
    bool? isEnabled,
    bool? isOnTop,
    TextDirection? textDirection,
    required SliderThemeData sliderTheme,
    Thumb? thumb,
    bool? isPressed,
  }) {
    final Canvas canvas = context.canvas;

    // ── Drop shadow ────────────────────────────────────────────────────────────
    final shadowPaint = Paint()
      ..color = const Color(0xFF2FB9B1).withValues(alpha: 0.30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(center.translate(0, 2), thumbRadius, shadowPaint);

    // ── White fill ─────────────────────────────────────────────────────────────
    final fillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, thumbRadius, fillPaint);

    // ── Teal border ────────────────────────────────────────────────────────────
    final borderPaint = Paint()
      ..color = sliderTheme.thumbColor ?? const Color(0xFF2FB9B1)
      ..strokeWidth = isPressed == true ? 3.0 : 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, thumbRadius, borderPaint);

    // ── Inner teal dot (pressed state) ─────────────────────────────────────────
    if (isPressed == true) {
      final dotPaint = Paint()
        ..color = (sliderTheme.thumbColor ?? const Color(0xFF2FB9B1)).withValues(alpha: 0.25)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, thumbRadius * 0.45, dotPaint);
    }
  }
}

  // @override
  // void paint(PaintingContext context, Offset center,
  //     {Animation<double> activationAnimation,
  //     Animation<double> enableAnimation,
  //     bool isDiscrete,
  //     TextPainter labelPainter,
  //     RenderBox parentBox,
  //     SliderThemeData sliderTheme,
  //     TextDirection textDirection,
  //     double value}) {
  //   final Canvas canvas = context.canvas;

  //   final fillPaint = Paint()
  //     ..color = Colors.white
  //     ..style = PaintingStyle.fill;

  //   final borderPaint = Paint()
  //     ..color = sliderTheme.thumbColor
  //     ..strokeWidth = 2
  //     ..style = PaintingStyle.stroke;

  //   canvas.drawCircle(center, thumbRadius, fillPaint);
  //   canvas.drawCircle(center, thumbRadius, borderPaint);
  // }