import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class NotificationDetails extends StatelessWidget {
  final NotificationModel model;
  const NotificationDetails({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Go back', style: AppTextStyles.appBarTitle),
        centerTitle: false,
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 5.5.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () {
                print(DateTime.now());
                final time = DateTime.now();
                final newTime = DateFormat('dd-MM-yyyy ').format(time);
                print(newTime);
              },
              child: Text(
                '${model.createdDate.formatDateMMMDYYY()}  ${model.createdDate.getTimeInAmAndPm()}',
                style: AppTextStyles.hintText,
              ),
            ),
            1.sH(),
            Text(
              model.title,
              style: AppTextStyles.cardTitle.copyWith(
                  // fontSize: 13.sp
                  ),
            ),
            1.sH(),
            Expanded(
                child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Text(
                model.details,
                style: AppTextStyles.estateInfoCardText
                    .copyWith(fontWeight: FontWeight.w400),
              ),
            ))
          ],
        ),
      ),
    );
  }
}
