import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/circle_button.dart';
import 'package:sizer/sizer.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onBackPressed;
  final List<Widget>? action;

  const CustomAppBar(
      {super.key,
      required this.title,
      required this.subtitle,
      this.onBackPressed,
      this.action});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.bgBase,
      centerTitle: true,
      leading: Padding(
        padding: EdgeInsets.only(left: 3.w),
        child: CircleBackButton(
          onTap: onBackPressed ?? () => Navigator.pop(context),
        ),
      ),
      automaticallyImplyLeading: false,
      title: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 10.5.rf,
              color: AppColors.textPrimary,
              letterSpacing: 2.5,
            ),
          ),
          Text(
            subtitle,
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
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
