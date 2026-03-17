// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import '../../../common/model/meeting_model.dart';
import '../../../common/colors.dart';

// ── Design Tokens ──────────────────────────────────────────────────────────────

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
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero card ──────────────────────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(4.w),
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
                          size: 22.w, color: Colors.white.withOpacity(0.07)),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Date badge
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 3.w, vertical: 0.6.h),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.3)),
                          ),
                          child: Text(
                            model.startDate.formatDateExt().toUpperCase(),
                            style: TextStyle(
                                fontSize: 8.rf,
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1),
                          ),
                        ),
                        SizedBox(height: 1.5.h),

                        // Topic
                        Text(
                          model.topic,
                          style: TextStyle(
                            fontSize: 16.rf,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.2,
                            // letterSpacing: -0.3),
                          ),
                        ),
                        SizedBox(height: 2.h),

                        // Meta row
                        Row(
                          children: [
                            _MetaPill(
                                icon: Icons.access_time_rounded,
                                label: model.startTime),
                            SizedBox(width: 2.w),
                            _MetaPill(
                                icon: Icons.timelapse_rounded,
                                label: model.duration.timeConvert()),
                            SizedBox(width: 2.w),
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
            SizedBox(height: 3.h),
            // ── Summary section ────────────────────────────────────
            if (model.meetingSummary.isNotEmpty) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 5.w),
                child: Column(
                  children: [
                    SectionLabel(title: 'ABOUT THIS MEETING'),
                    SizedBox(height: 1.2.h),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(4.w),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                        //
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // SectionLabel(title: 'ABOUT THIS MEETING'),
                          Text(
                            model.meetingSummary,
                            style: TextStyle(
                                fontSize: 11.5.rf,
                                color: AppColors.textSecondary,
                                height: 1.75,
                                fontWeight: FontWeight.w400),
                            maxLines: 5,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (model.meetingSummary.length > 100) ...[
                            SizedBox(height: 1.h),
                            GestureDetector(
                              onTap: () => _showFullSummary(
                                  context, model.meetingSummary),
                              child: Text(
                                'Read more',
                                style: TextStyle(
                                    fontSize: 11.rf,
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
              SizedBox(height: 2.h),
            ],

            // ── Quick actions ──────────────────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 5.w),
              child: Column(
                children: [
                  SectionLabel(title: 'QUICK ACTIONS'),
                  SizedBox(height: 1.2.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(4.w),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                      //
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ActionTile(
                          icon: Icons.share_rounded,
                          title: 'Share Meeting',
                          subtitle: 'Send details to others',
                          onTap: () => _shareMeeting(context, model),
                        ),
                        Divider(
                            height: 1.5.h * 2,
                            thickness: 1,
                            color: AppColors.border),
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
            SizedBox(height: 3.h),
          ],
        ),
      ),

      // ── Bottom CTA ─────────────────────────────────────────────────
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(5.w, 1.5.h, 5.w, 1.5.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: GestureDetector(
            onTap: () => _addToCalendar(context),
            child: Container(
              height: 6.5.h,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [AppColors.teal, AppColors.tealDark],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight),
                borderRadius: BorderRadius.circular(14),
                //
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.calendar_today_rounded,
                      color: Colors.white, size: 4.5.w),
                  SizedBox(width: 2.w),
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
    );
  }

  // ── Bottom sheets (logic unchanged) ────────────────────────────────

  void _showFullSummary(BuildContext context, String summary) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        height: 85.h,
        decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24))),
        child: Column(
          children: [
            Container(
              margin: EdgeInsets.only(top: 1.5.h, bottom: 1.h),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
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
                      width: 8.w,
                      height: 8.w,
                      decoration: BoxDecoration(
                          color: AppColors.bgBase,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border)),
                      child: Icon(Icons.close_rounded,
                          size: 4.w, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: AppColors.border),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(5.w),
                child: Text(summary,
                    style: TextStyle(
                        fontSize: 11.5.rf,
                        height: 1.8,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w400)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _shareMeeting(BuildContext context, Meeting meeting) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('Sharing meeting details…'),
      backgroundColor: AppColors.teal,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: EdgeInsets.all(4.w),
    ));
  }

  void _addToCalendar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('Added to calendar'),
      backgroundColor: const Color(0xFF059669),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: EdgeInsets.all(4.w),
    ));
  }

  void _setReminder(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('Reminder set for 15 minutes before'),
      backgroundColor: const Color(0xFFF59E0B),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: EdgeInsets.all(4.w),
    ));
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
      padding: EdgeInsets.symmetric(horizontal: 2.5.w, vertical: 0.5.h),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 3.w, color: Colors.white),
          SizedBox(width: 1.w),
          Text(label,
              style: TextStyle(
                  fontSize: 9.rf,
                  color: Colors.white,
                  fontWeight: FontWeight.w600),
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
            width: 10.w,
            height: 10.w,
            decoration: BoxDecoration(
                color: const Color(0xFFEBFAF9), shape: BoxShape.circle),
            child: Icon(icon, color: const Color(0xFF2FB9B1), size: 4.5.w),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 12.rf,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0D1B2A))),
                SizedBox(height: 0.2.h),
                Text(subtitle,
                    style: TextStyle(
                        fontSize: 10.rf,
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w400)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded,
              size: 5.w, color: const Color(0xFFADB8C7)),
        ],
      ),
    );
  }
}
