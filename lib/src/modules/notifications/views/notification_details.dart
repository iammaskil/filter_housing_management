import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class NotificationDetails extends StatelessWidget {
  final NotificationModel model;
  const NotificationDetails({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    final cfg = _notifConfig(model);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: const CustomAppBar(
        title: 'NOTIFICATION',
        subtitle: 'Alerts & Messages',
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
                // ── Hero card ─────────────────────────────────────────────────
                _HeroCard(model: model, cfg: cfg),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Message section ────────────────────────────────────
                      const _SectionHeader(label: 'Message', icon: Icons.message_rounded),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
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
                      const SizedBox(height: 24),

                      // ── Metadata section ───────────────────────────────────
                      const _SectionHeader(label: 'Details', icon: Icons.info_outline_rounded),
                      const SizedBox(height: 12),
                      _MetaCard(model: model, cfg: cfg),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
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
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cfg.accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cfg.accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cfg.accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: cfg.accent.withValues(alpha: 0.28)),
                ),
                child: Icon(cfg.icon, color: cfg.accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Type badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: cfg.accent.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: cfg.accent.withValues(alpha: 0.25)),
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
                    const SizedBox(height: 6),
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
          const SizedBox(height: 16),
          Divider(height: 1, color: cfg.accent.withValues(alpha: 0.15)),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.access_time_rounded,
                  size: 14, color: AppColors.textMuted),
              const SizedBox(width: 6),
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
          Divider(height: 1, color: AppColors.border, indent: 48),
          _MetaRow(
            icon: Icons.calendar_today_rounded,
            label: 'Received',
            value: model.createdDate.formatDateMMMDYYY(),
          ),
          Divider(height: 1, color: AppColors.border, indent: 48),
          _MetaRow(
            icon: Icons.timer_outlined,
            label: 'Time',
            value: model.createdDate.getTimeInAmAndPm(),
          ),
          if (model.source.isNotEmpty) ...[
            Divider(height: 1, color: AppColors.border, indent: 48),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 14, color: AppColors.textMuted),
          ),
          const SizedBox(width: 12),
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
        Icon(icon, size: 14, color: AppColors.textMuted),
        const SizedBox(width: 8),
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
  final primaryColor = AppColors.primary;

  switch (NotificationType.values.firstWhere(
    (e) => e.name == model.notificationType,
    orElse: () => NotificationType.notice,
  )) {
    case NotificationType.notice:
      return _NotifCfg(
          accent: primaryColor,
          icon: Icons.campaign_rounded,
          typeLabel: 'Notice');

    case NotificationType.admin:
      return _NotifCfg(
          accent: primaryColor,
          icon: Icons.admin_panel_settings_rounded,
          typeLabel: 'Admin Announcement');

    case NotificationType.feature:
      return _NotifCfg(
          accent: primaryColor,
          icon: Icons.new_releases_rounded,
          typeLabel: 'Feature Update');

    default:
      return _NotifCfg(
          accent: primaryColor,
          icon: Icons.notifications_rounded,
          typeLabel: 'Notice');
  }
}
