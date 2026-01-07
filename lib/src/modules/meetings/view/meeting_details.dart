// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import '../../../common/model/meeting_model.dart';
import '../../../common/theme/text_style.dart';

class MeetingDetails extends StatelessWidget {
  final Meeting model;
  const MeetingDetails({
    super.key,
    required this.model,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Go back', style: AppTextStyles.appBarTitle),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 5.5.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScreenNote(text: 'Meeting information and agenda.'),
              Text(
                model.startDate.formatDateExt(),
                style: AppTextStyles.hintText,
              ),
              1.sH(),
              Center(
                child: Text(
                  model.topic,
                  style: AppTextStyles.cardTitle.copyWith(
                      // fontSize: 13.sp
                      ),
                  textAlign: TextAlign.center,
                ),
              ),
              5.sH(),
              MeetingDetailsText(
                title: 'Date',
                subTitle: model.startDate.formatDateExt(),
              ),
              1.sH(),
              MeetingDetailsText(
                title: 'Time',
                subTitle: model.startTime,
              ),
              1.sH(),
              MeetingDetailsText(
                title: 'Duration',
                subTitle: model.duration.timeConvert(),
              ),
              1.sH(),
              MeetingDetailsText(
                title: 'Venue',
                subTitle: model.venue,
              ),
              5.sH(),
              Visibility(
                visible: model.meetingSummary.isNotEmpty,
                child: Column(
                  children: [
                    Center(
                      child: Text(
                        'Meeting Summary',
                        style: AppTextStyles.cardTitle,
                      ),
                    ),
                    2.sH(),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        model.meetingSummary,
                        style: AppTextStyles.estateInfoCardText
                            .copyWith(fontWeight: FontWeight.w400),
                      ),
                    )
                  ],
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class MeetingDetailsText extends StatelessWidget {
  const MeetingDetailsText({
    super.key,
    required this.title,
    required this.subTitle,
  });

  final String title;
  final String subTitle;

  @override
  Widget build(BuildContext context) {
    return Text.rich(TextSpan(children: [
      TextSpan(
        text: '$title: ',
        style: AppTextStyles.cardTitle,
      ),
      TextSpan(
        text: subTitle,
        style: AppTextStyles.estateInfoCardText,
      )
    ]));
  }
}
