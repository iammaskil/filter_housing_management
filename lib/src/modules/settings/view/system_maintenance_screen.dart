import 'dart:async';
import 'dart:ui';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SystemMaintenanceScreen extends StatefulWidget {
  final DateTime? endTime;
  final String? message;

  const SystemMaintenanceScreen({
    super.key,
    this.endTime,
    this.message,
  });

  @override
  State<SystemMaintenanceScreen> createState() =>
      _SystemMaintenanceScreenState();
}

class _SystemMaintenanceScreenState extends State<SystemMaintenanceScreen>
    with TickerProviderStateMixin {
  late Timer _timer;
  Duration _timeRemaining = Duration.zero;

  // Pulse animation for the live indicator badge
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;

  // Tick animation: fires every second to briefly scale the seconds card
  late final AnimationController _tickController;
  late final Animation<double> _tickAnim;

  @override
  void initState() {
    super.initState();
    _calculateTimeRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _calculateTimeRemaining();
      _tickController.forward(from: 0);
    });

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _pulseAnim = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );

    _tickController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _tickAnim = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _tickController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    _pulseController.dispose();
    _tickController.dispose();
    super.dispose();
  }

  void _calculateTimeRemaining() {
    if (widget.endTime == null) {
      setState(() => _timeRemaining = Duration.zero);
      return;
    }
    final difference = widget.endTime!.difference(DateTime.now());
    setState(() =>
        _timeRemaining = difference.isNegative ? Duration.zero : difference);
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final days = _timeRemaining.inDays;
    final hours = _timeRemaining.inHours % 24;
    final minutes = _timeRemaining.inMinutes % 60;
    final seconds = _timeRemaining.inSeconds % 60;

    final formattedEndTime = widget.endTime != null
        ? DateFormat('MMM dd, yyyy · hh:mm a').format(widget.endTime!)
        : 'To be confirmed';

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF0A1628), // deep navy
                Color(0xFF0D2020), // navyMid
                Color(0xFF0A1E1E), // deep dark teal
              ],
            ),
          ),
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 32),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.10),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // ── Live status badge ──────────────────────────
                            _LiveStatusBadge(pulseAnim: _pulseAnim),

                            const SizedBox(height: 24),

                            // ── Icon ───────────────────────────────────────
                            _IconBadge(pulseAnim: _pulseAnim),

                            const SizedBox(height: 24),

                            // ── Title ──────────────────────────────────────
                            Text(
                              'System Maintenance',
                              style: AppTextStyles.appBarTitle.copyWith(
                                color: Colors.white,
                                fontSize: 22.rf,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                              textAlign: TextAlign.center,
                            ),

                            const SizedBox(height: 10),

                            // ── Message ────────────────────────────────────
                            Text(
                              widget.message ??
                                  'Filter is undergoing scheduled maintenance to improve stability and performance. We\'ll be back shortly.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 13.rf,
                                height: 1.6,
                              ),
                            ),

                            const SizedBox(height: 32),

                            // ── Countdown label ────────────────────────────
                            Row(
                              children: [
                                Expanded(
                                    child: Divider(
                                        color:
                                            Colors.white.withValues(alpha: 0.08))),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  child: Text(
                                    'ESTIMATED RESTORATION',
                                    style: TextStyle(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.85),
                                      fontSize: 9.rf,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.8,
                                    ),
                                  ),
                                ),
                                Expanded(
                                    child: Divider(
                                        color:
                                            Colors.white.withValues(alpha: 0.08))),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // ── Countdown row ──────────────────────────────
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                _TimeCard(
                                  value: _pad(days),
                                  label: 'Days',
                                  isActive: false,
                                ),
                                const _ColonDivider(),
                                _TimeCard(
                                  value: _pad(hours),
                                  label: 'Hours',
                                  isActive: false,
                                ),
                                const _ColonDivider(),
                                _TimeCard(
                                  value: _pad(minutes),
                                  label: 'Mins',
                                  isActive: false,
                                ),
                                const _ColonDivider(),
                                // Seconds card gets the tick animation
                                ScaleTransition(
                                  scale: _tickAnim,
                                  child: _TimeCard(
                                    value: _pad(seconds),
                                    label: 'Secs',
                                    isActive: true,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 32),

                            // ── Estimated end time ─────────────────────────
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.07),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.schedule_rounded,
                                    color: Colors.white.withValues(alpha: 0.5),
                                    size: 15,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'Expected back by $formattedEndTime',
                                      style: TextStyle(
                                        color:
                                            Colors.white.withValues(alpha: 0.7),
                                        fontSize: 12.rf,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // ── Apology note ───────────────────────────────
                            Text(
                              'We apologise for any inconvenience.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.35),
                                fontSize: 11.rf,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Live Status Badge
// =============================================================================

class _LiveStatusBadge extends StatelessWidget {
  final Animation<double> pulseAnim;

  const _LiveStatusBadge({required this.pulseAnim});

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.5, end: 1.0).animate(pulseAnim),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.orange.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: Colors.orange.shade400,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.orange.withValues(alpha: 0.5),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 7),
            Text(
              'Maintenance in Progress',
              style: TextStyle(
                color: Colors.orange.shade300,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Icon Badge with pulsing outer ring
// =============================================================================

class _IconBadge extends StatelessWidget {
  final Animation<double> pulseAnim;

  const _IconBadge({required this.pulseAnim});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Outer pulsing ring
        FadeTransition(
          opacity: Tween<double>(begin: 0.0, end: 0.2).animate(pulseAnim),
          child: ScaleTransition(
            scale: Tween<double>(begin: 1.0, end: 1.4).animate(pulseAnim),
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.15),
              ),
            ),
          ),
        ),
        // Inner icon circle
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.10),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.25),
              width: 1.5,
            ),
          ),
          child: Icon(
            Icons.construction_rounded,
            color: AppColors.primary,
            size: 38,
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// Time Card
// =============================================================================

class _TimeCard extends StatelessWidget {
  final String value;
  final String label;

  /// When true, applies a subtle primary tint to distinguish the live unit.
  final bool isActive;

  const _TimeCard({
    required this.value,
    required this.label,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 56),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.primary.withValues(alpha: 0.10)
                : Colors.black.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive
                  ? AppColors.primary.withValues(alpha: 0.30)
                  : Colors.white.withValues(alpha: 0.07),
              width: 1.2,
            ),
          ),
          child: Center(
            child: Text(
              value,
              style: TextStyle(
                color: isActive ? AppColors.primary : Colors.white,
                fontSize: 24.rf,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
                height: 1,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: isActive
                ? AppColors.primary.withValues(alpha: 0.7)
                : Colors.white.withValues(alpha: 0.4),
            fontSize: 9.rf,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// Colon Divider
// =============================================================================

class _ColonDivider extends StatelessWidget {
  const _ColonDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6)
          .copyWith(bottom: 24),
      child: Text(
        ':',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.2),
          fontSize: 22.rf,
          fontWeight: FontWeight.w300,
          height: 1,
        ),
      ),
    );
  }
}

class SHorizontal extends StatelessWidget {
  final double width;
  const SHorizontal({super.key, required this.width});

  @override
  Widget build(BuildContext context) => SizedBox(width: width);
}