import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';

class LiveCountdownBadge extends StatefulWidget {
  final DateTime targetDate;
  final Color badgeColor;
  final Color backgroundColor;
  final String prefix;
  final String suffix;
  final IconData? icon;
  final bool isCompact;

  const LiveCountdownBadge({
    super.key,
    required this.targetDate,
    required this.badgeColor,
    required this.backgroundColor,
    this.prefix = '',
    this.suffix = '',
    this.icon,
    this.isCompact = false,
  });

  @override
  State<LiveCountdownBadge> createState() => _LiveCountdownBadgeState();
}

class _LiveCountdownBadgeState extends State<LiveCountdownBadge> {
  late Timer _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final diff = widget.targetDate.difference(DateTime.now());
    if (mounted) {
      setState(() => _remaining = diff.isNegative ? Duration.zero : diff);
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining == Duration.zero) {
      // If it's 0 days grace and it hit 0, it means restricted. 
      // But typically state will refresh and change the parent to Restricted.
      // Until then, just show 0s.
    }

    final hours = _remaining.inHours;
    final minutes = _remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = _remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    
    final timeStr = hours > 0
        ? '${hours}h ${minutes}m ${seconds}s'
        : '${minutes}m ${seconds}s';

    final text = widget.isCompact
        ? '${hours.toString().padLeft(2, '0')}:$minutes:$seconds${widget.suffix}'
        : '${widget.prefix}$timeStr${widget.suffix}';

    return Container(
      padding: EdgeInsets.symmetric(horizontal: widget.isCompact ? 1.w : 2.w, vertical: 0.3.h),
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: widget.badgeColor.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null) ...[
            Icon(
              widget.icon,
              size: widget.isCompact ? 2.5.w : 3.2.w,
              color: widget.badgeColor,
            ),
            SizedBox(width: 1.w),
          ],
          Text(
            text,
            style: widget.isCompact 
                ? AppTextStyles.caption.copyWith(
                    color: widget.badgeColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 9.rf,
                  )
                : TextStyle(
                    color: widget.badgeColor,
                    fontSize: 8.5.rf,
                    fontWeight: FontWeight.w700,
                  ),
          ),
        ],
      ),
    );
  }
}
