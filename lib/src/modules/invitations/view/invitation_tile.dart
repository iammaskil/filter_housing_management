// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';

import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/edit_info_one_time.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/recreate_invite_screen.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sizer/sizer.dart';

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
          // margin: EdgeInsets.only(bottom: 1.2.h),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Main row ──────────────────────────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(2.5.w, 0.5.h, 3.w, 0.5.h),
                child: Row(
                  children: [
                    // Left icon bubble
                    Container(
                      width: 10.5.w,
                      height: 10.5.w,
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
                          width: 4.5.w,
                          height: 4.5.w,
                          colorFilter: ColorFilter.mode(
                            cfg.accentColor
                                .withValues(alpha: isExpired ? 0.6 : 1.0),
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 3.w),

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
                                  style: TextStyle(
                                    fontSize: 13.rf,
                                    fontWeight: FontWeight.w700,
                                    color: isExpired
                                        ? AppColors.textSecondary
                                        : AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              SizedBox(width: 2.w),
                              Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 2.2.w, vertical: 0.1.h),
                                decoration: BoxDecoration(
                                  color: cfg.accentColor
                                      .withValues(alpha: isExpired ? 0.07 : 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  cfg.label,
                                  style: TextStyle(
                                    fontSize: 8.rf,
                                    fontWeight: FontWeight.w700,
                                    color: cfg.accentColor
                                        .withValues(alpha: isExpired ? 0.6 : 1.0),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 0.35.h),

                          // Row 2: type · context
                          Text(
                            '${isOneTime ? 'One-time' : 'Multiple'}  ·  $contextLine',
                            style: TextStyle(
                              fontSize: 9.rf,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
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
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(5.w, 1.5.h, 5.w, 4.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // handle bar
                Center(
                  child: Container(
                    width: 10.w,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                SizedBox(height: 3.h),

                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Manage Invite',
                      style: TextStyle(
                        fontSize: 16.rf,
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
                              Share.share(
                                "${ref.read(userProvider).user.value!.name}, has invited you to ${ref.read(userProvider).user.value!.address} on ${widget.invite.startDateTime.formatDateMMMDYYY()} between ${widget.invite.startDateTime.getTimeInAmAndPm()} and ${widget.invite.endDateTime.getTimeInAmAndPm()} and your invite code is ${widget.inviteCode.code}. Learn more on\nhttps://www.filterems.com",
                              );
                            },
                            child: SvgPicture.asset(AppAssets.shareIcon,
                                width: 3.5.w,
                                height: 3.5.w,
                                color: AppColors.teal),
                          ),
                          SizedBox(width: 3.w),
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
                                width: 3.5.w,
                                height: 3.5.w,
                                color: AppColors.teal),
                            label: Text('Recreate',
                                style: TextStyle(
                                    fontSize: 11.rf,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.teal)),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 3.w, vertical: 1.h),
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
                                size: 4.w,
                                color: isLockedFromEdit
                                    ? Colors.grey
                                    : AppColors.teal),
                            label: Text('Edit',
                                style: TextStyle(
                                    fontSize: 11.rf,
                                    fontWeight: FontWeight.w700,
                                    color: isLockedFromEdit
                                        ? Colors.grey
                                        : AppColors.teal)),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 3.w, vertical: 1.h),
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
                  SizedBox(height: 1.h),
                  Text(
                    widget.invite.inTime != null
                        ? 'Editing disabled: Guest has already arrived.'
                        : 'Editing disabled: Invite has expired.',
                    style: TextStyle(
                        fontSize: 9.rf, color: AppColors.textSecondary),
                  ),
                ],
                SizedBox(height: 2.h),
                Container(height: 1, color: AppColors.border),
                SizedBox(height: 2.h),

                if (showActions) ...[
                  StatefulBuilder(
                    builder: (BuildContext context, StateSetter setModalState) {
                      return Container(
                        margin: EdgeInsets.only(bottom: 2.5.h),
                        padding: EdgeInsets.symmetric(
                            horizontal: 4.w, vertical: 1.5.h),
                        decoration: BoxDecoration(
                          color: AppColors.bgBase,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(2.w),
                              decoration: BoxDecoration(
                                color: AppColors.tealLight,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.sensor_door_rounded,
                                  size: 4.5.w, color: AppColors.teal),
                            ),
                            SizedBox(width: 3.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Gate Exit Permitted',
                                    style: TextStyle(
                                      fontSize: 11.5.rf,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 0.3.h),
                                  Text(
                                    localAllowExit
                                        ? 'Guest can exit by scanning on gate'
                                        : 'Gate exit disabled',
                                    style: TextStyle(
                                      fontSize: 9.rf,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Transform.scale(
                              scale: 0.8,
                              child: Switch(
                                value: localAllowExit,
                                activeThumbColor: AppColors.teal,
                                onChanged: (v) {
                                  setModalState(() => localAllowExit = v);
                                  ref
                                      .read(
                                          invitationControllerProvider.notifier)
                                      .updateAllowExitScan(
                                          widget.invite.inviteId, v);
                                },
                              ),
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
                    fontSize: 9.rf,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 1.5.h),

                if (isMultiple) ...[
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: 40.h),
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
      margin: EdgeInsets.only(bottom: 1.5.h),
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.8.h),
      decoration: BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(2.w),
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
              size: 4.5.w,
              color: isInside
                  ? AppColors.statusSuccess
                  : hasExited
                      ? Colors.orange
                      : Colors.grey,
            ),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                      fontSize: 11.5.rf,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 0.3.h),
                Row(
                  children: [
                    Text(
                      isInside
                          ? 'Inside'
                          : hasExited
                              ? 'Exited'
                              : 'Not arrived',
                      style: TextStyle(
                        fontSize: 9.rf,
                        fontWeight: FontWeight.w600,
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
                              fontSize: 8.5.rf,
                              color: AppColors.textSecondary)),
                    ],
                    if (outTime != null) ...[
                      Text(' · OUT ${outTime.getTimeInAmAndPm()}',
                          style: TextStyle(
                              fontSize: 8.5.rf,
                              color: AppColors.textSecondary)),
                    ],
                    if (isForceExited) ...[
                      SizedBox(width: 1.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 1.2.w, vertical: 0.1.h),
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
            SizedBox(width: 2.w),
            GestureDetector(
              onTap: () {
                Navigator.pop(modalContext); // close sheet before confirming
                _confirmForceExit(context, guestId: guestId, guestName: name);
              },
              child: Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 2.5.w, vertical: 0.8.h),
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
        width: 8.w,
        height: 8.w,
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
