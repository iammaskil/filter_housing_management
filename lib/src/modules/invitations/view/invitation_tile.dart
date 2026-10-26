// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';

import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/edit_info_one_time.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/recreate_invite_screen.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_switch.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/widget/visitor_pass_card.dart';

class InvitationTile extends ConsumerStatefulWidget {
  final InviteCode inviteCode;
  final Invite invite;

  const InvitationTile({
    super.key,
    required this.inviteCode,
    required this.invite,
  });

  @override
  ConsumerState<InvitationTile> createState() => _InvitationTileState();
}

class _InvitationTileState extends ConsumerState<InvitationTile> {
  late Timer _expiryTimer;

  @override
  void initState() {
    super.initState();
    _expiryTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _expiryTimer.cancel();
    super.dispose();
  }

  // ── Status ──────────────────────────────────────────────────────────────────

  _TileStatus get _status {
    final now = DateTime.now();
    final isMultiple = widget.invite.type == InviteType.multiple;

    if (isMultiple &&
        widget.invite.guests != null &&
        widget.invite.guests!.isNotEmpty) {
      final guests = widget.invite.guests!;
      final anyInside =
          guests.any((g) => g.inTime != null && g.outTime == null);
      final allExited = guests.every((g) =>
          g.outTime != null ||
          (g.inTime == null && widget.invite.endDateTime.isBefore(now)));
      final hasExited = guests.any((g) => g.outTime != null);
      if (allExited && hasExited) return _TileStatus.exited;
      if (anyInside) return _TileStatus.inside;
    } else {
      if (widget.invite.outTime != null) return _TileStatus.exited;
      if (widget.invite.inTime != null) return _TileStatus.inside;
    }

    if (widget.invite.endDateTime.isBefore(now)) return _TileStatus.expired;
    if (widget.invite.startDateTime.isAfter(now)) return _TileStatus.upcoming;
    return _TileStatus.active;
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isOneTime = widget.invite.type == InviteType.oneTime;
    final isMultiple = !isOneTime;

    final status = _status;
    final cfg = _statusConfig(status);
    final isExpired = status == _TileStatus.expired;
    final now = DateTime.now();

    // ── One compact context line ─────────────────────────────────────────────
    final String contextLine;
    if (isMultiple) {
      final guests = widget.invite.guests ?? [];
      final inside =
          guests.where((g) => g.inTime != null && g.outTime == null).length;
      final exited = guests.where((g) => g.outTime != null).length;
      contextLine = '$inside inside · $exited/${guests.length} exited';
    } else if (widget.invite.inTime != null) {
      final inStr = widget.invite.inTime!.getTimeInAmAndPm();
      if (widget.invite.outTime != null) {
        final suffix = widget.invite.isForceExited ? ' ⚠' : '';
        contextLine =
            'In $inStr · Out ${widget.invite.outTime!.getTimeInAmAndPm()}$suffix';
      } else {
        contextLine = 'Inside since $inStr';
      }
    } else if (isExpired) {
      contextLine = 'Code expired';
    } else if (widget.invite.startDateTime.isAfter(now)) {
      final d = widget.invite.startDateTime.difference(now);
      contextLine = d.inDays > 0
          ? 'Starts in ${d.inDays}d'
          : d.inHours > 0
              ? 'Starts in ${d.inHours}h'
              : 'Starts in ${d.inMinutes}m';
    } else {
      final d = widget.invite.endDateTime.difference(now);
      contextLine = d.inDays > 0
          ? 'Expires in ${d.inDays}d'
          : d.inHours > 0
              ? 'Expires in ${d.inHours}h'
              : d.inMinutes > 0
                  ? 'Expires in ${d.inMinutes}m'
                  : 'Expiring soon';
    }

    return GestureDetector(
      // The entire tile tap now reveals the sleek management bottom sheet
      onTap: () => _showManageBottomSheet(context),
      child: Opacity(
        opacity: isExpired ? 0.6 : 1.0,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Main row ──────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
                child: Row(
                  children: [
                    // Left icon bubble
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: cfg.accentColor
                            .withValues(alpha: isExpired ? 0.08 : 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: cfg.accentColor
                              .withValues(alpha: isExpired ? 0.2 : 0.35),
                        ),
                      ),
                      child: Center(
                        child: SvgPicture.asset(
                          AppAssets.invitations,
                          width: 18,
                          height: 18,
                          colorFilter: ColorFilter.mode(
                            cfg.accentColor
                                .withValues(alpha: isExpired ? 0.6 : 1.0),
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Row 1: name + badge
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isMultiple
                                      ? 'Group · ${widget.invite.guests?.length ?? 0} guests'
                                      : widget.invite.guestName,
                                  style: AppTextStyles.titleRegular.copyWith(
                                    color: isExpired
                                        ? AppColors.textSecondary
                                        : AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: cfg.accentColor.withValues(
                                      alpha: isExpired ? 0.07 : 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  cfg.label,
                                  style: AppTextStyles.subtitleRegular.copyWith(
                                    fontSize: 9.5.rf,
                                    fontWeight: FontWeight.w700,
                                    color: cfg.accentColor.withValues(
                                        alpha: isExpired ? 0.6 : 1.0),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),

                          // Row 2: type · context
                          Text(
                            '${isOneTime ? 'One-time' : 'Multiple'}  ·  $contextLine',
                            style: AppTextStyles.subtitleRegular.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Bottom Sheet & Actions ──────────────────────────────────────────────────

  void _showManageBottomSheet(BuildContext context) {
    final now = DateTime.now();
    final isOneTime = widget.invite.type == InviteType.oneTime;
    final isMultiple = !isOneTime;

    final bool showActions = isMultiple
        ? (widget.invite.guests
                ?.any((g) => g.inTime != null && g.outTime == null) ??
            false)
        : (widget.invite.inTime != null && widget.invite.outTime == null);

    bool localAllowExit = widget.invite.allowExitScan;

    final bool isFullyDone = isMultiple
        ? ((widget.invite.guests?.isNotEmpty ?? false) &&
            (widget.invite.guests?.every((g) =>
                    g.outTime != null ||
                    (g.inTime == null &&
                        widget.invite.endDateTime.isBefore(now))) ??
                false))
        : (widget.invite.outTime != null ||
            (widget.invite.inTime == null &&
                widget.invite.endDateTime.isBefore(now)));

    // Check if the invite is locked from being edited
    final bool isLockedFromEdit = isMultiple
        ? ((widget.invite.guests?.any((g) => g.inTime != null) ?? false) ||
            widget.invite.endDateTime.isBefore(now))
        : (widget.invite.inTime != null ||
            widget.invite.endDateTime.isBefore(now));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // handle bar
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Manage Invite',
                      style: TextStyle(
                        fontSize: 15.rf,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isFullyDone) ...[
                          _ActionIconButton(
                            onTap: () {
                              final user = ref.read(userProvider).user.value;
                              if (user != null) {
                                showVisitorPassBottomSheet(
                                  context: context,
                                  invite: widget.invite,
                                  inviteCode: widget.inviteCode,
                                  userData: user,
                                );
                              }
                            },
                            child: SvgPicture.asset(AppAssets.shareIcon,
                                width: 16,
                                height: 16,
                                color: AppColors.teal),
                          ),
                          const SizedBox(width: 10),
                        ],
                        if (isOneTime && isFullyDone)
                          TextButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) =>
                                    RecreateInvite(invite: widget.invite),
                              ));
                            },
                            icon: SvgPicture.asset(AppAssets.reInvite,
                                width: 16,
                                height: 16,
                                color: AppColors.teal),
                            label: Text('Recreate',
                                style: TextStyle(
                                    fontSize: 11.5.rf,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.teal)),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              backgroundColor: AppColors.tealLight,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          )
                        else
                          TextButton.icon(
                            onPressed: isLockedFromEdit
                                ? null
                                : () {
                                    Navigator.pop(ctx);
                                    Navigator.of(context)
                                        .push(MaterialPageRoute(
                                      builder: (_) => EditOneTimeInvite(
                                          invite: widget.invite),
                                    ));
                                  },
                            icon: Icon(Icons.edit_rounded,
                                size: 16,
                                color: isLockedFromEdit
                                    ? Colors.grey
                                    : AppColors.teal),
                            label: Text('Edit',
                                style: TextStyle(
                                    fontSize: 11.5.rf,
                                    fontWeight: FontWeight.w700,
                                    color: isLockedFromEdit
                                        ? Colors.grey
                                        : AppColors.teal)),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              backgroundColor: isLockedFromEdit
                                  ? AppColors.bgBase
                                  : AppColors.tealLight,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                if (isLockedFromEdit && !(isOneTime && isFullyDone)) ...[
                  const SizedBox(height: 8),
                  Text(
                    widget.invite.inTime != null
                        ? 'Editing disabled: Guest has already arrived.'
                        : 'Editing disabled: Invite has expired.',
                    style: TextStyle(
                        fontSize: 10.5.rf, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
                  ),
                ],
                const SizedBox(height: 14),
                Container(height: 1, color: AppColors.border),
                const SizedBox(height: 14),

                if (showActions) ...[
                  StatefulBuilder(
                    builder: (BuildContext context, StateSetter setModalState) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.bgBase,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.tealLight,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.sensor_door_rounded,
                                  size: 18, color: AppColors.teal),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Gate Exit Permitted',
                                    style: TextStyle(
                                      fontSize: 12.5.rf,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    localAllowExit
                                        ? 'Guest can exit by scanning on gate'
                                        : 'Gate exit disabled',
                                    style: TextStyle(
                                      fontSize: 10.rf,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            CustomSwitch(
                              value: localAllowExit,
                              onChanged: (v) {
                                setModalState(() => localAllowExit = v);
                                ref
                                    .read(invitationControllerProvider.notifier)
                                    .updateAllowExitScan(
                                        widget.invite.inviteId, v);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],

                Text(
                  isMultiple ? 'ALL GUESTS' : 'GUEST',
                  style: TextStyle(
                    fontSize: 10.rf,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 12),

                if (isMultiple) ...[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: SingleChildScrollView(
                      child: Column(
                        children: (widget.invite.guests ?? [])
                            .map((g) => _buildGuestRow(ctx, g.name, g.inTime,
                                g.outTime, g.isForceExited, g.id))
                            .toList(),
                      ),
                    ),
                  ),
                ] else ...[
                  _buildGuestRow(
                      ctx,
                      widget.invite.guestName,
                      widget.invite.inTime,
                      widget.invite.outTime,
                      widget.invite.isForceExited,
                      null),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  ),
);
  }

  Widget _buildGuestRow(
      BuildContext modalContext,
      String name,
      DateTime? inTime,
      DateTime? outTime,
      bool isForceExited,
      String? guestId) {
    final bool isInside = inTime != null && outTime == null;
    final bool hasExited = outTime != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isInside
                  ? AppColors.statusSuccess.withValues(alpha: 0.1)
                  : hasExited
                      ? Colors.orange.withValues(alpha: 0.1)
                      : Colors.grey.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.person_rounded,
              size: 18,
              color: isInside
                  ? AppColors.statusSuccess
                  : hasExited
                      ? Colors.orange
                      : Colors.grey,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                      fontSize: 12.5.rf,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      isInside
                          ? 'Inside'
                          : hasExited
                              ? 'Exited'
                              : 'Not arrived',
                      style: TextStyle(
                        fontSize: 10.rf,
                        fontWeight: FontWeight.w500,
                        color: isInside
                            ? AppColors.statusSuccess
                            : hasExited
                                ? Colors.orange
                                : AppColors.textSecondary,
                      ),
                    ),
                    if (inTime != null) ...[
                      Text(' · IN ${inTime.getTimeInAmAndPm()}',
                          style: TextStyle(
                              fontSize: 10.rf,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary)),
                    ],
                    if (outTime != null) ...[
                      Text(' · OUT ${outTime.getTimeInAmAndPm()}',
                          style: TextStyle(
                              fontSize: 10.rf,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary)),
                    ],
                    if (isForceExited) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Text('⚠',
                            style: TextStyle(
                                fontSize: 7.rf, color: Colors.orange.shade700)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (isInside) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                Navigator.pop(modalContext); // close sheet before confirming
                _confirmForceExit(context, guestId: guestId, guestName: name);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Text('Force Exit',
                    style: TextStyle(
                        fontSize: 9.rf,
                        color: Colors.orange.shade700,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Force exit dialog ──────────────────────────────────────────────────────

  Future<void> _confirmForceExit(BuildContext context,
      {String? guestId, String? guestName}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => ManagerActionConfirmDialog(
        title: 'Force Exit${guestName != null ? ' – $guestName' : ''}',
        subtitle: 'Access Management',
        description:
            'This will mark the guest as exited immediately without a gate scan. '
            'The exit will be flagged as "\u26a0 Resident" in all logs for security.',
        confirmText: 'Confirm',
        cancelText: 'Cancel',
        isDelete: false,
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref.read(invitationControllerProvider.notifier).forceExitGuest(
            context,
            widget.invite,
            guestId: guestId,
          );
    }
  }
}

// ── Status config ─────────────────────────────────────────────────────────────

enum _TileStatus { upcoming, active, inside, exited, expired }

class _StatusConfig {
  final Color accentColor;
  final String label;
  final IconData statusIcon;

  const _StatusConfig({
    required this.accentColor,
    required this.label,
    required this.statusIcon,
  });
}

_StatusConfig _statusConfig(_TileStatus status) {
  switch (status) {
    case _TileStatus.upcoming:
      return _StatusConfig(
        accentColor: AppColors.textSecondary,
        label: 'Upcoming',
        statusIcon: Icons.schedule_rounded,
      );
    case _TileStatus.active:
      return _StatusConfig(
        accentColor: AppColors.teal,
        label: 'Active',
        statusIcon: Icons.check_circle_outline_rounded,
      );
    case _TileStatus.inside:
      return _StatusConfig(
        accentColor: AppColors.statusSuccess,
        label: 'Inside',
        statusIcon: Icons.person_pin_rounded,
      );
    case _TileStatus.exited:
      return _StatusConfig(
        accentColor: AppColors.amber,
        label: 'Exited',
        statusIcon: Icons.logout_rounded,
      );
    case _TileStatus.expired:
      return _StatusConfig(
        accentColor: AppColors.textSecondary,
        label: 'Expired',
        statusIcon: Icons.block_rounded,
      );
  }
}

// ── Action icon button ────────────────────────────────────────────────────────

class _ActionIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  const _ActionIconButton({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.tealLight,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.teal.withValues(alpha: 0.3)),
        ),
        child: Center(child: child),
      ),
    );
  }
}
