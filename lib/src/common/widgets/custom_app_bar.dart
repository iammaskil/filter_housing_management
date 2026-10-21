import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/circle_button.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onBackPressed;
  final List<Widget>? action;

  final PreferredSizeWidget? bottom;
  final bool showBackButton;

  const CustomAppBar({
    super.key,
    required this.title,
    required this.subtitle,
    this.onBackPressed,
    this.action,
    this.bottom,
    this.showBackButton = true,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.bgBase,
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      leadingWidth: 54,
      leading: showBackButton
          ? Padding(
              padding: const EdgeInsets.only(left: 10),
              child: CircleBackButton(
                onTap: onBackPressed ?? () => Navigator.pop(context),
              ),
            )
          : null,
      automaticallyImplyLeading: false,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 10.5.rf,
              color: AppColors.textPrimary,
              letterSpacing: 2.5,
            ),
          ),
          if (subtitle.isNotEmpty)
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 8.5.rf,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w400,
                letterSpacing: 0.5,
              ),
            ),
        ],
      ),
      actions: action,
      bottom: bottom,
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0.0),
      );
}
