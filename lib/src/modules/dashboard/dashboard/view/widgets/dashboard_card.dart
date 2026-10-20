import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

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
    super.key,
    required this.onPressed,
    required this.asset,
    required this.color,
    required this.title,
    required this.subTitle,
    this.iconColor,
    this.isEnabled = true,
    this.height,
    this.width,
  });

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
          constraints: const BoxConstraints(minHeight: 125),
          width: double.infinity,
          decoration: BoxDecoration(
            color: isEnabled ? color : color.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(20),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                // Decorative orb — bottom right
                Positioned(
                  bottom: -15,
                  right: -15,
                  child: Container(
                    width: 75,
                    height: 75,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                ),

                // Content
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon container
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: SvgPicture.asset(
                          asset,
                          width: width ?? 20,
                          height: height ?? 18,
                          colorFilter: ColorFilter.mode(
                            isEnabled
                                ? (iconColor ?? Colors.white)
                                : Colors.white.withValues(alpha: 0.5),
                            BlendMode.srcIn,
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.cardTitle.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.rf,
                          color: Colors.white,
                          letterSpacing: 0.1,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Flexible(
                        child: Text(
                          subTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.hintText.copyWith(
                            fontWeight: FontWeight.w500,
                            fontSize: 10.5.rf,
                            color: Colors.white.withValues(alpha: 0.7),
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
                        color: Colors.black.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Unavailable',
                            style: AppTextStyles.cardTitle.copyWith(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 10.rf,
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
