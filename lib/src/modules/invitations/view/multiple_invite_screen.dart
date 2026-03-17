import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/duration_model.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/widget/invite_form_helpers.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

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
  RangeLabels labels = const RangeLabels('1', '10');
  RangeValues nopvalues = const RangeValues(1, 10);
  RangeLabels noplabels = const RangeLabels('1', '10');

  final startDate = TextEditingController();
  final endtDate = TextEditingController();
  final noteToGate = TextEditingController();
  final startTime = TextEditingController();
  final endTime = TextEditingController();
  late DateTime endTimeValue;
  late DateTime startTimeValue;
  final guestName = TextEditingController();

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
                  SizedBox(height: 2.h),

                  // Visit limit slider
                  Text.rich(TextSpan(children: [
                    TextSpan(
                        text: 'Limit: ',
                        style: TextStyle(
                            fontSize: 11.rf,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
                    TextSpan(
                        text:
                            '${values.start.floor()} to ${values.end.floor()} times of visit',
                        style: TextStyle(
                            fontSize: 11.rf,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textSecondary)),
                  ])),
                  SizedBox(height: 0.5.h),
                  SliderTheme(
                    data: inviteSliderTheme,
                    child: RangeSlider(
                      divisions: 10,
                      min: 1,
                      max: 10,
                      values: values,
                      labels: labels,
                      onChanged: (v) => setState(() {
                        values = v;
                        labels = RangeLabels(v.start.toInt().toString(),
                            v.end.toInt().toString());
                      }),
                    ),
                  ),
                  SizedBox(height: 2.h),

                  AppTextFormField(
                    title: 'Guest Name',
                    hint: 'Input Guest Name Here',
                    controller: guestName,
                    validator: (v) =>
                        v!.isEmpty ? 'Guest name cannot be empty' : null,
                  ),
                  SizedBox(height: 2.h),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: showDurationWidget
                        ? Padding(
                            key: const ValueKey('dur'),
                            padding: EdgeInsets.only(top: 2.h),
                            child: DurationPicker(
                              durationList: durationList,
                              showError: durationError,
                              onSelect: (i) {
                                for (var e in durationList) {
                                  e.selected = false;
                                }
                                durationList[i].selected = true;
                                duration = durationList[i].duration;
                                setState(() {});
                              },
                            ),
                          )
                        : DateTimeSection(
                            key: const ValueKey('dt'),
                            startDate: startDate,
                            startTime: startTime,
                            endDate: endtDate,
                            endTime: endTime,
                            onStartDatePicked: (d) {
                              startDateTime = d;
                              setState(() => startDate.text =
                                  DateFormat('dd-MM-yyyy').format(d));
                            },
                            onStartTimePicked: (t) {
                              startTimeValue = t.applied();
                              setState(
                                  () => startTime.text = t.format(context));
                            },
                            onEndDatePicked: (d) {
                              endDateTime = d;
                              setState(() => endtDate.text =
                                  DateFormat('dd-MM-yyyy').format(d));
                            },
                            onEndTimePicked: (t) {
                              endTimeValue = t.applied();
                              setState(() => endTime.text = t.format(context));
                            },
                          ),
                  ),
                  SizedBox(height: 2.h),

                  ModeToggleLink(
                      showDuration: showDurationWidget,
                      onTap: () {
                        setState(() {
                          if (showDurationWidget) {
                            showDurationWidget = false;
                            duration = '';
                            durationError = false;
                            for (var e in durationList) {
                              e.selected = false;
                            }
                          } else {
                            showDurationWidget = true;
                            startDate.clear();
                            startTime.clear();
                            endTime.clear();
                          }
                        });
                      }),
                  SizedBox(height: 2.h),

                  PersonsCountLabel(values: nopvalues),
                  SizedBox(height: 0.5.h),
                  SliderTheme(
                    data: inviteSliderTheme,
                    child: RangeSlider(
                      divisions: 10,
                      min: 1,
                      max: 10,
                      values: nopvalues,
                      labels: noplabels,
                      onChanged: (v) => setState(() {
                        nopvalues = v;
                        noplabels = RangeLabels(v.start.toInt().toString(),
                            v.end.toInt().toString());
                      }),
                    ),
                  ),
                  SizedBox(height: 2.h),

                  AppTextFormField(
                      minLines: 5,
                      title: 'Note to Gate',
                      hint: 'You can leave a note here for the gate',
                      controller: noteToGate),
                  SizedBox(height: 2.h),
                ],
              ),
            ),
          ),
        ),
        Container(
          color: AppColors.bgBase,
          padding: EdgeInsets.only(bottom: 2.h),
          child: InviteCTA(
            label: 'Create Invite',
            onTap: () {
              closeKeyboard(context);
              if (showDurationWidget) {
                setState(() => durationError = duration.isEmpty);
                if (formkey.currentState!.validate() && !durationError) {
                  inviteNotifier.createInvitation(
                    Invite(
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
                      createdAt: DateTime.now(),
                    ),
                    context,
                    ref,
                  );
                }
              } else {
                if (formkey.currentState!.validate()) {
                  inviteNotifier.createInvitation(
                    Invite(
                      duration: null,
                      userCount: nopvalues.end.toInt(),
                      inviteId: '',
                      guestName: guestName.text,
                      startDateTime: DateTime(
                          startDateTime.year,
                          startDateTime.month,
                          startDateTime.day,
                          startTimeValue.hour,
                          startTimeValue.minute),
                      endDateTime: DateTime(
                          endDateTime.year,
                          endDateTime.month,
                          endDateTime.day,
                          endTimeValue.hour,
                          endTimeValue.minute),
                      type: InviteType.multiple,
                      limitCount: values.end.toInt(),
                      userId: userData.uid,
                      noteToGate: noteToGate.text,
                      estateId: userData.estateId,
                      createdAt: DateTime.now(),
                    ),
                    context,
                    ref,
                  );
                }
              }
            },
          ),
        ),
      ],
    );
  }
}

// ── showCodeDialog ─────────────────────────────────────────────────────────────

// void showCodeDialog({required BuildContext context, required String code}) =>
//     showDialog(
//       context: context,
//       builder: (_) => Dialog(
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
//         backgroundColor: AppColors.surface,
//         child: Padding(
//           padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Text('Invitation Code',
//                   style: TextStyle(
//                       fontSize: 14.rf,
//                       fontWeight: FontWeight.w800,
//                       color: AppColors.textPrimary)),
//               SizedBox(height: 2.h),
//               Container(
//                 padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
//                 decoration: BoxDecoration(
//                     color: AppColors.tealLight,
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(color: AppColors.teal.withOpacity(0.3))),
//                 child:
//                     Row(mainAxisAlignment: MainAxisAlignment.center, children: [
//                   Text(code,
//                       style: TextStyle(
//                           fontSize: 16.rf,
//                           fontWeight: FontWeight.w800,
//                           color: AppColors.teal,
//                           letterSpacing: 3)),
//                   SizedBox(width: 2.w),
//                   GestureDetector(
//                     onTap: () {},
//                     child: Icon(Icons.copy_rounded,
//                         size: 4.5.w, color: AppColors.teal),
//                   ),
//                 ]),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );



// ── showEditBottomSheet ────────────────────────────────────────────────────────

void showEditBottomSheet({required BuildContext context}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => Container(
      decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2))),
              SizedBox(height: 3.h),
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.tealLight,
                    border: Border.all(
                        color: AppColors.teal.withOpacity(0.3), width: 2)),
                child: Icon(Icons.check_circle_rounded,
                    size: 44, color: AppColors.teal),
              ),
              SizedBox(height: 2.h),
              Text('Invite Successfully Edited',
                  style: TextStyle(
                      fontSize: 15.rf,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
              SizedBox(height: 3.h),
              InviteCTA(label: 'Continue', onTap: () => context.pop()),
              SizedBox(height: 1.h),
            ],
          ),
        ),
      ),
    ),
  );
}
