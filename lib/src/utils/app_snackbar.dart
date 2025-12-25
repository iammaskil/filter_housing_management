import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../common/colors.dart';
import '../common/theme/text_style.dart';

void showErrorSnack(
    {required BuildContext context, required String errorMessage}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: AppColors.error,
      content: Row(
        children: [
          Icon(
            CupertinoIcons.xmark_octagon,
            color: AppColors.white,
            size: 30,
          ),
          3.sW(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Error Occured',
                style: AppTextStyles.cardTitle.copyWith(color: AppColors.white),
              ),
              Text(
                errorMessage,
                style: AppTextStyles.estateInfoCardText
                    .copyWith(color: Colors.white),
              )
            ],
          ),
        ],
      ),
    ),
  );
}
