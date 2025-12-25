// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/modules/invitations/state/invitation_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/duration_model.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';

import 'multiple_invite_screen.dart';

class EditOneTimeInvite extends ConsumerStatefulWidget {
  final Invite invite;
  const EditOneTimeInvite({
    super.key,
    required this.invite,
  });

  @override
  ConsumerState<EditOneTimeInvite> createState() => _EditOneTimeInviteState();
}

class _EditOneTimeInviteState extends ConsumerState<EditOneTimeInvite> {
  bool durationError = false;

  late bool showDurationWidget;
  late String duration;

  final durationList = [
    DurationModel(duration: '10M', selected: false),
    DurationModel(duration: '15M', selected: false),
    DurationModel(duration: '30M', selected: false),
    DurationModel(duration: '45M', selected: false),
    DurationModel(duration: '1HR', selected: false),
    DurationModel(duration: '75M', selected: false),
    DurationModel(duration: '90M', selected: false),
    DurationModel(duration: '105M', selected: false),
    DurationModel(duration: '2HR', selected: false),
    DurationModel(duration: '135M', selected: false),
    DurationModel(duration: '150M', selected: false),
    DurationModel(duration: '165M', selected: false),
    DurationModel(duration: '3HR', selected: false),
  ];
  final formkey = GlobalKey<FormState>();
  late DateTime startDateTime;
  late DateTime endDateTime;
  RangeValues values = const RangeValues(0, 10);
  RangeLabels labels = const RangeLabels('0', "10");
  RangeValues nopvalues = const  RangeValues(0, 1);
  RangeLabels noplabels = const RangeLabels('0', "10");

  late TextEditingController startDate;
  late TextEditingController endDate;
  late TextEditingController noteToGate;
  late TextEditingController startTime;
  late TextEditingController endTime;
  late TextEditingController guestName;

  late DateTime startTimeValue;
  late DateTime endTimeValue;

  @override
  void initState() {
    Invite invite = widget.invite;

    duration = invite.duration ?? '';

    showDurationWidget = invite.duration != null ? true : false;

    if (duration.isNotEmpty) {
      for (var element in durationList) {
        if (element.duration == duration) {
          element.selected = true;
        }
      }
    }

    startDateTime = invite.startDateTime;
    endDateTime = invite.endDateTime;

    startDate = TextEditingController(
        text: DateFormat('dd-MM-yyyy').format(invite.startDateTime));

    endDate = TextEditingController(
      text: DateFormat('dd-MM-yyyy').format(invite.endDateTime),
    );

    noteToGate = TextEditingController(text: invite.noteToGate);

    startTime =
        TextEditingController(text: invite.startDateTime.getTimeInAmAndPm());
    endTime =
        TextEditingController(text: invite.endDateTime.getTimeInAmAndPm());
    guestName = TextEditingController(text: invite.guestName);

    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final inviteNotifier = ref.read(invitationControllerProvider.notifier);
    final invite = ref.watch(invitationControllerProvider);

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: const Text('Edit invite'),
          ),
          body: Padding(
            padding: EdgeInsets.symmetric(horizontal: 5.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Form(
                      key: formkey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          2.sH(),
                          AppTextFormField(
                            title: 'Guest Name',
                            hint: 'Input Guest Name Here',
                            controller: guestName,
                            validator: (value) {
                              if (value!.isEmpty) {
                                return 'Guest name cannot be empty';
                              }
                              return null;
                            },
                          ),
                          2.sH(),
                          showDurationWidget
                              ? Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    2.sH(),
                                    Text(
                                      'Duration',
                                      style: AppTextStyles.estateInfoCardText,
                                    ),
                                    0.5.sH(),
                                    Container(
                                      padding: const EdgeInsets.all(5),
                                      height: 52,
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: AppColors.greyExtremeLight,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: AppColors.greyStroke,
                                        ),
                                      ),
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: Row(children: [
                                          ...List.generate(
                                            durationList.length,
                                            (index) => InkWell(
                                              onTap: () {
                                                for (var element
                                                    in durationList) {
                                                  element.selected = false;
                                                }
                                                durationList[index].selected =
                                                    true;
                                                duration = durationList[index]
                                                    .duration;
                                                setState(() {});
                                              },
                                              child: Container(
                                                height: double.infinity,
                                                width: 45,
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(5),
                                                  color: durationList[index]
                                                          .selected
                                                      ? AppColors.primary
                                                      : Colors.transparent,
                                                ),
                                                margin: const EdgeInsets.only(
                                                    right: 10),
                                                child: Center(
                                                  child: Text(
                                                    durationList[index]
                                                        .duration,
                                                    style: AppTextStyles
                                                        .estateInfoCardText
                                                        .copyWith(
                                                      color: durationList[index]
                                                              .selected
                                                          ? AppColors.white
                                                          : AppColors.greyText,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                        ]),
                                      ),
                                    ),
                                    0.5.sH(),
                                    Visibility(
                                      visible: durationError,
                                      child: Padding(
                                        padding:
                                            const EdgeInsets.only(left: 16),
                                        child: Text(
                                          'Select a duration',
                                          style: TextStyle(
                                              color: Colors.red.shade900,
                                              fontSize: 12),
                                        ),
                                      ),
                                    )
                                  ],
                                )
                              : Column(
                                  children: [
                                    2.sH(),
                                    Row(
                                      children: [
                                        Expanded(
                                            child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Start Date',
                                              style: AppTextStyles
                                                  .estateInfoCardText,
                                            ),
                                            0.5.sH(),
                                            InkWell(
                                              onTap: () async {
                                                DateTime? pickedDate =
                                                    await showDatePicker(
                                                  context: context,
                                                  initialDate: DateTime.now(),
                                                  firstDate: DateTime.now(),
                                                  lastDate: DateTime(
                                                      DateTime.now().year + 10),
                                                );

                                                if (pickedDate != null) {
                                                  String formattedDate =
                                                      DateFormat('dd-MM-yyyy')
                                                          .format(pickedDate);

                                                  startDateTime = pickedDate;
                                                  setState(() {
                                                    startDate.text =
                                                        formattedDate; //set foratted date to TextField value.
                                                  });

                                                  print(startDateTime);
                                                } else {
                                                  print("Date is not selected");
                                                }
                                              },
                                              child: TextFormField(
                                                  style: AppTextStyles
                                                      .subHeadings
                                                      .copyWith(
                                                    color: AppColors.textColor,
                                                  ),
                                                  controller: startDate,
                                                  decoration: InputDecoration(
                                                    suffixIcon: const Icon(
                                                        Icons.calendar_month),
                                                    enabled: false,
                                                    errorStyle: TextStyle(
                                                        color: Colors
                                                            .red.shade900),
                                                    errorMaxLines: 2,
                                                    filled: true,
                                                    enabledBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    errorBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    focusedErrorBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    disabledBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    focusedBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    contentPadding:
                                                        EdgeInsets.symmetric(
                                                      horizontal: 5.w,
                                                      vertical: 2.h,
                                                    ),
                                                    hintStyle:
                                                        AppTextStyles.hintText,
                                                    hintText: 'dd/mm/yy',
                                                  ),
                                                  validator: (val) {
                                                    if (val!.isEmpty) {
                                                      return 'Start date can not be empty';
                                                    }
                                                    return null;
                                                  }),
                                            ),
                                          ],
                                        )),
                                        5.sW(),
                                        Expanded(
                                            child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Start Time',
                                              style: AppTextStyles
                                                  .estateInfoCardText,
                                            ),
                                            0.5.sH(),
                                            InkWell(
                                              onTap: () async {
                                                TimeOfDay? pickedTime =
                                                    await showTimePicker(
                                                  initialTime: TimeOfDay.now(),
                                                  context:
                                                      context, //context of current state
                                                );

                                                if (pickedTime != null) {
                                                  print(pickedTime.format(
                                                      context)); //output 10:51 PM

                                                  setState(() {
                                                    startTime.text = pickedTime
                                                        .format(context);
                                                  });

                                                  startTimeValue =
                                                      pickedTime.applied();
                                                } else {
                                                  print("Time is not selected");
                                                }
                                              },
                                              child: TextFormField(
                                                  style: AppTextStyles
                                                      .subHeadings
                                                      .copyWith(
                                                          color: AppColors
                                                              .textColor),
                                                  controller: startTime,
                                                  decoration: InputDecoration(
                                                    suffixIcon: const Icon(
                                                        CupertinoIcons.clock),
                                                    enabled: false,
                                                    errorStyle: TextStyle(
                                                        color: Colors
                                                            .red.shade900),
                                                    errorMaxLines: 2,
                                                    filled: true,
                                                    enabledBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    errorBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    focusedErrorBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    disabledBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    focusedBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    contentPadding:
                                                        EdgeInsets.symmetric(
                                                      horizontal: 5.w,
                                                      vertical: 2.h,
                                                    ),
                                                    hintStyle:
                                                        AppTextStyles.hintText,
                                                    hintText: '00:00 am',
                                                  ),
                                                  validator: (val) {
                                                    if (val!.isEmpty) {
                                                      return 'Start time can not be empty';
                                                    }
                                                    return null;
                                                  }),
                                            ),
                                          ],
                                        )),
                                      ],
                                    ),
                                    0.5.sH(),
                                    Row(
                                      children: [
                                        Expanded(
                                            child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'End Date',
                                              style: AppTextStyles
                                                  .estateInfoCardText,
                                            ),
                                            0.5.sH(),
                                            InkWell(
                                              onTap: () async {
                                                DateTime? pickedDate =
                                                    await showDatePicker(
                                                  context: context,
                                                  initialDate: DateTime.now(),
                                                  firstDate: DateTime.now(),
                                                  lastDate: DateTime(
                                                      DateTime.now().year + 10),
                                                );

                                                if (pickedDate != null) {
                                                  String formattedDate =
                                                      DateFormat('dd-MM-yyyy')
                                                          .format(pickedDate);
                                                  endDateTime = pickedDate;
                                                  setState(() {
                                                    endDate.text =
                                                        formattedDate; //set foratted date to TextField value.
                                                  });

                                                  print(endDateTime);
                                                } else {
                                                  print("Date is not selected");
                                                }
                                              },
                                              child: TextFormField(
                                                  style: AppTextStyles
                                                      .subHeadings
                                                      .copyWith(
                                                    color: AppColors.textColor,
                                                  ),
                                                  controller: endDate,
                                                  decoration: InputDecoration(
                                                    suffixIcon: const Icon(
                                                        Icons.calendar_month),
                                                    enabled: false,
                                                    errorStyle: TextStyle(
                                                        color: Colors
                                                            .red.shade900),
                                                    errorMaxLines: 2,
                                                    filled: true,
                                                    enabledBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    errorBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    focusedErrorBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    disabledBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    focusedBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    contentPadding:
                                                        EdgeInsets.symmetric(
                                                      horizontal: 5.w,
                                                      vertical: 2.h,
                                                    ),
                                                    hintStyle:
                                                        AppTextStyles.hintText,
                                                    hintText: 'dd/mm/yy',
                                                  ),
                                                  validator: (val) {
                                                    if (val!.isEmpty) {
                                                      return 'Start date can not be empty';
                                                    }
                                                    return null;
                                                  }),
                                            ),
                                          ],
                                        )),
                                        5.sW(),
                                        Expanded(
                                            child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'End Time',
                                              style: AppTextStyles
                                                  .estateInfoCardText,
                                            ),
                                            0.5.sH(),
                                            InkWell(
                                              onTap: () async {
                                                TimeOfDay? pickedTime =
                                                    await showTimePicker(
                                                  initialTime: TimeOfDay.now(),
                                                  context:
                                                      context, //context of current state
                                                );

                                                if (pickedTime != null) {
                                                  print(pickedTime.format(
                                                      context)); //output 10:51 PM

                                                  setState(() {
                                                    endTime.text = pickedTime
                                                        .format(context);
                                                  });
                                                  endTimeValue =
                                                      pickedTime.applied();
                                                } else {
                                                  print("Time is not selected");
                                                }
                                              },
                                              child: TextFormField(
                                                  style: AppTextStyles
                                                      .subHeadings
                                                      .copyWith(
                                                          color: AppColors
                                                              .textColor),
                                                  controller: endTime,
                                                  decoration: InputDecoration(
                                                    suffixIcon: const Icon(
                                                        CupertinoIcons.clock),
                                                    enabled: false,
                                                    errorStyle: TextStyle(
                                                        color: Colors
                                                            .red.shade900),
                                                    errorMaxLines: 2,
                                                    filled: true,
                                                    enabledBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    errorBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    focusedErrorBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    disabledBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    focusedBorder:
                                                        OutlineInputBorder(
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .greyStroke,
                                                      ),
                                                    ),
                                                    contentPadding:
                                                        EdgeInsets.symmetric(
                                                      horizontal: 5.w,
                                                      vertical: 2.h,
                                                    ),
                                                    hintStyle:
                                                        AppTextStyles.hintText,
                                                    hintText: '00:00 am',
                                                  ),
                                                  validator: (val) {
                                                    if (val!.isEmpty) {
                                                      return 'Start time can not be empty';
                                                    }
                                                    return null;
                                                  }),
                                            ),
                                          ],
                                        )),
                                      ],
                                    ),
                                    0.5.sH()
                                  ],
                                ),
                          2.sH(),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              child: Text(
                                !showDurationWidget
                                    ? 'Set Time Only'
                                    : 'Custom Date',
                                style: AppTextStyles.buttonTextStyle.copyWith(
                                  // fontSize: 10.sp,
                                  color: AppColors.primary,
                                ),
                              ),
                              onPressed: () {
                                setState(() {
                                  if (showDurationWidget) {
                                    showDurationWidget = false;
                                    duration = '';
                                    durationError = false;
                                    for (var element in durationList) {
                                      element.selected = false;
                                    }
                                  } else {
                                    showDurationWidget = true;

                                    startDate.clear();
                                    startTime.clear();
                                    endTime.clear();
                                    endTime.clear();
                                  }
                                });
                              },
                            ),
                          ),
                          2.sH(),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: 'Number of Persons: ',
                                  style: AppTextStyles.estateInfoCardText,
                                ),
                                TextSpan(
                                  text:
                                      '${nopvalues.start.floor()} to ${nopvalues.end.floor()} persons expected',
                                  style:
                                      AppTextStyles.estateInfoCardText.copyWith(
                                    fontWeight: FontWeight.w300,
                                    color: AppColors.greyText.withOpacity(0.6),
                                  ),
                                )
                              ],
                            ),
                          ),
                          0.5.sH(),
                          SliderTheme(
                            data: themeData,
                            child: RangeSlider(
                              divisions: 10,
                              min: 0,
                              max: 10,
                              values: nopvalues,
                              labels: noplabels,
                              onChanged: (value) {
                                print(
                                    "START: ${value.start}, End: ${value.end}");
                                setState(() {
                                  nopvalues = value;
                                  noplabels = RangeLabels(
                                      value.start.toInt().toString(),
                                      value.end.toInt().toString());
                                });
                              },
                            ),
                          ),
                          2.sH(),
                          AppTextFormField(
                            minLines: 5,
                            title: 'Note to Gate',
                            hint: 'You can leave a note here for the gate ',
                            controller: noteToGate,
                          ),
                          2.sH(),
                        ],
                      ),
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    closeKeyboard(context);

                    if (showDurationWidget) {
                      setState(() {
                        if (duration.isEmpty) {
                          durationError = true;
                        } else {
                          durationError = false;
                        }
                      });
                      // if duration is true it should validate both duration and normal validation
                      if (formkey.currentState!.validate() && !durationError) {
                        final invite = widget.invite.copyWith(
                          duration: showDurationWidget ? duration : null,
                          userCount: nopvalues.end.toInt(),
                          guestName: guestName.text,
                          startDateTime: DateTime.now(),
                          endDateTime: addTimeToCurrent(duration),
                          noteToGate: noteToGate.text,
                        );

                        print(invite);
                        inviteNotifier.updateInvitation(invite, context);
                      } else {}
                    } else {
                      final endTimeFinalValue = DateTime(
                        endDateTime.year,
                        endDateTime.month,
                        endDateTime.day,
                        endTimeValue.hour,
                        endTimeValue.minute,
                      );

                      final startTimeFinalValue = DateTime(
                        startDateTime.year,
                        startDateTime.month,
                        startDateTime.day,
                        startTimeValue.hour,
                        startTimeValue.minute,
                      );
                      if (formkey.currentState!.validate()) {
                        final invite = widget.invite.copyWith(
                          duration: showDurationWidget ? duration : null,
                          userCount: nopvalues.end.toInt(),
                          guestName: guestName.text,
                          startDateTime: showDurationWidget
                              ? DateTime.now()
                              : startTimeFinalValue,
                          endDateTime: showDurationWidget
                              ? addTimeToCurrent(duration)
                              : endTimeFinalValue,
                          noteToGate: noteToGate.text,
                        );

                        print(invite);
                        inviteNotifier.updateInvitation(invite, context);
                      } else {}
                    }
                  },
                  child: const Text('Update Invite'),
                ),
                2.sH(),
              ],
            ),
          ),
        ),
        Visibility(
          visible:
              invite.invitationLoadingState == InvitationLoadingState.loading,
          child: const LoadingWidget(),
        )
      ],
    );
  }
}
