import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/services/typing_indicator_service.dart';

/// Role-based color palette for typing/recording indicators:
/// Resident = Teal, Manager = Purple, Technician = Amber.
class _TypingRoleColors {
  static const Color resident = Color(0xFF2FB9B1); // Teal
  static const Color manager = Color(0xFF4A45B5); // Purple
  static const Color technician = Color(0xFFF59E0B); // Amber

  static Color forRole(String role) {
    final r = role.toLowerCase().trim();
    if (r.contains('tech')) return technician;
    if (r.contains('manage') || r.contains('admin')) return manager;
    return resident;
  }

  static List<Color> resolveColors(List<TypingParticipant> participants) {
    if (participants.isEmpty) return [resident];
    final distinctColors = <Color>{};
    for (final p in participants) {
      distinctColors.add(forRole(p.role));
    }
    return distinctColors.toList();
  }
}

/// Opacity of the gradient fill behind the icon / dots. Tweak to taste.
const double _kFillAlpha = 0.22;

/// Draws a translucent linear-gradient fill + a linear-gradient stroke.
/// Fully rounded (circle for square sizes, pill for wide sizes).
/// One color => same color on both ends of the gradient.
class _GradientOutlinePainter extends CustomPainter {
  final List<Color> colors;
  final double fillAlpha;
  final double strokeAlpha;
  final double strokeWidth;

  const _GradientOutlinePainter({
    required this.colors,
    required this.strokeWidth,
    this.fillAlpha = _kFillAlpha,
    this.strokeAlpha = 1.0,
  });

  Shader _shader(List<Color> c, Rect rect) {
    final stops = c.length == 1 ? [c.first, c.first] : c;
    return LinearGradient(
      colors: stops,
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).createShader(rect);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shapeRect = rect.deflate(strokeWidth / 2);
    final rrect = RRect.fromRectAndRadius(
      shapeRect,
      Radius.circular(shapeRect.shortestSide / 2),
    );

    // Translucent gradient fill
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = _shader(
          colors.map((c) => c.withValues(alpha: fillAlpha)).toList(),
          rect,
        ),
    );

    // Gradient stroke
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..shader = _shader(
          colors.map((c) => c.withValues(alpha: strokeAlpha)).toList(),
          rect,
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _GradientOutlinePainter old) =>
      !listEquals(old.colors, colors) ||
      old.fillAlpha != fillAlpha ||
      old.strokeAlpha != strokeAlpha ||
      old.strokeWidth != strokeWidth;
}

/// Mic / typing icon. Single role => solid color, multi-role => gradient.
class _RoleIcon extends StatelessWidget {
  final bool hasRecording;
  final List<Color> colors;
  final double size;

  const _RoleIcon({
    required this.hasRecording,
    required this.colors,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final icon = hasRecording ? Icons.mic_rounded : Icons.edit_note_rounded;

    if (colors.length == 1) {
      return Icon(icon, size: size, color: colors.first);
    }

    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => LinearGradient(
        colors: colors,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bounds),
      child: Icon(icon, size: size, color: Colors.white),
    );
  }
}

/// Circular badge: gradient stroke + translucent gradient fill + centered icon.
class _GradientIconBadge extends StatelessWidget {
  final bool hasRecording;
  final List<Color> colors;
  final double size;
  final double iconSize;
  final double strokeWidth;

  const _GradientIconBadge({
    required this.hasRecording,
    required this.colors,
    required this.size,
    required this.iconSize,
    this.strokeWidth = 1.5,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GradientOutlinePainter(
          colors: colors,
          strokeWidth: strokeWidth,
        ),
        child: Center(
          child: _RoleIcon(
            hasRecording: hasRecording,
            colors: colors,
            size: iconSize,
          ),
        ),
      ),
    );
  }
}

/// Compact, elegant typing/recording indicator pill for chat screens.
/// Features:
/// - Compact container (no text).
/// - Icon (mic for recording, edit/typing for typing).
/// - Gradient stroke + translucent gradient fill (multi-role => multi-color).
/// - Live swiggling/pulsing dot.
class TypingChatPill extends StatefulWidget {
  final List<TypingParticipant> participants;
  final bool isDark;

  const TypingChatPill({
    super.key,
    required this.participants,
    this.isDark = false,
  });

  @override
  State<TypingChatPill> createState() => _TypingChatPillState();
}

class _TypingChatPillState extends State<TypingChatPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.82, end: 1.0).animate(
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
    if (widget.participants.isEmpty) return const SizedBox.shrink();

    final hasRecording = widget.participants.hasRecording;
    final colors = _TypingRoleColors.resolveColors(widget.participants);
    final isMultiRole = colors.length > 1;

    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: CustomPaint(
          painter: _GradientOutlinePainter(
            colors: colors,
            strokeWidth: 1.0,
            fillAlpha: widget.isDark ? _kFillAlpha : _kFillAlpha * 0.6,
            strokeAlpha: isMultiRole ? 1.0 : 0.35,
          ),
          child: Container(
            constraints: const BoxConstraints(minHeight: 28),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: _pulseAnim,
                  child: _GradientIconBadge(
                    hasRecording: hasRecording,
                    colors: colors,
                    size: 22,
                    iconSize: 13,
                  ),
                ),
                const SizedBox(width: 6),
                _DotPulse(colors: colors),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Swiggling live dots with role coloring/gradient
class _DotPulse extends StatefulWidget {
  final List<Color> colors;
  const _DotPulse({required this.colors});

  @override
  State<_DotPulse> createState() => _DotPulseState();
}

class _DotPulseState extends State<_DotPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final primaryColor = colors.first;
    final isMultiRole = colors.length > 1;

    final gradient = LinearGradient(
      colors: colors,
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final val = _controller.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final delay = index * 0.22;
            final anim = ((val - delay) % 1.0).clamp(0.0, 1.0);
            final scale = 0.5 + 0.5 * (1 - (anim - 0.5).abs() * 2);

            final dotWidget = Container(
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              width: 3.5 * scale,
              height: 3.5 * scale,
              decoration: BoxDecoration(
                color: isMultiRole
                    ? Colors.white.withValues(alpha: 0.85)
                    : primaryColor.withValues(alpha: 0.85),
                shape: BoxShape.circle,
              ),
            );

            if (isMultiRole) {
              return ShaderMask(
                shaderCallback: (bounds) => gradient.createShader(bounds),
                child: dotWidget,
              );
            }

            return dotWidget;
          }),
        );
      },
    );
  }
}