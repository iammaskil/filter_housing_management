import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/duration_model.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/circle_shape.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sizer/sizer.dart';

final themeData = SliderThemeData(
    rangeThumbShape: const CircleThumbShape(thumbRadius: 10),
    thumbColor: AppColors.primary,
    overlayColor: AppColors.primary.withOpacity(0.2),
    overlayShape: const RoundSliderOverlayShape(overlayRadius: 20.0),
    tickMarkShape: const RoundSliderTickMarkShape(),
    activeTickMarkColor: AppColors.primary,
    inactiveTickMarkColor: Colors.white,
    valueIndicatorColor: Colors.black,
    activeTrackColor: AppColors.primary

    // ...
    );

class MultipleInviteScreen extends ConsumerStatefulWidget {
  const MultipleInviteScreen({super.key});

  @override
  ConsumerState<MultipleInviteScreen> createState() =>
      _MultipleInviteScreenState();
}

class _MultipleInviteScreenState extends ConsumerState<MultipleInviteScreen>
    with TickerProviderStateMixin {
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
  bool durationError = false;
  String duration = '';
  final formkey = GlobalKey<FormState>();
  bool showDurationWidget = false;
  late DateTime startDateTime;
  late DateTime endDateTime;
  RangeValues values = const RangeValues(1, 10);
  RangeLabels labels = const RangeLabels('1', "10");
  RangeValues nopvalues = const RangeValues(1, 10);
  RangeLabels noplabels = const RangeLabels('1', "10");

  final startDate = TextEditingController();
  final endtDate = TextEditingController();
  final noteToGate = TextEditingController();
  final startTime = TextEditingController();
  final endTime = TextEditingController();
  late DateTime endTimeValue;
  late DateTime startTimeValue;

  final guestName = TextEditingController();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    startDate.dispose();
    guestName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inviteNotifier = ref.read(invitationControllerProvider.notifier);
    final userData = ref.read(userProvider).user.value!;

    return Column(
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
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Limit: ',
                          style: AppTextStyles.estateInfoCardText,
                        ),
                        TextSpan(
                          text:
                              '${values.start.floor()} to ${values.end.floor()} times of visit',
                          style: AppTextStyles.estateInfoCardText.copyWith(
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
                      min: 1,
                      max: 10,
                      values: values,
                      labels: labels,
                      onChanged: (value) {
                        setState(() {
                          values = value;
                          labels = RangeLabels(value.start.toInt().toString(),
                              value.end.toInt().toString());
                        });
                      },
                    ),
                  ),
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
                  showDurationWidget
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                        for (var element in durationList) {
                                          element.selected = false;
                                        }
                                        durationList[index].selected = true;
                                        duration = durationList[index].duration;
                                        setState(() {});
                                      },
                                      child: Container(
                                        height: double.infinity,
                                        width: 45,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(5),
                                          color: durationList[index].selected
                                              ? AppColors.primary
                                              : Colors.transparent,
                                        ),
                                        margin:
                                            const EdgeInsets.only(right: 10),
                                        child: Center(
                                          child: Text(
                                            durationList[index].duration,
                                            style: AppTextStyles
                                                .estateInfoCardText
                                                .copyWith(
                                              color:
                                                  durationList[index].selected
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
                                padding: const EdgeInsets.only(left: 16),
                                child: Text(
                                  'Select a duration',
                                  style: TextStyle(
                                      color: Colors.red.shade900, fontSize: 12),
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Start Date',
                                      style: AppTextStyles.estateInfoCardText,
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
                                          style: AppTextStyles.subHeadings
                                              .copyWith(
                                            color: AppColors.textColor,
                                          ),
                                          controller: startDate,
                                          decoration: InputDecoration(
                                            suffixIcon: const Icon(
                                                Icons.calendar_month),
                                            enabled: false,
                                            errorStyle: TextStyle(
                                                color: Colors.red.shade900),
                                            errorMaxLines: 2,
                                            filled: true,
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            focusedErrorBorder:
                                                OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            disabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                              horizontal: 5.w,
                                              vertical: 2.h,
                                            ),
                                            hintStyle: AppTextStyles.hintText,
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Start Time',
                                      style: AppTextStyles.estateInfoCardText,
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
                                            startTime.text =
                                                pickedTime.format(context);
                                          });

                                          startTimeValue = pickedTime.applied();
                                        } else {
                                          print("Time is not selected");
                                        }
                                      },
                                      child: TextFormField(
                                          style: AppTextStyles.subHeadings
                                              .copyWith(
                                                  color: AppColors.textColor),
                                          controller: startTime,
                                          decoration: InputDecoration(
                                            suffixIcon: const Icon(
                                                CupertinoIcons.clock),
                                            enabled: false,
                                            errorStyle: TextStyle(
                                                color: Colors.red.shade900),
                                            errorMaxLines: 2,
                                            filled: true,
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            focusedErrorBorder:
                                                OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            disabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                              horizontal: 5.w,
                                              vertical: 2.h,
                                            ),
                                            hintStyle: AppTextStyles.hintText,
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
                            2.sH(),
                            Row(
                              children: [
                                Expanded(
                                    child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'End Date',
                                      style: AppTextStyles.estateInfoCardText,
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
                                            endtDate.text =
                                                formattedDate; //set foratted date to TextField value.
                                          });

                                          print(endDateTime);
                                        } else {
                                          print("Date is not selected");
                                        }
                                      },
                                      child: TextFormField(
                                          style: AppTextStyles.subHeadings
                                              .copyWith(
                                            color: AppColors.textColor,
                                          ),
                                          controller: endtDate,
                                          decoration: InputDecoration(
                                            suffixIcon: const Icon(
                                                Icons.calendar_month),
                                            enabled: false,
                                            errorStyle: TextStyle(
                                                color: Colors.red.shade900),
                                            errorMaxLines: 2,
                                            filled: true,
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            focusedErrorBorder:
                                                OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            disabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                              horizontal: 5.w,
                                              vertical: 2.h,
                                            ),
                                            hintStyle: AppTextStyles.hintText,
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'End Time',
                                      style: AppTextStyles.estateInfoCardText,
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
                                            endTime.text =
                                                pickedTime.format(context);
                                          });
                                          endTimeValue = pickedTime.applied();
                                        } else {
                                          print("Time is not selected");
                                        }
                                      },
                                      child: TextFormField(
                                          style: AppTextStyles.subHeadings
                                              .copyWith(
                                                  color: AppColors.textColor),
                                          controller: endTime,
                                          decoration: InputDecoration(
                                            suffixIcon: const Icon(
                                                CupertinoIcons.clock),
                                            enabled: false,
                                            errorStyle: TextStyle(
                                                color: Colors.red.shade900),
                                            errorMaxLines: 2,
                                            filled: true,
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            focusedErrorBorder:
                                                OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            disabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.greyStroke,
                                              ),
                                            ),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                              horizontal: 5.w,
                                              vertical: 2.h,
                                            ),
                                            hintStyle: AppTextStyles.hintText,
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
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      child: Text(
                        !showDurationWidget ? 'Set Time Only' : 'Custom Date',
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
                          style: AppTextStyles.estateInfoCardText.copyWith(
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
                      min: 1,
                      max: 10,
                      values: nopvalues,
                      labels: noplabels,
                      onChanged: (value) {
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
                final invite = Invite(
                    duration: duration,
                    userCount: nopvalues.end.toInt(),
                    inviteId: '',
                    guestName: guestName.text,
                    startDateTime: DateTime.now(),
                    endDateTime: addTimeToCurrent(duration),
                    type: InviteType.multiple,
                    limitCount: values.end.toInt(),
                    userId: userData.uid,
                    noteToGate: noteToGate.text,
                    estateId: userData.estateId,
                    createdAt: DateTime.now());
                print(invite);
                inviteNotifier.createInvitation(invite, context, ref);
              } else {}
            } else {
              if (formkey.currentState!.validate()) {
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
                final invite = Invite(
                  duration: showDurationWidget ? duration : null,
                  userCount: nopvalues.end.toInt(),
                  inviteId: '',
                  guestName: guestName.text,
                  startDateTime: startTimeFinalValue,
                  endDateTime: endTimeFinalValue,
                  type: InviteType.multiple,
                  limitCount: values.end.toInt(),
                  userId: userData.uid,
                  noteToGate: noteToGate.text,
                  estateId: userData.estateId,
                  createdAt: DateTime.now(),
                );
                print(invite);
                inviteNotifier.createInvitation(invite, context, ref);
              } else {}
            }
          },
          child: const Text('Create invite'),
        ),
        2.sH(),
      ],
    );
  }
}

void showCodeDialog({required BuildContext context, required String code}) =>
    showDialog(
      context: context,
      builder: (conetxt) => Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
        child: SizedBox(
          height: 250,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 3.0.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                Text(
                  'Invitation Code',
                  style: AppTextStyles.appBarTitle,
                  textAlign: TextAlign.center,
                ),
                Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        code,
                        style: AppTextStyles.cardTitle.copyWith(
                          wordSpacing: 20,
                          // fontSize: 30.sp,
                        ),
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(
                          Icons.copy,
                        ),
                      )
                    ],
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );

void showPinBottomSheet({
  required BuildContext context,
  required Invite invite,
  required InviteCode inviteCode,
  required WidgetRef ref,
  required EstateUser userData,
}) {
  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(25),
        topRight: Radius.circular(25),
      ),
    ),
    builder: (context) {
      return SizedBox(
        height: 42.h,
        width: double.infinity,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 2.h),
              child: Container(
                height: 1.h,
                width: 10.w,
                decoration: BoxDecoration(
                  color: AppColors.greyLight,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 14.h,
                        width: 14.h,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primaryLight,
                        ),
                      ),
                      Image.asset(
                        AppAssets.deliveredImage,
                        height: 8.h,
                      ),
                    ],
                  ),
                  3.sH(),
                  Text(
                    'Invite Created Successful\n'
                    'Your invitation code is',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.cardTitle.copyWith(
                      color: AppColors.greyText,
                    ),
                  ),
                  3.sH(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        style: TextButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.only(
                                bottomLeft: Radius.circular(25),
                                topRight: Radius.circular(25),
                              ),
                            )),
                        onPressed: null,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 5.w),
                          child: Text(
                            inviteCode.code,
                            style: AppTextStyles.buttonTextStyle.copyWith(
                                color: AppColors.white, wordSpacing: 20),
                          ),
                        ),
                      ),
                      2.sW(),
                      InkWell(
                        onTap: () {
                          Clipboard.setData(
                                  ClipboardData(text: inviteCode.code))
                              .then(
                            (value) => showToastMessage('Copied ✔️', false),
                          );

                          // context.pop();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 9, horizontal: 8),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.copy,
                            size: 20,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                      2.sW(),
                      InkWell(
                        onTap: () {
                          Share.share(
                            "${userData.name} Has invited y to ${userData.address} on ${invite.startDateTime.formatDateMMMDYYY()} between ${invite.startDateTime.getTimeInAmAndPm()} and ${invite.endDateTime.getTimeInAmAndPm()} and your invite code is ${inviteCode.code}.Learn more on\n"
                            "https://www.filterems.com",
                          );
                          // context.pop();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 9, horizontal: 8),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: SvgPicture.asset(
                            AppAssets.shareIcon,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  3.sH(),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

void showEditBottomSheet({
  required BuildContext context,
}) {
  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(25),
        topRight: Radius.circular(25),
      ),
    ),
    builder: (context) {
      return SizedBox(
        height: 42.h,
        width: double.infinity,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 2.h),
              child: Container(
                height: 1.h,
                width: 10.w,
                decoration: BoxDecoration(
                  color: AppColors.greyLight,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 14.h,
                        width: 14.h,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primaryLight,
                        ),
                      ),
                      Image.asset(
                        AppAssets.deliveredImage,
                        height: 8.h,
                      ),
                    ],
                  ),
                  3.sH(),
                  Text(
                    'Invite Successful Edited',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.cardTitle.copyWith(
                      color: AppColors.greyText,
                    ),
                  ),
                  3.sH(),
                  TextButton(
                    onPressed: () {
                      context.pop();
                    },
                    child: Text(
                      'Continue',
                      style: AppTextStyles.buttonTextStyle.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  3.sH(),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
