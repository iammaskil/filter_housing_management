// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';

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
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/edit_info_one_time.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/invite_expired_widget.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';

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

    _expiryTimer =
        Timer.periodic(const Duration(milliseconds: 1), (Timer timer) {
      isExpired = widget.invite.endDateTime.isBefore(DateTime.now()) ||
          (widget.inviteCode.inviteId.isNotEmpty &&
              !widget.inviteCode.stillValid);

      // check if mounted before calling setState
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 2.h),
      child: InkWell(
        onTap: () {
          //  check if invite is expired
          if (!isExpired) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => EditOneTimeInvite(invite: widget.invite),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'This invite has expired and cannot be edited.',
                  style: AppTextStyles.hintText.copyWith(
                    color: Colors.white,
                  ),
                ),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 45,
              width: 45,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary,
                ),
              ),
              child: SvgPicture.asset(
                AppAssets.addEstate,
                // ignore: deprecated_member_use
                color: AppColors.primary,
              ),
            ),
            3.sW(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.invite.guestName, style: AppTextStyles.cardTitle
                      // .copyWith(fontSize: 12.sp),
                      ),
                  Visibility(
                    visible: widget.invite.noteToGate.isNotEmpty,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        0.5.sH(),
                        Text(
                          widget.invite.noteToGate,
                          maxLines: 1,
                          style: AppTextStyles.cardTitle.copyWith(
                            // fontSize: 10.sp,
                            color: AppColors.greyText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  0.5.sH(),
                  Wrap(
                    spacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.start,
                    children: [
                      Text(
                        '${widget.invite.startDateTime.onlyMonthAndDay()} ${widget.invite.startDateTime.getTimeInAmAndPm()}',
                        style: AppTextStyles.estateInfoCardText.copyWith(
                          color: AppColors.textColor,
                          // fontSize: 8.5.sp,
                        ),
                      ),
                      Container(
                        height: 1,
                        width: 10,
                        color: Colors.grey,
                      ),
                      Text(
                        "${widget.invite.endDateTime.onlyMonthAndDay()} ${widget.invite.endDateTime.getTimeInAmAndPm()}",
                        style: AppTextStyles.estateInfoCardText.copyWith(
                          color: AppColors.error,
                          // fontSize: 8.5.sp,
                        ),
                      ),
                      1.sW(),
                    ],
                  ),
                  0.5.sH(),
                  Row(
                    children: [
                      Text(
                        widget.invite.type == InviteType.oneTime
                            ? 'One time'
                            : 'Multiple',
                        style: AppTextStyles.cardTitle.copyWith(
                            // fontSize: 10.sp,
                            ),
                      ),
                      3.sW(),
                      Container(
                        height: 5,
                        width: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.grey.shade400,
                        ),
                      ),
                      3.sW(),
                      InviteExpiredWidget(
                        invite: widget.invite,
                        inviteCode: widget.inviteCode,
                      )
                    ],
                  )
                ],
              ),
            ),
            Row(
              children: [
                SizedBox(
                  width: 40,
                  child: isExpired
                      ? null
                      : IconButton(
                          padding: EdgeInsets.zero,
                          splashRadius: 30,
                          onPressed: () {
                            Share.share(
                              "${ref.read(userProvider).user.value!.name}, has invited you to ${ref.read(userProvider).user.value!.address} on ${widget.invite.startDateTime.formatDateMMMDYYY()} between ${widget.invite.startDateTime.getTimeInAmAndPm()} and ${widget.invite.endDateTime.getTimeInAmAndPm()} and your invite code is ${widget.inviteCode.code}.Learn more on\n"
                              "https://www.filterems.com",
                            );
                          },
                          icon: SvgPicture.asset(AppAssets.shareIcon),
                        ),
                ),
                Visibility(
                  visible:
                      widget.invite.type == InviteType.oneTime && !isExpired,
                  child: SizedBox(
                    width: 30,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      splashRadius: 30,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) =>
                                RecreateInvite(invite: widget.invite),
                          ),
                        );
                      },
                      icon: SvgPicture.asset(AppAssets.reInvite),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
