import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/duration_model.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/widget/invite_form_helpers.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class OneTimeInvite extends ConsumerStatefulWidget {
  const OneTimeInvite({super.key});

  @override
  ConsumerState<OneTimeInvite> createState() => _OneTimeInviteState();
}

class _OneTimeInviteState extends ConsumerState<OneTimeInvite> {
  bool durationError = false;
  bool showDurationWidget = true;
  String duration = '';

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
  RangeValues nopvalues = const RangeValues(0, 1);
  RangeLabels noplabels = const RangeLabels('0', '1');

  final startDate = TextEditingController();
  final endtDate = TextEditingController();
  final noteToGate = TextEditingController();
  final startTime = TextEditingController();
  final endTime = TextEditingController();
  late DateTime startTimeValue;
  late DateTime endTimeValue;
  final guestName = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final inviteNotifier = ref.read(invitationControllerProvider.notifier);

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

                  // Guest name
                  AppTextFormField(
                    title: 'Guest Name',
                    hint: 'Input Guest Name Here',
                    controller: guestName,
                    validator: (v) =>
                        v!.isEmpty ? 'Guest name cannot be empty' : null,
                  ),
                  SizedBox(height: 2.h),

                  // Duration or date/time fields
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: showDurationWidget
                        ? DurationPicker(
                            key: const ValueKey('duration'),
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
                          )
                        : DateTimeSection(
                            key: const ValueKey('datetime'),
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

                  // Toggle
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

                  // Persons slider
                  PersonsCountLabel(values: nopvalues),
                  SizedBox(height: 0.5.h),
                  SliderTheme(
                    data: inviteSliderTheme,
                    child: RangeSlider(
                      divisions: 10,
                      min: 0,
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

                  // Note to gate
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

        // ── CTA ─────────────────────────────────────────────────────────────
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
                      type: InviteType.oneTime,
                      limitCount: 1,
                      userId: ref.read(userProvider).user.value!.uid,
                      noteToGate: noteToGate.text,
                      estateId: ref.read(userProvider).user.value!.estateId,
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
                      type: InviteType.oneTime,
                      limitCount: 1,
                      userId: ref.read(userProvider).user.value!.uid,
                      noteToGate: noteToGate.text,
                      estateId: ref.read(userProvider).user.value!.estateId,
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
