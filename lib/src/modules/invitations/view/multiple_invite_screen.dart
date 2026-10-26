import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_switch.dart';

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
import 'package:uuid/uuid.dart';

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
  bool _allowExitScan = true;

  double guestCount = 1;
  final guestControllers = <TextEditingController>[TextEditingController()];

  final startDate = TextEditingController();
  final endtDate = TextEditingController();
  final noteToGate = TextEditingController();
  final startTime = TextEditingController();
  final endTime = TextEditingController();
  late DateTime endTimeValue;
  late DateTime startTimeValue;

  void _updateGuestControllers(int count) {
    if (guestControllers.length < count) {
      for (int i = guestControllers.length; i < count; i++) {
        guestControllers.add(TextEditingController());
      }
    } else if (guestControllers.length > count) {
      for (int i = guestControllers.length - 1; i >= count; i--) {
        guestControllers[i].dispose();
        guestControllers.removeAt(i);
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    startDate.dispose();
    for (var controller in guestControllers) {
      controller.dispose();
    }
    endtDate.dispose();
    noteToGate.dispose();
    startTime.dispose();
    endTime.dispose();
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
                  const SizedBox(height: 16),

                  // Number of guests slider
                  Text.rich(TextSpan(children: [
                    TextSpan(
                        text: 'Number of Guests: ',
                        style: TextStyle(
                            fontSize: 11.rf,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
                    TextSpan(
                        text: '${guestCount.toInt()} persons',
                        style: TextStyle(
                            fontSize: 11.rf,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textSecondary)),
                  ])),
                  const SizedBox(height: 6),
                  SliderTheme(
                    data: inviteSliderTheme,
                    child: Slider(
                      divisions: 9,
                      min: 1,
                      max: 10,
                      value: guestCount,
                      onChanged: (v) {
                        guestCount = v;
                        _updateGuestControllers(v.toInt());
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Guest names list
                  ...List.generate(guestControllers.length, (index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: AppTextFormField(
                        title: index == 0 ? 'Guest Names' : '',
                        hint: 'Guest Name ${index + 1}',
                        controller: guestControllers[index],
                        validator: (v) =>
                            v!.isEmpty ? 'Name cannot be empty' : null,
                      ),
                    );
                  }),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: showDurationWidget
                        ? Padding(
                            key: const ValueKey('dur'),
                            padding: const EdgeInsets.only(top: 16),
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
                  const SizedBox(height: 16),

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
                  const SizedBox(height: 16),

                  // Allow exit scan toggle
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      title: Text(
                        'Allow exit scan',
                        style: TextStyle(
                          fontSize: 11.rf,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Let your guests use this code to leave the estate',
                        style: TextStyle(
                          fontSize: 9.rf,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      trailing: CustomSwitch(
                        value: _allowExitScan,
                        onChanged: (v) => setState(() => _allowExitScan = v),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  AppTextFormField(
                      minLines: 5,
                      title: 'Note to Gate',
                      hint: 'You can leave a note here for the gate',
                      controller: noteToGate),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
        Container(
          color: AppColors.bgBase,
          padding: const EdgeInsets.only(bottom: 16),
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
                      userCount: guestCount.toInt(),
                      inviteId: '',
                      guestName: guestControllers.first.text,
                      startDateTime: DateTime.now(),
                      endDateTime: addTimeToCurrent(duration),
                      type: InviteType.multiple,
                      limitCount: _allowExitScan ? guestCount.toInt() * 2 : guestCount.toInt(),
                      userId: userData.uid,
                      noteToGate: noteToGate.text,
                      estateId: userData.estateId,
                      createdAt: DateTime.now(),
                      allowExitScan: _allowExitScan,
                      guests: guestControllers
                          .map((c) =>
                              InviteGuest(id: const Uuid().v4(), name: c.text))
                          .toList(),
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
                      userCount: guestCount.toInt(),
                      inviteId: '',
                      guestName: guestControllers.first.text,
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
                      limitCount: _allowExitScan ? guestCount.toInt() * 2 : guestCount.toInt(),
                      userId: userData.uid,
                      noteToGate: noteToGate.text,
                      estateId: userData.estateId,
                      createdAt: DateTime.now(),
                      allowExitScan: _allowExitScan,
                      guests: guestControllers
                          .map((c) =>
                              InviteGuest(id: const Uuid().v4(), name: c.text))
                          .toList(),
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



// ── showEditBottomSheet ────────────────────────────────────────────────────────

void showEditBottomSheet({required BuildContext context, VoidCallback? onContinue}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 20),
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.tealLight,
                        border: Border.all(
                            color: AppColors.teal.withValues(alpha: 0.3), width: 2)),
                    child: Icon(Icons.check_circle_rounded,
                        size: 44, color: AppColors.teal),
                  ),
                  const SizedBox(height: 16),
                  Text('Invite Successfully Edited',
                      style: TextStyle(
                          fontSize: 15.rf,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 20),
                  InviteCTA(label: 'Continue', onTap: () {
                    sheetContext.pop();
                    onContinue?.call();
                  }),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
