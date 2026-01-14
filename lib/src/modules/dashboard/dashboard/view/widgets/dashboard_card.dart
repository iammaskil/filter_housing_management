import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:sizer/sizer.dart';

import '../../../../../common/theme/text_style.dart';

class DashboardCard extends StatelessWidget {
  final VoidCallback? onPressed;
  final String asset;
  final Color color;
  final String title;
  final String subTitle;
  const DashboardCard({
    super.key,
    required this.onPressed,
    required this.asset,
    required this.color,
    required this.title,
    required this.subTitle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 3.w),
          height: 19.h,
          width: double.infinity,
          color: color,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ClipOval(
                child: Container(
                  padding: const EdgeInsets.all(15),
                  color: Colors.white,
                  child: SvgPicture.asset(
                    asset,
                    width: 21,
                    height: 19,
                  ),
                ),
              ),
              2.sH(),
              Text(
                title,
                style: AppTextStyles.cardTitle.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5.rf,
                ),
              ),
              1.sH(),
              Flexible(
                child: Text(
                  subTitle,
                  style: AppTextStyles.hintText.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 10.5.rf ,
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
