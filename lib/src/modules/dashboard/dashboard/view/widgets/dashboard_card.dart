import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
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
  final bool isEnabled;

  const DashboardCard({
    super.key,
    required this.onPressed,
    required this.asset,
    required this.color,
    required this.title,
    required this.subTitle,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isEnabled
          ? onPressed
          : () {
              showFeatureNotAvailable(context, title);
            },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
          height: 15.h,
          width: double.infinity,
          color: isEnabled ? color : color.withOpacity(0.4),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipOval(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      color: Colors.white,
                      child: SvgPicture.asset(
                        asset,
                        width: 20,
                        height: 18,
                        color: isEnabled ? null : Colors.grey,
                      ),
                    ),
                  ),
                  1.sH(),
                  Text(
                    title,
                    style: AppTextStyles.cardTitle.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5.rf,
                      color: isEnabled ? null : Colors.grey,
                    ),
                  ),
                  0.6.sH(),
                  Flexible(
                    child: Text(
                      subTitle,
                      style: AppTextStyles.hintText.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 10.5.rf,
                        color: isEnabled ? null : Colors.grey,
                      ),
                    ),
                  )
                ],
              ),
              if (!isEnabled)
                Positioned.fill(
                  child: Container(
                    color: Colors.white.withOpacity(0.15),
                    child: Center(
                      child: Text(
                        'Not Available',
                        style: AppTextStyles.cardTitle.copyWith(
                          color: Colors.black54,
                          fontSize: 11.rf,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
