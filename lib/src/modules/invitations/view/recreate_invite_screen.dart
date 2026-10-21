import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_switch.dart';

import 'package:filter_housing_management_app/src/common/model/duration_model.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/modules/invitations/state/invitation_state.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/widget/invite_form_helpers.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

// ════════════════════════════════════════════════════════════════════════════
//  RecreateInvite
// ════════════════════════════════════════════════════════════════════════════

class RecreateInvite extends ConsumerStatefulWidget {
  final Invite invite;
  const RecreateInvite({super.key, required this.invite});

  @override
  ConsumerState<RecreateInvite> createState() => _RecreateInviteState();
}

class _RecreateInviteState extends ConsumerState<RecreateInvite> {
  bool durationError = false;
  late bool showDurationWidget;
  late String duration;
  late bool _allowExitScan;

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

  @override
  void initState() {
    final inv       = widget.invite;
    duration        = inv.duration ?? '';
    showDurationWidget = inv.duration != null;
    if (duration.isNotEmpty) {
      for (var e in durationList) { if (e.duration == duration) e.selected = true; }
    }
    _allowExitScan = inv.allowExitScan;
    startDateTime = inv.startDateTime;
    endDateTime = inv.endDateTime;
    startTimeValue = inv.startDateTime;
    endTimeValue = inv.endDateTime;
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
          appBar: CustomAppBar(title: 'RECREATE INVITE', subtitle: 'Renew guest access'),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Form(
                        key: formkey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InviteFormBody(
                              showDurationWidget: showDurationWidget,
                              durationList: durationList,
                              durationError: durationError,
                              nopvalues: nopvalues,
                              noplabels: noplabels,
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
                            ),

                            const SizedBox(height: 16),

                            // Allow exit scan toggle
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 4),
                                title: Text(
                                  'Allow exit scan',
                                  style: TextStyle(
                                    fontSize: 11.rf,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  'Let your guest use this code to leave the estate',
                                  style: TextStyle(
                                    fontSize: 9.rf,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                trailing: CustomSwitch(
                                  value: _allowExitScan,
                                  onChanged: (v) => setState(() => _allowExitScan = v),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // ── CTA ──────────────────────────────────────────────────────
                  Container(
                    color: AppColors.bgBase,
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + MediaQuery.paddingOf(context).bottom),
                    child: InviteCTA(
                      label: 'Recreate Invite',
                      onTap: () {
                        closeKeyboard(context);
                        if (showDurationWidget) {
                          setState(() => durationError = duration.isEmpty);
                          if (formkey.currentState!.validate() && !durationError) {
                            inviteNotifier.createInvitation(
                              Invite(
                                inviteId: '',
                                duration: duration,
                                userCount: nopvalues.end.toInt(),
                                guestName: guestName.text,
                                startDateTime: DateTime.now(),
                                endDateTime: addTimeToCurrent(duration),
                                type: widget.invite.type,
                                limitCount: _allowExitScan ? 2 : 1,
                                userId: widget.invite.userId,
                                noteToGate: noteToGate.text,
                                estateId: widget.invite.estateId,
                                createdAt: DateTime.now(),
                                allowExitScan: _allowExitScan,
                              ),
                              context, ref,
                            );
                          }
                        } else {
                          if (formkey.currentState!.validate()) {
                            inviteNotifier.createInvitation(
                              Invite(
                                inviteId: '',
                                duration: null,
                                userCount: nopvalues.end.toInt(),
                                guestName: guestName.text,
                                startDateTime: DateTime(startDateTime.year, startDateTime.month, startDateTime.day, startTimeValue.hour, startTimeValue.minute),
                                endDateTime: DateTime(endDateTime.year, endDateTime.month, endDateTime.day, endTimeValue.hour, endTimeValue.minute),
                                type: widget.invite.type,
                                limitCount: _allowExitScan ? 2 : 1,
                                userId: widget.invite.userId,
                                noteToGate: noteToGate.text,
                                estateId: widget.invite.estateId,
                                createdAt: DateTime.now(),
                                allowExitScan: _allowExitScan,
                              ),
                              context, ref,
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
        if (inviteState.invitationLoadingState == InvitationLoadingState.loading) const LoadingWidget(),
      ],
    );
  }
}
