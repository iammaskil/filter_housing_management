import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class NotificationDetails extends StatelessWidget {
  final NotificationModel model;
  const NotificationDetails({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    final cfg = _notifConfig(model);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: _buildAppBar(context, cfg),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero card ─────────────────────────────────────────────────────
            _HeroCard(model: model, cfg: cfg),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.5.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Message section ────────────────────────────────────────
                  _SectionHeader(label: 'Message', icon: Icons.message_rounded),
                  SizedBox(height: 1.5.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(4.w),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      model.details,
                      style: TextStyle(
                        fontSize: 12.5.rf,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w400,
                        height: 1.75,
                      ),
                    ),
                  ),
                  SizedBox(height: 3.h),

                  // ── Metadata section ───────────────────────────────────────
                  _SectionHeader(label: 'Details', icon: Icons.info_outline_rounded),
                  SizedBox(height: 1.5.h),
                  _MetaCard(model: model, cfg: cfg),
                  SizedBox(height: 2.h),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, _NotifCfg cfg) {
    return AppBar(
      backgroundColor: AppColors.surface,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleSpacing: 0,
      leading: Padding(
        padding: EdgeInsets.only(left: 3.w),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 9.w,
            height: 9.w,
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(Icons.arrow_back_ios_new_rounded,
                color: AppColors.textPrimary, size: 4.w),
          ),
        ),
      ),
      title: Column(
        children: [
          Text('NOTIFICATION',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 10.rf,
                  color: AppColors.textPrimary,
                  letterSpacing: 2.5)),
          Text('Details',
              style: TextStyle(
                  fontSize: 8.rf,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.5)),
        ],
      ),
    );
  }
}

// ── Hero card ─────────────────────────────────────────────────────────────────

class _HeroCard extends StatelessWidget {
  final NotificationModel model;
  final _NotifCfg cfg;
  const _HeroCard({required this.model, required this.cfg});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 0),
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: cfg.accent.withOpacity(0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cfg.accent.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 12.w,
                height: 12.w,
                decoration: BoxDecoration(
                  color: cfg.accent.withOpacity(0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: cfg.accent.withOpacity(0.28)),
                ),
                child: Icon(cfg.icon, color: cfg.accent, size: 5.5.w),
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Type badge
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 2.w, vertical: 0.4.h),
                      decoration: BoxDecoration(
                        color: cfg.accent.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: cfg.accent.withOpacity(0.25)),
                      ),
                      child: Text(
                        cfg.typeLabel,
                        style: TextStyle(
                          fontSize: 8.5.rf,
                          fontWeight: FontWeight.w700,
                          color: cfg.accent,
                        ),
                      ),
                    ),
                    SizedBox(height: 0.6.h),
                    Text(
                      model.title,
                      style: TextStyle(
                        fontSize: 13.5.rf,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          Divider(height: 1, color: cfg.accent.withOpacity(0.15)),
          SizedBox(height: 1.2.h),
          Row(
            children: [
              Icon(Icons.access_time_rounded,
                  size: 3.5.w, color: AppColors.textMuted),
              SizedBox(width: 1.5.w),
              Text(
                '${model.createdDate.formatDateMMMDYYY()}  ·  ${model.createdDate.getTimeInAmAndPm()}',
                style: TextStyle(
                    fontSize: 10.rf,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Meta card ─────────────────────────────────────────────────────────────────

class _MetaCard extends StatelessWidget {
  final NotificationModel model;
  final _NotifCfg cfg;
  const _MetaCard({required this.model, required this.cfg});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _MetaRow(
            icon: Icons.category_rounded,
            label: 'Type',
            value: cfg.typeLabel,
            valueColor: cfg.accent,
          ),
          Divider(height: 1, color: AppColors.border, indent: 12.w),
          _MetaRow(
            icon: Icons.calendar_today_rounded,
            label: 'Received',
            value: model.createdDate.formatDateMMMDYYY(),
          ),
          Divider(height: 1, color: AppColors.border, indent: 12.w),
          _MetaRow(
            icon: Icons.timer_outlined,
            label: 'Time',
            value: model.createdDate.getTimeInAmAndPm(),
          ),
          if (model.source.isNotEmpty) ...[
            Divider(height: 1, color: AppColors.border, indent: 12.w),
            _MetaRow(
              icon: Icons.send_rounded,
              label: 'Source',
              value: model.source == 'admin' ? 'Admin' : 'Estate',
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  const _MetaRow(
      {required this.icon,
      required this.label,
      required this.value,
      this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.4.h),
      child: Row(
        children: [
          Container(
            width: 8.w,
            height: 8.w,
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 3.5.w, color: AppColors.textMuted),
          ),
          SizedBox(width: 3.w),
          Text(label,
              style: TextStyle(
                  fontSize: 11.rf,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500)),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  fontSize: 11.rf,
                  color: valueColor ?? AppColors.textPrimary,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final IconData icon;
  const _SectionHeader({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 3.5.w, color: AppColors.textMuted),
        SizedBox(width: 2.w),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 9.rf,
            fontWeight: FontWeight.w800,
            color: AppColors.textSecondary,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

// ── Config ────────────────────────────────────────────────────────────────────

class _NotifCfg {
  final Color accent;
  final IconData icon;
  final String typeLabel;
  const _NotifCfg(
      {required this.accent,
      required this.icon,
      required this.typeLabel});
}

_NotifCfg _notifConfig(NotificationModel model) {
  final titleLow = model.title.toLowerCase();
  final detailsLow = model.details.toLowerCase();

  switch (NotificationType.values.firstWhere(
    (e) => e.name == model.notificationType,
    orElse: () => NotificationType.invitation,
  )) {
    case NotificationType.invitation:
      if (titleLow.contains('exit request') ||
          detailsLow.contains('wants to leave') ||
          detailsLow.contains('open filter')) {
        return _NotifCfg(
            accent: AppColors.amber,
            icon: Icons.lock_clock_rounded,
            typeLabel: 'Exit Request');
      }
      if (titleLow.contains('exit') ||
          titleLow.contains('left') ||
          detailsLow.contains('has left') ||
          detailsLow.contains('departed')) {
        return _NotifCfg(
            accent: AppColors.amber,
            icon: Icons.logout_rounded,
            typeLabel: 'Guest Exited');
      }
      if (titleLow.contains('arriv') ||
          titleLow.contains('invitation notification') ||
          detailsLow.contains('has arrived') ||
          detailsLow.contains('granted access')) {
        return _NotifCfg(
            accent: AppColors.statusSuccess,
            icon: Icons.person_pin_rounded,
            typeLabel: 'Guest Arrived');
      }
      if (titleLow.contains('unit') || titleLow.contains('accepted')) {
        return _NotifCfg(
            accent: AppColors.teal,
            icon: Icons.home_rounded,
            typeLabel: 'Unit Access');
      }
      return _NotifCfg(
          accent: AppColors.purple,
          icon: Icons.mail_rounded,
          typeLabel: 'Invitation');

    case NotificationType.notice:
      return _NotifCfg(
          accent: AppColors.accent,
          icon: Icons.campaign_rounded,
          typeLabel: 'Notice');

    case NotificationType.complaint:
      return _NotifCfg(
          accent: const Color(0xFF34D719),
          icon: Icons.report_problem_rounded,
          typeLabel: 'Complaint');

    case NotificationType.meeting:
      return _NotifCfg(
          accent: AppColors.error,
          icon: Icons.groups_rounded,
          typeLabel: 'Meeting');

    case NotificationType.poll:
      return _NotifCfg(
          accent: Colors.blue.shade600,
          icon: Icons.how_to_vote_rounded,
          typeLabel: 'Poll');

    case NotificationType.admin:
      return _NotifCfg(
          accent: AppColors.teal,
          icon: Icons.admin_panel_settings_rounded,
          typeLabel: 'Admin');

    case NotificationType.feature:
      return _NotifCfg(
          accent: Colors.brown,
          icon: Icons.new_releases_rounded,
          typeLabel: 'Feature Update');

    case NotificationType.access:
      final isEntry = titleLow.contains('entry') ||
          detailsLow.contains('entered') ||
          detailsLow.contains('arrived') ||
          detailsLow.contains('opened') ||
          (!titleLow.contains('exit') && !detailsLow.contains('left'));
      return _NotifCfg(
          accent: isEntry ? AppColors.statusSuccess : AppColors.amber,
          icon: isEntry ? Icons.login_rounded : Icons.logout_rounded,
          typeLabel: isEntry ? 'Entry' : 'Exit');

    case NotificationType.paymentDue:
      return _NotifCfg(
          accent: Colors.orange,
          icon: Icons.payment_rounded,
          typeLabel: 'Payment Due');

    case NotificationType.graceStarted:
      return _NotifCfg(
          accent: Colors.orange,
          icon: Icons.hourglass_top_rounded,
          typeLabel: 'Grace Period');

    case NotificationType.restrictionApplied:
      return _NotifCfg(
          accent: AppColors.error,
          icon: Icons.block_rounded,
          typeLabel: 'Restricted');

    case NotificationType.duesChanged:
      return _NotifCfg(
          accent: AppColors.accent,
          icon: Icons.edit_note_rounded,
          typeLabel: 'Dues Changed');

    case NotificationType.newMandatoryBill:
      return _NotifCfg(
          accent: AppColors.error,
          icon: Icons.receipt_long_rounded,
          typeLabel: 'New Bill');
  }
}


// ── Screen ─────────────────────────────────────────────────────────────────────

// class NotificationDetails extends StatelessWidget {
//   final NotificationModel model;
//   const NotificationDetails({super.key, required this.model});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: AppColors.bgBase,
//       appBar: _buildAppBar(context),
//       body: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // ── Meta banner ───────────────────────────────────────
//           Container(
//             width: double.infinity,
//             color: AppColors.surface,
//             padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
//             child: Row(
//               children: [
//                 Container(
//                   width: 8.w,
//                   height: 8.w,
//                   decoration: BoxDecoration(
//                       color: AppColors.tealLight, shape: BoxShape.circle),
//                   child: Icon(Icons.access_time_rounded,
//                       size: 3.5.w, color: AppColors.teal),
//                 ),
//                 SizedBox(width: 2.5.w),
//                 Text(
//                   '${model.createdDate.formatDateMMMDYYY()}  ·  ${model.createdDate.getTimeInAmAndPm()}',
//                   style: TextStyle(
//                       fontSize: 10.rf,
//                       color: AppColors.textSecondary,
//                       fontWeight: FontWeight.w500),
//                 ),
//               ],
//             ),
//           ),
//           Divider(height: 1, thickness: 1, color: AppColors.border),

//           // ── Body ──────────────────────────────────────────────
//           Expanded(
//             child: SingleChildScrollView(
//               physics: const BouncingScrollPhysics(),
//               padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.5.h),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Sectional header
//                   SectionLabel(title: "Title"),
//                   SizedBox(height: 1.5.h),
//                   // Title
//                   Text(
//                     model.title,
//                     style: TextStyle(
//                       fontSize: 13.rf,
//                       fontWeight: FontWeight.w600,
//                       color: AppColors.textPrimary,
//                       height: 1.3,
//                       letterSpacing: -0.3,
//                     ),
//                   ),
//                   SizedBox(height: 5.h),

//                   SectionLabel(title: "Message"),
//                   SizedBox(height: 1.5.h),

//                   // Details body
//                   Text(
//                     model.details,
//                     style: TextStyle(
//                       fontSize: 12.rf,
//                       color: AppColors.textSecondary,
//                       fontWeight: FontWeight.w400,
//                       height: 1.7,
//                     ),
//                   ),
//                   SizedBox(height: 4.h),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   PreferredSizeWidget _buildAppBar(BuildContext context) {
//     return AppBar(
//       backgroundColor: AppColors.surface,

//       scrolledUnderElevation: 0,
//       centerTitle: true,
//       titleSpacing: 0,
//       leading: Padding(
//         padding: EdgeInsets.only(left: 3.w),
//         child: GestureDetector(
//           onTap: () => Navigator.pop(context),
//           child: Container(
//             width: 9.w,
//             height: 9.w,
//             decoration: BoxDecoration(
//               color: AppColors.bgBase,
//               shape: BoxShape.circle,
//               border: Border.all(color: AppColors.border),

//             ),
//             child: Icon(Icons.arrow_back_ios_new_rounded,
//                 color: AppColors.textPrimary, size: 4.w),
//           ),
//         ),
//       ),
//       title: Column(
//         children: [
//           Text('NOTIFICATION',
//               style: TextStyle(
//                   fontWeight: FontWeight.w800,
//                   fontSize: 10.rf,
//                   color: AppColors.textPrimary,
//                   letterSpacing: 2.5)),
//           Text('Details',
//               style: TextStyle(
//                   fontSize: 8.rf,
//                   color: AppColors.textSecondary,
//                   fontWeight: FontWeight.w400,
//                   letterSpacing: 0.5)),
//         ],
//       ),
//     );
//   }
// }
