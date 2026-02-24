import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:flutter/material.dart';

class MyUnitScreen extends StatelessWidget {
  const MyUnitScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My Unit', style: AppTextStyles.appBarTitle),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.home_work,
              size: 80,
              color: AppColors.primary.withOpacity(0.3),
            ),
            const SizedBox(height: 24),
            Text(
              'Coming Soon',
              style: AppTextStyles.headings.copyWith(
                color: AppColors.subTextColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Unit details will be available here',
              style: AppTextStyles.subHeadings,
            ),
          ],
        ),
      ),
    );
  }
}
