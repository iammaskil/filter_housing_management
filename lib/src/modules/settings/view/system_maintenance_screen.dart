import 'dart:async';
import 'dart:ui';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class SystemMaintenanceScreen extends StatefulWidget {
  final DateTime? endTime;
  final String? message;

  const SystemMaintenanceScreen({
    super.key,
    this.endTime,
    this.message,
  });

  @override
  State<SystemMaintenanceScreen> createState() => _SystemMaintenanceScreenState();
}

class _SystemMaintenanceScreenState extends State<SystemMaintenanceScreen> {
  late Timer _timer;
  Duration _timeRemaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _calculateTimeRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _calculateTimeRemaining();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _calculateTimeRemaining() {
    if (widget.endTime == null) {
      setState(() {
        _timeRemaining = Duration.zero;
      });
      return;
    }
    final now = DateTime.now();
    final difference = widget.endTime!.difference(now);
    setState(() {
      _timeRemaining = difference.isNegative ? Duration.zero : difference;
    });
  }

  String _formatNumber(int number) {
    return number.toString().padLeft(2, '0');
  }

  @override
  Widget build(BuildContext context) {
    final days = _timeRemaining.inDays;
    final hours = _timeRemaining.inHours % 24;
    final minutes = _timeRemaining.inMinutes % 60;
    final seconds = _timeRemaining.inSeconds % 60;

    final formattedEndTime = widget.endTime != null
        ? DateFormat('MMM dd, yyyy - hh:mm a').format(widget.endTime!)
        : 'TBD';

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.navy,
                AppColors.navyMid,
                const Color(0xFF0F2C2C), // Deep dark teal/green
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 6.w),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      padding: EdgeInsets.all(6.w),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.12),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Construction Icon Widget
                          Container(
                            padding: EdgeInsets.all(4.w),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.12),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primary.withOpacity(0.3),
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              Icons.construction_rounded,
                              color: AppColors.primary,
                              size: 40.rf,
                            ),
                          ),
                          3.h.sH(),
                          // Title
                          Text(
                            'System Maintenance',
                            style: AppTextStyles.appBarTitle.copyWith(
                              color: Colors.white,
                              fontSize: 22.rf,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          1.5.h.sH(),
                          // Subtitle/Message Notice
                          Text(
                            widget.message ?? 'Filter app is currently undergoing scheduled maintenance to improve system stability and experience.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.75),
                              fontSize: 13.rf,
                              height: 1.5,
                            ),
                          ),
                          4.h.sH(),
                          // Timer Header
                          Text(
                            'ESTIMATED RESTORATION COUNTDOWN',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 10.rf,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                          2.5.h.sH(),
                          // Countdown Grid Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildTimeCard(days, 'Days'),
                              _buildDivider(),
                              _buildTimeCard(hours, 'Hours'),
                              _buildDivider(),
                              _buildTimeCard(minutes, 'Mins'),
                              _buildDivider(),
                              _buildTimeCard(seconds, 'Secs'),
                            ],
                          ),
                          4.h.sH(),
                          // Footer/Date
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.04),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.06),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.access_time_rounded,
                                  color: Colors.white.withOpacity(0.6),
                                  size: 16.rf,
                                ),
                                SizedBox(width: 2.w),
                                Text(
                                  'Estimated End: $formattedEndTime',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.8),
                                    fontSize: 12.rf,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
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
    );
  }

  Widget _buildTimeCard(int value, String label) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.5.h),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.25),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(0.08),
            ),
          ),
          constraints: BoxConstraints(minWidth: 15.w),
          child: Center(
            child: Text(
              _formatNumber(value),
              style: TextStyle(
                color: Colors.white,
                fontSize: 22.rf,
                fontWeight: FontWeight.bold,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        SizedBox(height: 1.h),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: Colors.white.withOpacity(0.5),
            fontSize: 9.rf,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 2.w).copyWith(bottom: 2.5.h),
      child: Text(
        ':',
        style: TextStyle(
          color: Colors.white.withOpacity(0.3),
          fontSize: 22.rf,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class SHorizontal extends StatelessWidget {
  final double width;
  const SHorizontal({super.key, required this.width});
  @override
  Widget build(BuildContext context) {
    return SizedBox(width: width);
  }
}
