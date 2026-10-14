import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/services/typing_indicator_service.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';

/// Clean, modern live typing/recording pill for chat screens.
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
    final text = widget.participants.formatActivityText();
    final accentColor = hasRecording
        ? const Color(0xFFEF4444) // Red for recording
        : AppColors.primary;

    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 0.6.h),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: widget.isDark
                ? Colors.white.withValues(alpha: 0.1)
                : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.22),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: _pulseAnim,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    hasRecording ? Icons.mic_rounded : Icons.edit_note_rounded,
                    size: 13,
                    color: accentColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 9.5.rf,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF334155),
                    letterSpacing: 0.1,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              _DotPulse(color: accentColor),
            ],
          ),
        ),
      ),
    );
  }
}

/// Three small pulsing dots indicating activity
class _DotPulse extends StatefulWidget {
  final Color color;
  const _DotPulse({required this.color});

  @override
  State<_DotPulse> createState() => _DotPulseState();
}

class _DotPulseState extends State<_DotPulse> with SingleTickerProviderStateMixin {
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final val = _controller.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final delay = index * 0.25;
            final anim = ((val - delay) % 1.0).clamp(0.0, 1.0);
            final scale = 0.5 + 0.5 * (1 - (anim - 0.5).abs() * 2);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              width: 3.5 * scale,
              height: 3.5 * scale,
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: 0.8),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}
