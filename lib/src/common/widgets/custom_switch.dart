import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/cupertino.dart';

class CustomSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeColor;
  final Color? trackColor;

  const CustomSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.trackColor,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 0.85,
      child: CupertinoSwitch(
        value: value,
        activeTrackColor: activeColor ?? AppColors.primary,
        inactiveTrackColor: trackColor,
        onChanged: onChanged,
      ),
    );
  }
}
