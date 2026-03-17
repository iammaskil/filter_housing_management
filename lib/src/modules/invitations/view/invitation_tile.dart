// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';

import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/recreate_invite_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sizer/sizer.dart';

import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/edit_info_one_time.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/invite_expired_widget.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';

// ── Widget ─────────────────────────────────────────────────────────────────────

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
  bool isExpired = false;
  late Timer _expiryTimer;

  @override
  void initState() {
    super.initState();
    _expiryTimer = Timer.periodic(const Duration(milliseconds: 1), (timer) {
      isExpired = widget.invite.endDateTime.isBefore(DateTime.now()) ||
          (widget.inviteCode.inviteId.isNotEmpty &&
              !widget.inviteCode.stillValid);
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _expiryTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isOneTime = widget.invite.type == InviteType.oneTime;

    return InkWell(
      onTap: () {
        if (!isExpired) {
          Navigator.of(context).push(
            MaterialPageRoute(
                builder: (_) => EditOneTimeInvite(invite: widget.invite)),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  const Text('This invite has expired and cannot be edited.'),
              backgroundColor: AppColors.statusError,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              margin: EdgeInsets.all(4.w),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Icon bubble ──────────────────────────────────────
          Container(
            width: 11.w,
            height: 11.w,
            decoration: BoxDecoration(
              color: isExpired ? AppColors.bgBase : AppColors.tealLight,
              shape: BoxShape.circle,
              border: Border.all(
                  color: isExpired ? AppColors.border : AppColors.teal.withOpacity(0.35)),
            ),
            child: Center(
              child: SvgPicture.asset(
                AppAssets.addEstate,
                width: 4.w,
                height: 4.w,
                color: isExpired ? AppColors.textMuted : AppColors.teal,
              ),
            ),
          ),
          SizedBox(width: 3.w),

          // ── Content ──────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Guest name + type badge

                Text(
                  widget.invite.guestName,
                  style: TextStyle(
                      fontSize: 12.5.rf,
                      fontWeight: FontWeight.w700,
                      color: isExpired ? AppColors.textMuted : AppColors.textPrimary),
                ),

                // Note to gate
                if (widget.invite.noteToGate.isNotEmpty) ...[
                  SizedBox(height: 1.2.h),
                  Text(
                    widget.invite.noteToGate,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 10.rf,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w400),
                  ),
                ],

                SizedBox(height: 1.h),

                // Date range row
                Row(
                  children: [
                    Icon(Icons.calendar_today_outlined,
                        size: 3.w, color: AppColors.textMuted),
                    SizedBox(width: 1.5.w),
                    Text(
                      '${widget.invite.startDateTime.onlyMonthAndDay()}  ${widget.invite.startDateTime.getTimeInAmAndPm()}',
                      style: TextStyle(
                          fontSize: 9.5.rf,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 1.5.w),
                      child: Icon(Icons.arrow_forward_rounded,
                          size: 4.w, color: AppColors.textMuted),
                    ),
                    Text(
                      '${widget.invite.endDateTime.onlyMonthAndDay()}  ${widget.invite.endDateTime.getTimeInAmAndPm()}',
                      style: TextStyle(
                          fontSize: 9.5.rf,
                          color:
                              isExpired ? AppColors.statusError : AppColors.textSecondary,
                          fontWeight: FontWeight.w500),
                    ),
                  ],
                ),

                SizedBox(height: 1.h),

                // Expiry status
                Row(
                  children: [
                    InviteExpiredWidget(
                        invite: widget.invite, inviteCode: widget.inviteCode),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 2.w, vertical: 0.3.h),
                      decoration: BoxDecoration(
                          // color:
                          //     isOneTime ? const Color(0xFFEFF4FF) : AppColors.tealLight,
                          // // borderRadius: BorderRadius.circular(20),
                          // border: Border.all(
                          //     color: isOneTime
                          //         ? const Color(0xFF2563EB).withOpacity(0.3)
                          //         : AppColors.teal.withOpacity(0.3)),
                          ),
                      child: Text(
                        isOneTime ? 'One time' : 'Multiple',
                        style: TextStyle(
                          fontSize: 8.5.rf,
                          fontWeight: FontWeight.w700,
                          color: isOneTime ? const Color(0xFF2563EB) : AppColors.teal,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(width: 1.w),

          // ── Action buttons ────────────────────────────────────
          Column(
            children: [
              // Share
              if (!isExpired)
                _ActionIconButton(
                  onTap: () {
                    Share.share(
                      "${ref.read(userProvider).user.value!.name}, has invited you to ${ref.read(userProvider).user.value!.address} on ${widget.invite.startDateTime.formatDateMMMDYYY()} between ${widget.invite.startDateTime.getTimeInAmAndPm()} and ${widget.invite.endDateTime.getTimeInAmAndPm()} and your invite code is ${widget.inviteCode.code}.Learn more on\n"
                      "https://www.filterems.com",
                    );
                  },
                  child: SvgPicture.asset(AppAssets.shareIcon,
                      width: 4.w, height: 4.w, color: AppColors.teal),
                ),

              // Re-invite
              if (isOneTime && !isExpired)
                _ActionIconButton(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => RecreateInvite(invite: widget.invite)),
                  ),
                  child: SvgPicture.asset(AppAssets.reInvite,
                      width: 4.w, height: 4.w, color: AppColors.teal),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Action icon button ─────────────────────────────────────────────────────────

class _ActionIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  const _ActionIconButton({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 8.5.w,
        height: 8.5.w,
        margin: EdgeInsets.only(bottom: 1.h),
        decoration: BoxDecoration(
          color: const Color(0xFFEBFAF9),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF2FB9B1).withOpacity(0.3)),
        ),
        child: Center(child: child),
      ),
    );
  }
}
