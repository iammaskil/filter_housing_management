import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:go_router/go_router.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class NotificationDetails extends StatelessWidget {
  final NotificationModel model;
  const NotificationDetails({super.key, required this.model});

  bool get _isAccessCardNotification {
    final title = model.title.toLowerCase();
    final details = model.details.toLowerCase();
    final type = model.notificationType.toLowerCase();
    return title.contains('access card') ||
        details.contains('access card') ||
        type.contains('card') ||
        type.contains('access');
  }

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
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom,
            ),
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
                          style: AppTextStyles.subtitleRegular.copyWith(height: 1.75),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // ── Metadata section ───────────────────────────────────
                      const _SectionHeader(label: 'Details', icon: Icons.info_outline_rounded),
                      const SizedBox(height: 12),
                      _MetaCard(model: model, cfg: cfg),
                      const SizedBox(height: 20),

                      // ── Access Cards CTA ───────────────────────────────────
                      if (_isAccessCardNotification) ...[
                        GestureDetector(
                          onTap: () {
                            context.push(AppRoutes.accessCards);
                          },
                          child: Container(
                            height: 50,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AppColors.teal, AppColors.tealDark],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.credit_card_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'View Access Cards',
                                  style: AppTextStyles.titleRegular
                                      .copyWith(color: Colors.white),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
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
                        style: AppTextStyles.titleRegular.copyWith(color: cfg.accent),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      model.title,
                      style: AppTextStyles.titleRegular.copyWith(height: 1.3),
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
                style: AppTextStyles.subtitleRegular,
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
              style: AppTextStyles.subtitleRegular),
          const Spacer(),
          Text(value,
              style: AppTextStyles.titleRegular),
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
          style: AppTextStyles.subtitleRegular.copyWith(letterSpacing: 0.8),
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
