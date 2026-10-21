import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';

class CustomHeroCard extends StatelessWidget {
  final List<Color>? gradientColors;
  final IconData watermarkIcon;
  final IconData pillIcon;
  final String pillText;
  final String title;
  final String? value;
  final Widget? valueWidget;
  final Widget? bottomWidget;

  const CustomHeroCard({
    super.key,
    this.gradientColors,
    required this.watermarkIcon,
    required this.pillIcon,
    required this.pillText,
    required this.title,
    this.value,
    this.valueWidget,
    this.bottomWidget,
  }) : assert(value != null || valueWidget != null, 'Must provide either value or valueWidget');

  @override
  Widget build(BuildContext context) {
    final dark = Color.lerp(AppColors.primary, Colors.black, 0.32)!;
    final colors = gradientColors ?? [AppColors.primary, dark];

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -15,
            bottom: -10,
            child: Icon(
              watermarkIcon,
              size: 140,
              color: Colors.white.withValues(alpha: 0.1),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(pillIcon, color: Colors.white, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        pillText,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.rf,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 9.rf,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                if (valueWidget != null)
                  valueWidget!
                else if (value != null)
                  Text(
                    value!,
                    style: TextStyle(
                      fontSize: 22.rf,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5,
                      height: 1.2,
                    ),
                  ),
                if (bottomWidget != null) ...[
                  const SizedBox(height: 14),
                  bottomWidget!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
