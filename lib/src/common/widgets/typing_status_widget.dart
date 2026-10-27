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

/// Compact, elegant typing/recording indicator pill for chat screens.
/// Features:
/// - Compact container (no text).
/// - Icon (mic for recording, edit/typing for typing).
/// - Tiny stroke/ring colored by role (or gradient for multi-role).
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
    final primaryColor = colors.first;

    final ringDecoration = isMultiRole
        ? BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          )
        : BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: primaryColor, width: 1.5),
          );

    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: widget.isDark
                ? Colors.white.withValues(alpha: 0.1)
                : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
            border: Border.all(
              color: primaryColor.withValues(alpha: 0.18),
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: _pulseAnim,
                child: Container(
                  padding: isMultiRole ? const EdgeInsets.all(1.5) : EdgeInsets.zero,
                  decoration: ringDecoration,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      hasRecording ? Icons.mic_rounded : Icons.edit_note_rounded,
                      size: 13,
                      color: primaryColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _DotPulse(colors: colors),
            ],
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
            final dotColor = colors.length > 1
                ? colors[index % colors.length]
                : primaryColor;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              width: 3.5 * scale,
              height: 3.5 * scale,
              decoration: BoxDecoration(
                color: dotColor.withValues(alpha: 0.85),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}
