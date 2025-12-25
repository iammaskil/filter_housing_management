// ignore_for_file: public_member_api_docs, sort_constructors_first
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

class InvitationTile extends ConsumerWidget {
  final InviteCode inviteCode;
  final Invite invite;
  const InvitationTile({
    super.key,
    required this.inviteCode,
    required this.invite,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: EdgeInsets.only(bottom: 1.h),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => EditOneTimeInvite(invite: invite),
            ),
          );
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
                  Text(
                    invite.guestName,
                    style: AppTextStyles.cardTitle
                    // .copyWith(fontSize: 12.sp),
                  ),
                  Visibility(
                    visible: invite.noteToGate.isNotEmpty,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        0.5.sH(),
                        Text(
                          invite.noteToGate,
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
                        '${invite.startDateTime.onlyMonthAndDay()} ${invite.startDateTime.getTimeInAmAndPm()}',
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
                        "${invite.endDateTime.onlyMonthAndDay()} ${invite.endDateTime.getTimeInAmAndPm()}",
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
                        invite.type == InviteType.oneTime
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
                        invite: invite,
                        inviteCode: inviteCode,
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
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    splashRadius: 30,
                    onPressed: () {
                      Share.share(
                        "${ref.read(userProvider).user.value!.name}, has invited you to ${ref.read(userProvider).user.value!.address} on ${invite.startDateTime.formatDateMMMDYYY()} between ${invite.startDateTime.getTimeInAmAndPm()} and ${invite.endDateTime.getTimeInAmAndPm()} and your invite code is ${inviteCode.code}.Learn more on\n"
                        "https://www.filterems.com",
                      );
                    },
                    icon: SvgPicture.asset(AppAssets.shareIcon),
                  ),
                ),
                Visibility(
                  visible: invite.type == InviteType.oneTime,
                  child: SizedBox(
                    width: 30,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      splashRadius: 30,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) =>
                                RecreateInvite(invite: invite),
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
