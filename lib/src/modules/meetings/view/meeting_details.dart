// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import '../../../common/model/meeting_model.dart';
import '../../../common/colors.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:url_launcher/url_launcher.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class MeetingDetails extends StatelessWidget {
  final Meeting model;
  const MeetingDetails({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
        title: 'MEETINGS',
        subtitle: 'Details',
        onBackPressed: () => Navigator.pop(context),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Hero card ──────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.teal, AppColors.tealDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Stack(
                      children: [
                        // Watermark
                        Positioned(
                          right: -10,
                          bottom: -10,
                          child: Icon(Icons.groups_2_rounded,
                              size: 90, color: Colors.white.withValues(alpha: 0.07)),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Date badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.3)),
                              ),
                              child: Text(
                                model.startDate.formatDateExt().toUpperCase(),
                                style: TextStyle(
                                    fontSize: 9.5.rf,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Topic
                            Text(
                              model.topic,
                              style: TextStyle(
                                fontSize: 16.rf,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Meta row
                            Row(
                              children: [
                                _MetaPill(
                                    icon: Icons.access_time_rounded,
                                    label: model.startTime),
                                const SizedBox(width: 8),
                                _MetaPill(
                                    icon: Icons.timelapse_rounded,
                                    label: model.duration.timeConvert()),
                                const SizedBox(width: 8),
                                Flexible(
                                    child: _MetaPill(
                                        icon: Icons.location_on_rounded,
                                        label: model.venue)),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // ── Summary section ────────────────────────────────────
                if (model.meetingSummary.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        SectionLabel(title: 'ABOUT THIS MEETING'),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                model.meetingSummary,
                                style: TextStyle(
                                    fontSize: 11.5.rf,
                                    color: AppColors.textSecondary,
                                    height: 1.75,
                                    fontWeight: FontWeight.w500),
                                maxLines: 5,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (model.meetingSummary.length > 100) ...[
                                const SizedBox(height: 8),
                                GestureDetector(
                                  onTap: () => _showFullSummary(
                                      context, model.meetingSummary),
                                  child: Text(
                                    'Read more',
                                    style: TextStyle(
                                        fontSize: 11.5.rf,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.teal,
                                        decoration: TextDecoration.underline,
                                        decorationColor: AppColors.teal),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── Quick actions ──────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      SectionLabel(title: 'QUICK ACTIONS'),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ActionTile(
                              icon: Icons.notifications_outlined,
                              title: 'Set Reminder',
                              subtitle: 'Get notified before meeting',
                              onTap: () => _setReminder(context),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),

      // ── Bottom CTA ─────────────────────────────────────────────────
      bottomNavigationBar: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: GestureDetector(
                onTap: () => _addToCalendar(context),
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [AppColors.teal, AppColors.tealDark],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Text('Add to Calendar',
                          style: TextStyle(
                              fontSize: 12.rf,
                              fontWeight: FontWeight.w800,
                              color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Bottom sheets (logic unchanged) ────────────────────────────────

  void _showFullSummary(BuildContext context, String summary) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Container(
            height: MediaQuery.sizeOf(context).height * 0.85,
            decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24))),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Meeting Details',
                          style: TextStyle(
                              fontSize: 14.rf,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                              color: AppColors.bgBase,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.border)),
                          child: Icon(Icons.close_rounded,
                              size: 16, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.border),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Text(summary,
                        style: TextStyle(
                            fontSize: 11.5.rf,
                            height: 1.8,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  DateTime? _getMeetingDateTime() {
    try {
      final date = DateTime.parse(model.startDate);
      int hour = 9;
      int minute = 0;
      final timeStr = model.startTime.trim();
      final isPm = timeStr.toUpperCase().contains('PM');
      final isAm = timeStr.toUpperCase().contains('AM');
      final digits = RegExp(r'(\d+):(\d+)').firstMatch(timeStr);
      if (digits != null) {
        hour = int.tryParse(digits.group(1) ?? '9') ?? 9;
        minute = int.tryParse(digits.group(2) ?? '0') ?? 0;
        if (isPm && hour < 12) hour += 12;
        if (isAm && hour == 12) hour = 0;
      }
      return DateTime(date.year, date.month, date.day, hour, minute);
    } catch (_) {
      return DateTime.tryParse(model.startDate);
    }
  }

  Duration _getMeetingDuration() {
    try {
      final d = model.duration.trim().toUpperCase();
      if (d.endsWith('HR')) {
        final h = int.tryParse(d.replaceAll('HR', '').trim()) ?? 1;
        return Duration(hours: h);
      } else if (d.endsWith('M')) {
        final m = int.tryParse(d.replaceAll('M', '').trim()) ?? 60;
        return Duration(minutes: m);
      }
    } catch (_) {}
    return const Duration(hours: 1);
  }

  Future<void> _addToCalendar(BuildContext context) async {
    try {
      final start = _getMeetingDateTime() ?? DateTime.now();
      final end = start.add(_getMeetingDuration());

      String formatCalDate(DateTime dt) {
        final u = dt.toUtc();
        return '${u.year.toString().padLeft(4, '0')}'
            '${u.month.toString().padLeft(2, '0')}'
            '${u.day.toString().padLeft(2, '0')}T'
            '${u.hour.toString().padLeft(2, '0')}'
            '${u.minute.toString().padLeft(2, '0')}'
            '${u.second.toString().padLeft(2, '0')}Z';
      }

      final startStr = formatCalDate(start);
      final endStr = formatCalDate(end);

      final uri = Uri.parse(
        'https://calendar.google.com/calendar/render?action=TEMPLATE'
        '&text=${Uri.encodeComponent(model.topic)}'
        '&dates=$startStr/$endStr'
        '&details=${Uri.encodeComponent(model.meetingSummary.isNotEmpty ? model.meetingSummary : model.topic)}'
        '&location=${Uri.encodeComponent(model.venue)}',
      );

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          showErrorSnack(context: context, errorMessage: 'Could not open calendar');
        }
      }
    } catch (e) {
      if (context.mounted) {
        showErrorSnack(context: context, errorMessage: 'Could not open calendar: $e');
      }
    }
  }

  void _setReminder(BuildContext context) {
    showInfoSnack(
      context: context,
      message: 'Reminder set for 15 minutes before',
    );
  }
}

// ── Sub-widgets ────────────────────────────────────────────────────────────────

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 9.5.rf,
                  color: Colors.white,
                  fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _ActionTile(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
                color: Color(0xFFEBFAF9), shape: BoxShape.circle),
            child: Icon(icon, color: const Color(0xFF2FB9B1), size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 12.5.rf,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0D1B2A))),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: TextStyle(
                        fontSize: 10.rf,
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              size: 20, color: Color(0xFFADB8C7)),
        ],
      ),
    );
  }
}
