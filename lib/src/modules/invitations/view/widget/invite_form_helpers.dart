// invite_form_helpers.dart
// Shared design tokens, SliderThemeData, and extracted form widgets
// used by OneTimeInvite, MultipleInviteScreen, RecreateInvite, EditOneTimeInvite.

import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/duration_model.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/circle_shape.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as Utils;
import 'package:intl/intl.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/widget/visitor_pass_card.dart';

// ── Shared SliderThemeData (replaces global themeData) ─────────────────────────

final inviteSliderTheme = SliderThemeData(
  rangeThumbShape: const CircleThumbShape(thumbRadius: 10),
  thumbColor: AppColors.teal,
  overlayColor: AppColors.teal.withValues(alpha: 0.15),
  overlayShape: const RoundSliderOverlayShape(overlayRadius: 20.0),
  tickMarkShape: const RoundSliderTickMarkShape(),
  activeTickMarkColor: AppColors.teal,
  inactiveTickMarkColor: Colors.white,
  valueIndicatorColor: AppColors.textPrimary,
  activeTrackColor: AppColors.teal,
  inactiveTrackColor: AppColors.border,
  trackHeight: 3,
);

// ── Tappable date/time field ───────────────────────────────────────────────────

class InviteFormField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final VoidCallback onTap;
  final Widget suffixIcon;
  final String? Function(String?)? validator;

  const InviteFormField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.onTap,
    required this.suffixIcon,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return AppTextFormField(
      title: label,
      titleStyle: TextStyle(
          fontSize: 10.rf,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: AppColors.textPrimary),
      controller: controller,
      hint: hint,
      readOnly: true,
      onTap: onTap,
      fillColor: AppColors.surface,
      suffixIcon: suffixIcon,
      validator: validator,
    );
  }
}

// ── Duration chip row ──────────────────────────────────────────────────────────

class DurationPicker extends StatelessWidget {
  final List<DurationModel> durationList;
  final bool showError;
  final void Function(int index) onSelect;

  const DurationPicker({
    super.key,
    required this.durationList,
    required this.showError,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Duration',
            style: TextStyle(
                fontSize: 10.rf,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: AppColors.textPrimary)),
        const SizedBox(height: 6),
        Container(
          height: 44,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.bgBase,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(durationList.length, (index) {
                final selected = durationList[index].selected;
                return GestureDetector(
                  onTap: () => onSelect(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 48,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.teal : Colors.transparent,
                      borderRadius: BorderRadius.circular(7),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                  color: AppColors.teal.withValues(alpha: 0.25),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2))
                            ]
                          : [],
                    ),
                    child: Center(
                      child: Text(
                        durationList[index].duration,
                        style: TextStyle(
                          fontSize: 11.rf,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color:
                              selected ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        if (showError) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text('Select a duration',
                style:
                    TextStyle(fontSize: 10.rf, color: AppColors.statusError)),
          ),
        ],
      ],
    );
  }
}

// ── Section label ──────────────────────────────────────────────────────────────

class InviteSectionLabel extends StatelessWidget {
  final String text;
  const InviteSectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
            width: 3,
            height: 13,
            decoration: BoxDecoration(
                color: AppColors.teal, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 8),
        Text(text,
            style: TextStyle(
                fontSize: 9.rf,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
                color: AppColors.textSecondary)),
      ],
    );
  }
}

// ── Primary CTA button ─────────────────────────────────────────────────────────

class InviteCTA extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const InviteCTA({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppButton.solid(
      text: label,
      onPressed: onTap,
    );
  }
}

// ── Toggle link ────────────────────────────────────────────────────────────────

class ModeToggleLink extends StatelessWidget {
  final bool showDuration;
  final VoidCallback onTap;

  const ModeToggleLink(
      {super.key, required this.showDuration, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: GestureDetector(
        onTap: onTap,
        child: Text(
          showDuration ? 'Custom Date' : 'Set Time Only',
          style: TextStyle(
              fontSize: 11.rf,
              fontWeight: FontWeight.w600,
              color: AppColors.teal),
        ),
      ),
    );
  }
}

// ── Persons count label (rich text) ───────────────────────────────────────────

// class PersonsCountLabel extends StatelessWidget {
//   final RangeValues values;
//   final String prefix;

//   const PersonsCountLabel(
//       {super.key, required this.values, this.prefix = 'Number of Persons'});

//   @override
//   Widget build(BuildContext context) {
//     return Text.rich(TextSpan(children: [
//       TextSpan(
//           text: '$prefix: ',
//           style: TextStyle(
//               fontSize: 11.rf,
//               fontWeight: FontWeight.w600,
//               color: AppColors.textPrimary)),
//       TextSpan(
//         text:
//             '${values.start.floor()} to ${values.end.floor()} persons expected',
//         style: TextStyle(
//             fontSize: 11.rf,
//             fontWeight: FontWeight.w400,
//             color: AppColors.textSecondary),
//       ),
//     ]));
//   }
// }

// ── Success bottom sheet (shared) ──────────────────────────────────────────────

void showInviteSuccessSheet({
  required BuildContext context,
  required String title,
  required String subtitle,
  required Widget actions,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                    margin: const EdgeInsets.only(top: 16, bottom: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: Column(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.tealLight,
                          border: Border.all(
                              color: AppColors.teal.withValues(alpha: 0.3),
                              width: 2),
                        ),
                        child: Icon(Icons.check_circle_rounded,
                            size: 44, color: AppColors.teal),
                      ),
                      const SizedBox(height: 16),
                      Text(title,
                          style: TextStyle(
                              fontSize: 15.rf,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 8),
                      Text(subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 11.rf,
                              color: AppColors.textSecondary,
                              height: 1.5)),
                      const SizedBox(height: 24),
                      actions,
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

// ── Shared date/time 2×2 grid ──────────────────────────────────────────────────

DateTime? _tryParseDate(String text) {
  if (text.trim().isEmpty) return null;
  try {
    return DateFormat('dd-MM-yyyy').parse(text.trim());
  } catch (_) {
    try {
      return DateFormat('dd/MM/yyyy').parse(text.trim());
    } catch (_) {
      return null;
    }
  }
}

int? _parseTimeMinutes(String text) {
  if (text.trim().isEmpty) return null;
  try {
    final dt = DateFormat.jm().parse(text.trim());
    return dt.hour * 60 + dt.minute;
  } catch (_) {
    try {
      final dt = DateFormat('HH:mm').parse(text.trim());
      return dt.hour * 60 + dt.minute;
    } catch (_) {
      return null;
    }
  }
}

class DateTimeSection extends StatelessWidget {
  final TextEditingController startDate, startTime, endDate, endTime;
  final void Function(DateTime) onStartDatePicked, onEndDatePicked;
  final void Function(TimeOfDay) onStartTimePicked, onEndTimePicked;

  const DateTimeSection({
    super.key,
    required this.startDate,
    required this.startTime,
    required this.endDate,
    required this.endTime,
    required this.onStartDatePicked,
    required this.onStartTimePicked,
    required this.onEndDatePicked,
    required this.onEndTimePicked,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(children: [
          Expanded(
              child: InviteFormField(
            label: 'Start Date',
            hint: 'dd/mm/yy',
            controller: startDate,
            suffixIcon: const Icon(Icons.calendar_month, size: 18),
            onTap: () async {
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);
              final parsed = _tryParseDate(startDate.text);
              final initial = (parsed != null && !parsed.isBefore(today)) ? parsed : today;
              final d = await showDatePicker(
                  context: context,
                  initialDate: initial,
                  firstDate: today,
                  lastDate: DateTime(now.year + 10));
              if (d != null) onStartDatePicked(d);
            },
            validator: (v) => v!.isEmpty ? 'Start date can not be empty' : null,
          )),
          const SizedBox(width: 12),
          Expanded(
              child: InviteFormField(
            label: 'Start Time',
            hint: '00:00 am',
            controller: startTime,
            suffixIcon: const Icon(CupertinoIcons.clock, size: 18),
            onTap: () async {
              final t = await showTimePicker(
                  context: context, initialTime: TimeOfDay.now());
              if (t != null) {
                final now = DateTime.now();
                final parsedStart = _tryParseDate(startDate.text);
                final isToday = parsedStart != null && Utils.isSameDay(parsedStart, now);
                if (isToday) {
                  final pickedMinutes = t.hour * 60 + t.minute;
                  final nowMinutes = now.hour * 60 + now.minute;
                  if (pickedMinutes < nowMinutes) {
                    showErrorSnack(
                      context: context,
                      errorMessage: 'Cannot select a time in the past for today',
                    );
                    return;
                  }
                }
                onStartTimePicked(t);
              }
            },
            validator: (v) => v!.isEmpty ? 'Start time can not be empty' : null,
          )),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
              child: InviteFormField(
            label: 'End Date',
            hint: 'dd/mm/yy',
            controller: endDate,
            suffixIcon: const Icon(Icons.calendar_month, size: 18),
            onTap: () async {
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);
              final parsedStart = _tryParseDate(startDate.text);
              final minEnd = (parsedStart != null && !parsedStart.isBefore(today))
                  ? parsedStart
                  : today;
              final parsedEnd = _tryParseDate(endDate.text);
              final initial = (parsedEnd != null && !parsedEnd.isBefore(minEnd))
                  ? parsedEnd
                  : minEnd;
              final d = await showDatePicker(
                  context: context,
                  initialDate: initial,
                  firstDate: minEnd,
                  lastDate: DateTime(now.year + 10));
              if (d != null) onEndDatePicked(d);
            },
            validator: (v) => v!.isEmpty ? 'End date can not be empty' : null,
          )),
          const SizedBox(width: 12),
          Expanded(
              child: InviteFormField(
            label: 'End Time',
            hint: '00:00 am',
            controller: endTime,
            suffixIcon: const Icon(CupertinoIcons.clock, size: 20),
            onTap: () async {
              final t = await showTimePicker(
                  context: context, initialTime: TimeOfDay.now());
              if (t != null) {
                final now = DateTime.now();
                final parsedEnd = _tryParseDate(endDate.text);
                final parsedStart = _tryParseDate(startDate.text);
                final isToday = (parsedEnd != null && Utils.isSameDay(parsedEnd, now)) ||
                    (parsedEnd == null && parsedStart != null && Utils.isSameDay(parsedStart, now));
                if (isToday) {
                  final pickedMin = t.hour * 60 + t.minute;
                  final nowMin = now.hour * 60 + now.minute;
                  if (pickedMin < nowMin) {
                    showErrorSnack(
                      context: context,
                      errorMessage: 'Cannot select a time in the past for today',
                    );
                    return;
                  }
                }
                if (parsedStart != null && parsedEnd != null && Utils.isSameDay(parsedStart, parsedEnd)) {
                  final startMin = _parseTimeMinutes(startTime.text);
                  if (startMin != null) {
                    final endMin = t.hour * 60 + t.minute;
                    if (endMin <= startMin) {
                      showErrorSnack(
                        context: context,
                        errorMessage: 'End time must be after start time',
                      );
                      return;
                    }
                  }
                }
                onEndTimePicked(t);
              }
            },
            validator: (v) => v!.isEmpty ? 'End time can not be empty' : null,
          )),
        ]),
      ],
    );
  }
}

// ── Shared form body (duration + date/time switch + slider + note) ─────────────

class InviteFormBody extends StatelessWidget {
  final bool showDurationWidget;
  final List<DurationModel> durationList;
  final bool durationError;
  final RangeValues nopvalues;
  final RangeLabels noplabels;
  final TextEditingController noteToGate;
  final TextEditingController startDate, startTime, endDate, endTime;
  final void Function(int) onDurationSelect;
  final void Function(DateTime) onStartDatePicked, onEndDatePicked;
  final void Function(TimeOfDay) onStartTimePicked, onEndTimePicked;
  final VoidCallback onToggleMode;
  final void Function(RangeValues) onNopChanged;
  final bool showNoteField;

  const InviteFormBody({
    super.key,
    required this.showDurationWidget,
    required this.durationList,
    required this.durationError,
    required this.nopvalues,
    required this.noplabels,
    required this.noteToGate,
    required this.startDate,
    required this.startTime,
    required this.endDate,
    required this.endTime,
    required this.onDurationSelect,
    required this.onStartDatePicked,
    required this.onStartTimePicked,
    required this.onEndDatePicked,
    required this.onEndTimePicked,
    required this.onToggleMode,
    required this.onNopChanged,
    this.showNoteField = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Duration or date/time
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: showDurationWidget
              ? DurationPicker(
                  key: const ValueKey('d'),
                  durationList: durationList,
                  showError: durationError,
                  onSelect: onDurationSelect)
              : _DateTimeGrid(
                  key: const ValueKey('dt'),
                  startDate: startDate,
                  startTime: startTime,
                  endDate: endDate,
                  endTime: endTime,
                  onStartDatePicked: onStartDatePicked,
                  onStartTimePicked: onStartTimePicked,
                  onEndDatePicked: onEndDatePicked,
                  onEndTimePicked: onEndTimePicked,
                ),
        ),
        const SizedBox(height: 16),

        ModeToggleLink(showDuration: showDurationWidget, onTap: onToggleMode),
        const SizedBox(height: 16),

        if (showNoteField) ...[
          const SizedBox(height: 16),
          AppTextFormField(
              minLines: 5,
              title: 'Note to Gate',
              hint: 'You can leave a note here for the gate',
              controller: noteToGate),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

// ── Date/time 2×2 grid (delegates to DateTimeSection) ─────────────────────────

class _DateTimeGrid extends StatelessWidget {
  final TextEditingController startDate, startTime, endDate, endTime;
  final void Function(DateTime) onStartDatePicked, onEndDatePicked;
  final void Function(TimeOfDay) onStartTimePicked, onEndTimePicked;

  const _DateTimeGrid({
    super.key,
    required this.startDate,
    required this.startTime,
    required this.endDate,
    required this.endTime,
    required this.onStartDatePicked,
    required this.onStartTimePicked,
    required this.onEndDatePicked,
    required this.onEndTimePicked,
  });

  @override
  Widget build(BuildContext context) {
    return DateTimeSection(
      startDate: startDate,
      startTime: startTime,
      endDate: endDate,
      endTime: endTime,
      onStartDatePicked: onStartDatePicked,
      onStartTimePicked: onStartTimePicked,
      onEndDatePicked: onEndDatePicked,
      onEndTimePicked: onEndTimePicked,
    );
  }
}

void showPinBottomSheet({
  required BuildContext context,
  required Invite invite,
  required InviteCode inviteCode,
  required WidgetRef ref,
  required EstateUser userData,
  VoidCallback? onDismiss,
}) {
  showVisitorPassBottomSheet(
    context: context,
    invite: invite,
    inviteCode: inviteCode,
    userData: userData,
    onDismiss: onDismiss,
  );
}

// ── showPinBottomSheet ─────────────────────────────────────────────────────────

class CodeIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const CodeIconBtn({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: AppColors.teal, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    );
  }
}

class SvgIconBtn extends StatelessWidget {
  final String asset;
  final VoidCallback onTap;
  const SvgIconBtn({super.key, required this.asset, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: AppColors.teal, borderRadius: BorderRadius.circular(8)),
        child:
            SvgPicture.asset(asset, color: Colors.white, width: 18, height: 18),
      ),
    );
  }
}
