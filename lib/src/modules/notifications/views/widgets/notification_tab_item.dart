import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';

class NotificationTabItem extends StatelessWidget {
  final String title;
  final VoidCallback onPressed;
  final bool active;

  const NotificationTabItem({
    super.key,
    required this.onPressed,
    required this.active,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 6),
          constraints: const BoxConstraints(minHeight: 36),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            title,
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 12.rf,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: !active ? Colors.grey.shade500 : null,
            ),
          ),
        ),
      ),
    );
  }
}
