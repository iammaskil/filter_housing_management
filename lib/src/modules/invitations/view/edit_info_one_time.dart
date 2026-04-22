import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/duration_model.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/modules/invitations/state/invitation_state.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/widget/invite_form_helpers.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';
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
    // TODO: implement initState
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
          appBar: _buildAppBar(context, 'EDIT INVITE', 'Update guest details'),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(horizontal: 5.w),
                  child: Form(
                    key: formkey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 2.h),
                        AppTextFormField(
                          title: 'Guest Name', hint: 'Input Guest Name Here',
                          controller: guestName,
                          validator: (v) => v!.isEmpty ? 'Guest name cannot be empty' : null,
                        ),
                        SizedBox(height: 2.h),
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
                          showNoteField: false, // already shown separately if needed
                        ),
                        SizedBox(height: 2.h),

                        // ── Allow exit scan toggle ───────────────────────────
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          padding: EdgeInsets.symmetric(
                              horizontal: 4.w, vertical: 1.4.h),
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(1.h),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.tealLight,
                                ),
                                child: Icon(Icons.exit_to_app_rounded,
                                    color: AppColors.teal, size: 4.5.w),
                              ),
                              SizedBox(width: 3.w),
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
                              Switch(
                                value: _allowExitScan,
                                activeColor: AppColors.teal,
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
                padding: EdgeInsets.fromLTRB(5.w, 1.h, 5.w, 2.h),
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
        if (inviteState.invitationLoadingState == InvitationLoadingState.loading) const LoadingWidget(),
      ],
    );
  }
}

// ── Shared AppBar factory ──────────────────────────────────────────────────────

PreferredSizeWidget _buildAppBar(BuildContext context, String title, String subtitle) {
  return AppBar(
    backgroundColor: AppColors.bgBase,
 scrolledUnderElevation: 0, centerTitle: true, titleSpacing: 0,
    leading: Padding(
      padding: EdgeInsets.only(left: 3.w),
      child: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          width: 9.w, height: 9.w,
          decoration: BoxDecoration(color: AppColors.surface, shape: BoxShape.circle, border: Border.all(color: AppColors.border),),
          child: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 4.w),
        ),
      ),
    ),
    title: Column(children: [
      Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.rf, color: AppColors.textPrimary, letterSpacing: 2.5)),
      Text(subtitle, style: TextStyle(fontSize: 9.rf, color: AppColors.textSecondary, fontWeight: FontWeight.w400)),
    ]),
  );
}

