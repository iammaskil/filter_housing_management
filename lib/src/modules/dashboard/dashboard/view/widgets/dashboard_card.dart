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
  final Color? iconColor;
  final bool isEnabled;
  final double? height;
  final double? width;

  const DashboardCard({
    Key? key,
    required this.onPressed,
    required this.asset,
    required this.color,
    required this.title,
    required this.subTitle,
    this.iconColor,
    this.isEnabled = true,
    this.height,
    this.width,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isEnabled
          ? onPressed
          : () => showFeatureNotAvailable(context, title),
      child: AnimatedOpacity(
        opacity: isEnabled ? 1.0 : 0.55,
        duration: const Duration(milliseconds: 200),
        child: Container(
          constraints: BoxConstraints(minHeight: 15.h),
          width: double.infinity,
          decoration: BoxDecoration(
            color: isEnabled ? color : color.withOpacity(0.5),
            borderRadius: BorderRadius.circular(20),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                // Decorative orb — bottom right
                Positioned(
                  bottom: -3.w,
                  right: -3.w,
                  child: Container(
                    width: 18.w,
                    height: 18.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.10),
                    ),
                  ),
                ),

                // Content
                Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: 3.8.w, vertical: 2.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon container
                      Container(
                        padding: EdgeInsets.all(2.8.w),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.22),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: SvgPicture.asset(
                          asset,
                          width: width ?? 20,
                          height: height ?? 18,
                          colorFilter: ColorFilter.mode(
                            isEnabled
                                ? (iconColor ?? Colors.white)
                                : Colors.white.withOpacity(0.5),
                            BlendMode.srcIn,
                          ),
                        ),
                      ),

                      SizedBox(height: 1.4.h),

                      Text(
                        title,
                        style: AppTextStyles.cardTitle.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5.sp,
                          color: Colors.white,
                          letterSpacing: 0.1,
                        ),
                      ),

                      SizedBox(height: 0.4.h),

                      Flexible(
                        child: Text(
                          subTitle,
                          style: AppTextStyles.hintText.copyWith(
                            fontWeight: FontWeight.w500,
                            fontSize: 12.sp,
                            color: Colors.white.withOpacity(0.7),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Disabled overlay
                if (!isEnabled)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.25),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Unavailable',
                            style: AppTextStyles.cardTitle.copyWith(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
