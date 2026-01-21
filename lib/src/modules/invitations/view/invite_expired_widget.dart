import 'dart:async';

import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:flutter/material.dart';

class InviteExpiredWidget extends StatefulWidget {
  final Invite invite;
  final InviteCode inviteCode;
  const InviteExpiredWidget(
      {super.key, required this.invite, required this.inviteCode});

  @override
  State<InviteExpiredWidget> createState() => _InviteExpiredWidgetState();
}

class _InviteExpiredWidgetState extends State<InviteExpiredWidget> {
  bool isExpired = false;
  // int count = 0;
  late Timer _expiryTimer;

  @override
  void initState() {
    super.initState();

    _expiryTimer =
        Timer.periodic(const Duration(milliseconds: 1), (Timer timer) {
      isExpired = widget.invite.endDateTime.isBefore(DateTime.now()) ||
          (widget.inviteCode.inviteId.isNotEmpty &&
              !widget.inviteCode.stillValid);

      setState(() {});
    });
  }

  @override
  void dispose() {
    _expiryTimer.cancel(); // Cancel the timer to release resources.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return isExpired
        ? Text('Expired',
            style: AppTextStyles.cardTitle
                .copyWith(
                  // fontSize: 10.sp, 
                  color: AppColors.error))
        : widget.inviteCode.stillValid
            ? widget.inviteCode.count > 1
                ? Text(widget.inviteCode.count.toString(),
                    style: AppTextStyles.cardTitle
                        .copyWith(
                          // fontSize: 10.sp,
                          color: AppColors.primary))
                : Text('Ongoing',
                    style: AppTextStyles.cardTitle
                        .copyWith(
                          // fontSize: 10.sp,
                          color: AppColors.primary))
            : Text('Expired',
                style: AppTextStyles.cardTitle
                    .copyWith(
                      // fontSize: 10.sp, 
                      color: AppColors.error));
  }
}
