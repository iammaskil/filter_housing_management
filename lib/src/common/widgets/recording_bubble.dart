import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/material.dart';

/// Animated "Recording..." bubble shown when the other party is recording a
/// voice note. Mirrors [TypingBubble] but uses a pulsing mic icon instead of
/// the three-dot animation.
class RecordingBubble extends StatefulWidget {
  final bool isManager;
  const RecordingBubble({super.key, this.isManager = true});

  @override
  State<RecordingBubble> createState() => _RecordingBubbleState();
}

class _RecordingBubbleState extends State<RecordingBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.35, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment:
          widget.isManager ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6, left: 12, right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: widget.isManager ? Colors.grey.shade100 : AppColors.primary,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: widget.isManager
                ? const Radius.circular(4)
                : const Radius.circular(18),
            bottomRight: widget.isManager
                ? const Radius.circular(18)
                : const Radius.circular(4),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _animation,
              builder: (context, _) {
                return Opacity(
                  opacity: _animation.value,
                  child: Icon(
                    Icons.mic_rounded,
                    size: 16,
                    color: widget.isManager
                        ? Colors.grey.shade600
                        : Colors.white,
                  ),
                );
              },
            ),
            const SizedBox(width: 6),
            Text(
              'Recording...',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color:
                    widget.isManager ? Colors.grey.shade600 : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
