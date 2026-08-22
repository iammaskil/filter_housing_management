import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

Text buildStatusWidget(String status) {
  if (status == 'Pending') {
    return Text(
      'Pending',
      style: AppTextStyles.estateInfoCardText.copyWith(
        fontSize: 12.5.sp,
        fontWeight: FontWeight.w800,
        color: Colors.yellow.shade700,
      ),
    );
  } else if (status == "Close" ||
      status == "Closed" ||
      status == "Completed" ||
      status == "Cancelled") {
    return Text(
      'Closed',
      style: AppTextStyles.estateInfoCardText.copyWith(
        fontSize: 12.5.sp,
        fontWeight: FontWeight.w800,
        color: AppColors.error,
      ),
    );
  } else if (status == 'Unread') {
    return Text(
      'Unread',
      style: AppTextStyles.estateInfoCardText.copyWith(
        fontSize: 12.5.sp,
        fontWeight: FontWeight.w800,
        color: AppColors.greyText,
      ),
    );
  } else {
    return Text(
      'Open',
      style: AppTextStyles.estateInfoCardText.copyWith(
        fontSize: 12.5.sp,
        fontWeight: FontWeight.w800,
        color: AppColors.primary,
      ),
    );
  }
}
