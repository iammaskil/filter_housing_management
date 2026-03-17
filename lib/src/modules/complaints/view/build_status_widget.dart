import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';

Text buildStatusWidget(String status) {
  if (status == 'Pending') {
    return Text(
      'Pending',
      style: AppTextStyles.estateInfoCardText.copyWith(
        fontSize: 10.rf,
        color: Colors.yellow.shade700,
      ),
    );
  } else if (status == "Close") {
    return Text(
      'Close',
      style: AppTextStyles.estateInfoCardText.copyWith(
        // fontSize: 9.rf,
        color: AppColors.error,
      ),
    );
  } else {
    return Text(
      'Open',
      style: AppTextStyles.estateInfoCardText.copyWith(
        // fontSize: 9.rf,
        color: AppColors.primary,
      ),
    );
  }
}
