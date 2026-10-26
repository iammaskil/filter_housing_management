import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/model/duration_model.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/modules/invitations/state/invitation_state.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/widget/invite_form_helpers.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_switch.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';

class EditOneTimeInvite extends ConsumerStatefulWidget {
  final Invite invite;
  const EditOneTimeInvite({super.key, required this.invite});

  @override
  ConsumerState<EditOneTimeInvite> createState() => _EditOneTimeInviteState();
}

class _EditOneTimeInviteState extends ConsumerState<EditOneTimeInvite> {
  bool durationError = false;
  late bool showDurationWidget;
  late String duration;

  final durationList = [
    DurationModel(duration: '10M',  selected: false),
    DurationModel(duration: '15M',  selected: false),
    DurationModel(duration: '30M',  selected: false),
    DurationModel(duration: '45M',  selected: false),
    DurationModel(duration: '1HR',  selected: false),
    DurationModel(duration: '75M',  selected: false),
    DurationModel(duration: '90M',  selected: false),
    DurationModel(duration: '105M', selected: false),
    DurationModel(duration: '2HR',  selected: false),
    DurationModel(duration: '135M', selected: false),
    DurationModel(duration: '150M', selected: false),
    DurationModel(duration: '165M', selected: false),
    DurationModel(duration: '3HR',  selected: false),
  ];

  final formkey    = GlobalKey<FormState>();
  late DateTime startDateTime;
  late DateTime endDateTime;
  late DateTime startTimeValue;
  late DateTime endTimeValue;
  RangeValues nopvalues = const RangeValues(0, 1);
  RangeLabels noplabels = const RangeLabels('0', '1');

  late TextEditingController startDate, endDate, noteToGate, startTime, endTime, guestName;
  late bool _allowExitScan;

  @override
  void initState() {
    final inv          = widget.invite;
    duration           = inv.duration ?? '';
    showDurationWidget = inv.duration != null;
    _allowExitScan     = inv.allowExitScan;
    if (duration.isNotEmpty) {
      for (var e in durationList) { if (e.duration == duration) e.selected = true; }
    }
    startDateTime = inv.startDateTime;
    endDateTime   = inv.endDateTime;
    startDate  = TextEditingController(text: DateFormat('dd-MM-yyyy').format(inv.startDateTime));
    endDate    = TextEditingController(text: DateFormat('dd-MM-yyyy').format(inv.endDateTime));
    noteToGate = TextEditingController(text: inv.noteToGate);
    startTime  = TextEditingController(text: inv.startDateTime.getTimeInAmAndPm());
    endTime    = TextEditingController(text: inv.endDateTime.getTimeInAmAndPm());
    guestName  = TextEditingController(text: inv.guestName);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final inviteNotifier = ref.read(invitationControllerProvider.notifier);
    final inviteState    = ref.watch(invitationControllerProvider);

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.bgBase,
          appBar: const CustomAppBar(
            title: 'EDIT INVITE',
            subtitle: 'Update guest details',
          ),
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Form(
                          key: formkey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 16),
                              AppTextFormField(
                                title: 'Guest Name', hint: 'Input Guest Name Here',
                                controller: guestName,
                                validator: (v) => v!.isEmpty ? 'Guest name cannot be empty' : null,
                              ),
                              const SizedBox(height: 16),
                              InviteFormBody(
                                showDurationWidget: showDurationWidget,
                                durationList: durationList, durationError: durationError,
                                nopvalues: nopvalues, noplabels: noplabels,
                                noteToGate: noteToGate,
                                startDate: startDate, startTime: startTime,
                                endDate: endDate,     endTime: endTime,
                                onDurationSelect: (i) {
                                  for (var e in durationList) {
                                    e.selected = false;
                                  }
                                  durationList[i].selected = true;
                                  duration = durationList[i].duration;
                                  setState(() {});
                                },
                                onStartDatePicked: (d) { startDateTime = d; setState(() => startDate.text = DateFormat('dd-MM-yyyy').format(d)); },
                                onStartTimePicked: (t) { startTimeValue = t.applied(); setState(() => startTime.text = t.format(context)); },
                                onEndDatePicked:   (d) { endDateTime = d;   setState(() => endDate.text   = DateFormat('dd-MM-yyyy').format(d)); },
                                onEndTimePicked:   (t) { endTimeValue   = t.applied(); setState(() => endTime.text   = t.format(context)); },
                                onToggleMode: () => setState(() {
                                  if (showDurationWidget) {
                                    showDurationWidget = false; duration = ''; durationError = false;
                                    for (var e in durationList) {
                                      e.selected = false;
                                    }
                                  } else {
                                    showDurationWidget = true;
                                    startDate.clear(); startTime.clear(); endTime.clear();
                                  }
                                }),
                                onNopChanged: (v) => setState(() {
                                  nopvalues = v;
                                  noplabels = RangeLabels(v.start.toInt().toString(), v.end.toInt().toString());
                                }),
                                showNoteField: false,
                              ),
                              const SizedBox(height: 16),

                              // ── Allow exit scan toggle ───────────────────────────
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.border),
                                ),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.tealLight,
                                      ),
                                      child: Icon(Icons.exit_to_app_rounded,
                                          color: AppColors.teal, size: 18),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Allow exit scan',
                                            style: TextStyle(
                                              fontSize: 11.rf,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            'Guest can use this code to leave',
                                            style: TextStyle(
                                              fontSize: 9.5.rf,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    CustomSwitch(
                                      value: _allowExitScan,
                                      onChanged: (v) =>
                                          setState(() => _allowExitScan = v),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    Container(
                      color: AppColors.bgBase,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: InviteCTA(
                        label: 'Update Invite',
                        onTap: () {
                          closeKeyboard(context);
                          if (showDurationWidget) {
                            setState(() => durationError = duration.isEmpty);
                            if (formkey.currentState!.validate() && !durationError) {
                              inviteNotifier.updateInvitation(
                                widget.invite.copyWith(
                                  duration: duration, userCount: nopvalues.end.toInt(),
                                  guestName: guestName.text,
                                  startDateTime: DateTime.now(), endDateTime: addTimeToCurrent(duration),
                                  noteToGate: noteToGate.text,
                                  allowExitScan: _allowExitScan,
                                  limitCount: _allowExitScan ? 2 : 1,
                                ),
                                context,
                              );
                            }
                          } else {
                            if (formkey.currentState!.validate()) {
                              inviteNotifier.updateInvitation(
                                widget.invite.copyWith(
                                  duration: null, userCount: nopvalues.end.toInt(),
                                  guestName: guestName.text,
                                  startDateTime: DateTime(startDateTime.year, startDateTime.month, startDateTime.day, startTimeValue.hour, startTimeValue.minute),
                                  endDateTime:   DateTime(endDateTime.year,   endDateTime.month,   endDateTime.day,   endTimeValue.hour,   endTimeValue.minute),
                                  noteToGate: noteToGate.text,
                                  allowExitScan: _allowExitScan,
                                  limitCount: _allowExitScan ? 2 : 1,
                                ),
                                context,
                              );
                            }
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (inviteState.invitationLoadingState == InvitationLoadingState.loading) const LoadingWidget(),
      ],
    );
  }
}



