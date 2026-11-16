// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/duration_model.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_switch.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/widget/invite_form_helpers.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' show closeKeyboard;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

/// Edit screen for a **multiple** invitation — pre-populated from the existing
/// [Invite] and supports editing guest names, date/time or duration, exit scan,
/// and gate note.
class EditMultipleInvite extends ConsumerStatefulWidget {
  final Invite invite;
  final bool isRecreating;
  const EditMultipleInvite({
    super.key,
    required this.invite,
    this.isRecreating = false,
  });

  @override
  ConsumerState<EditMultipleInvite> createState() => _EditMultipleInviteState();
}

class _EditMultipleInviteState extends ConsumerState<EditMultipleInvite>
    with TickerProviderStateMixin {
  // ── Duration list ────────────────────────────────────────────────────────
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
  late String duration;
  final formkey = GlobalKey<FormState>();
  late bool showDurationWidget;

  late DateTime startDateTime;
  late DateTime endDateTime;
  late bool _allowExitScan;

  late double guestCount;
  late List<TextEditingController> guestControllers;

  final startDate = TextEditingController();
  final endtDate = TextEditingController();
  final noteToGate = TextEditingController();
  final startTime = TextEditingController();
  final endTime = TextEditingController();
  late DateTime endTimeValue;
  late DateTime startTimeValue;

  @override
  void initState() {
    super.initState();
    final inv = widget.invite;

    // Pre-populate from existing invite
    _allowExitScan = inv.allowExitScan;
    noteToGate.text = inv.noteToGate;

    // Guest list
    final guests = inv.guests ?? [];
    guestCount = guests.isEmpty ? 1 : guests.length.toDouble();
    guestControllers = guests.isEmpty
        ? [TextEditingController()]
        : guests.map((g) => TextEditingController(text: g.name)).toList();

    // Mode: duration-based or date-range
    if (inv.duration != null && inv.duration!.isNotEmpty) {
      showDurationWidget = true;
      duration = inv.duration!;
      for (var d in durationList) {
        if (d.duration == duration) d.selected = true;
      }
    } else {
      showDurationWidget = false;
      duration = '';
      startDateTime = inv.startDateTime;
      endDateTime = inv.endDateTime;
      startTimeValue = inv.startDateTime;
      endTimeValue = inv.endDateTime;
      startDate.text = DateFormat('dd-MM-yyyy').format(inv.startDateTime);
      endtDate.text = DateFormat('dd-MM-yyyy').format(inv.endDateTime);
      startTime.text = _formatTime(inv.startDateTime);
      endTime.text = _formatTime(inv.endDateTime);
    }
  }

  /// Formats a DateTime's time portion as "h:mm AM/PM" without needing a context.
  static String _formatTime(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour < 12 ? 'AM' : 'PM';
    return '$h:$m $period';
  }

  @override
  void dispose() {
    startDate.dispose();
    for (var c in guestControllers) c.dispose();
    endtDate.dispose();
    noteToGate.dispose();
    startTime.dispose();
    endTime.dispose();
    super.dispose();
  }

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
  Widget build(BuildContext context) {
    final inviteNotifier = ref.read(invitationControllerProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
        title: widget.isRecreating ? 'RECREATE INVITE' : 'EDIT INVITATION',
        subtitle: widget.isRecreating
            ? 'Renew group guest access'
            : 'Update your multiple invite',
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Form(
                    key: formkey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),

                        // ── Number of guests ────────────────────────────
                        Text.rich(TextSpan(children: [
                          TextSpan(
                              text: 'Number of Guests: ',
                              style: AppTextStyles.titleRegular),
                          TextSpan(
                              text: '${guestCount.toInt()} persons',
                              style: AppTextStyles.subtitleRegular),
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

                        // ── Guest names ──────────────────────────────────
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

                        // ── Date-time / Duration picker ──────────────────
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

                        // ── Mode toggle ──────────────────────────────────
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
                          },
                        ),
                        const SizedBox(height: 16),

                        // ── Allow exit scan toggle ────────────────────────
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
                              style: AppTextStyles.titleRegular,
                            ),
                            subtitle: Text(
                              'Let your guests use this code to leave the estate',
                              style: AppTextStyles.subtitleRegular,
                            ),
                            trailing: CustomSwitch(
                              value: _allowExitScan,
                              onChanged: (v) =>
                                  setState(() => _allowExitScan = v),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        AppTextFormField(
                          minLines: 5,
                          title: 'Note to Gate',
                          hint: 'You can leave a note here for the gate',
                          controller: noteToGate,
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Save CTA ───────────────────────────────────────────────
              Container(
                color: AppColors.bgBase,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: SafeArea(
                  child: InviteCTA(
                    label: widget.isRecreating ? 'Recreate Invite' : 'Save Changes',
                    onTap: () {
                      closeKeyboard(context);
                      if (showDurationWidget) {
                        setState(() => durationError = duration.isEmpty);
                        if (formkey.currentState!.validate() && !durationError) {
                          if (widget.isRecreating) {
                            inviteNotifier.createInvitation(
                              Invite(
                                inviteId: '',
                                duration: duration,
                                userCount: guestCount.toInt(),
                                guestName: guestControllers.first.text,
                                startDateTime: DateTime.now(),
                                endDateTime: addTimeToCurrent(duration),
                                type: widget.invite.type,
                                limitCount: _allowExitScan
                                    ? guestCount.toInt() * 2
                                    : guestCount.toInt(),
                                userId: widget.invite.userId,
                                noteToGate: noteToGate.text,
                                estateId: widget.invite.estateId,
                                createdAt: DateTime.now(),
                                allowExitScan: _allowExitScan,
                                guests: guestControllers
                                    .map((c) => InviteGuest(
                                        id: const Uuid().v4(), name: c.text))
                                    .toList(),
                              ),
                              context,
                              ref,
                            );
                          } else {
                            final updated = widget.invite.copyWith(
                              duration: duration,
                              userCount: guestCount.toInt(),
                              guestName: guestControllers.first.text,
                              startDateTime: DateTime.now(),
                              endDateTime: addTimeToCurrent(duration),
                              limitCount: _allowExitScan
                                  ? guestCount.toInt() * 2
                                  : guestCount.toInt(),
                              noteToGate: noteToGate.text,
                              allowExitScan: _allowExitScan,
                              guests: guestControllers
                                  .map((c) => InviteGuest(
                                      id: const Uuid().v4(), name: c.text))
                                  .toList(),
                            );
                            inviteNotifier.updateInvitation(updated, context);
                          }
                        }
                      } else {
                        if (formkey.currentState!.validate()) {
                          if (widget.isRecreating) {
                            inviteNotifier.createInvitation(
                              Invite(
                                inviteId: '',
                                duration: null,
                                userCount: guestCount.toInt(),
                                guestName: guestControllers.first.text,
                                startDateTime: DateTime(
                                  startDateTime.year,
                                  startDateTime.month,
                                  startDateTime.day,
                                  startTimeValue.hour,
                                  startTimeValue.minute,
                                ),
                                endDateTime: DateTime(
                                  endDateTime.year,
                                  endDateTime.month,
                                  endDateTime.day,
                                  endTimeValue.hour,
                                  endTimeValue.minute,
                                ),
                                type: widget.invite.type,
                                limitCount: _allowExitScan
                                    ? guestCount.toInt() * 2
                                    : guestCount.toInt(),
                                userId: widget.invite.userId,
                                noteToGate: noteToGate.text,
                                estateId: widget.invite.estateId,
                                createdAt: DateTime.now(),
                                allowExitScan: _allowExitScan,
                                guests: guestControllers
                                    .map((c) => InviteGuest(
                                        id: const Uuid().v4(), name: c.text))
                                    .toList(),
                              ),
                              context,
                              ref,
                            );
                          } else {
                            final updated = widget.invite.copyWith(
                              duration: null,
                              userCount: guestCount.toInt(),
                              guestName: guestControllers.first.text,
                              startDateTime: DateTime(
                                startDateTime.year,
                                startDateTime.month,
                                startDateTime.day,
                                startTimeValue.hour,
                                startTimeValue.minute,
                              ),
                              endDateTime: DateTime(
                                endDateTime.year,
                                endDateTime.month,
                                endDateTime.day,
                                endTimeValue.hour,
                                endTimeValue.minute,
                              ),
                              limitCount: _allowExitScan
                                  ? guestCount.toInt() * 2
                                  : guestCount.toInt(),
                              noteToGate: noteToGate.text,
                              allowExitScan: _allowExitScan,
                              guests: guestControllers
                                  .map((c) => InviteGuest(
                                      id: const Uuid().v4(), name: c.text))
                                  .toList(),
                            );
                            inviteNotifier.updateInvitation(updated, context);
                          }
                        }
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
