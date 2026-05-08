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
import 'package:filter_housing_management_app/src/modules/invitations/view/circle_shape.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:pinput/pinput.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sizer/sizer.dart';

// ── Shared SliderThemeData (replaces global themeData) ─────────────────────────

final inviteSliderTheme = SliderThemeData(
  rangeThumbShape: const CircleThumbShape(thumbRadius: 10),
  thumbColor: AppColors.teal,
  overlayColor: AppColors.teal.withOpacity(0.15),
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

  static OutlineInputBorder _border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color));

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 11.rf,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary)),
        SizedBox(height: 0.5.h),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: TextFormField(
            controller: controller,
            style: TextStyle(
                fontSize: 12.rf,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              suffixIcon: suffixIcon,
              enabled: false,
              filled: true,
              fillColor: AppColors.surface,
              hintText: hint,
              hintStyle:
                  TextStyle(fontSize: 11.rf, color: AppColors.textSecondary),
              errorStyle:
                  TextStyle(fontSize: 10.rf, color: AppColors.statusError),
              errorMaxLines: 2,
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.8.h),
              enabledBorder: _border(AppColors.border),
              disabledBorder: _border(AppColors.border),
              focusedBorder: _border(AppColors.teal),
              errorBorder: _border(AppColors.statusError),
              focusedErrorBorder: _border(AppColors.statusError),
            ),
            validator: validator,
          ),
        ),
      ],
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
                fontSize: 11.rf,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary)),
        SizedBox(height: 0.5.h),
        Container(
          height: 5.5.h,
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
                                  color: AppColors.teal.withOpacity(0.25),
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
          SizedBox(height: 0.4.h),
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
        SizedBox(width: 2.w),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 6.5.h,
        decoration: BoxDecoration(
          gradient: LinearGradient(
              colors: [AppColors.teal, AppColors.tealDark],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Text(label,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Colors.white)),
        ),
      ),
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
    builder: (_) => Container(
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
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.tealLight,
                      border: Border.all(
                          color: AppColors.teal.withOpacity(0.3), width: 2),
                    ),
                    child: Icon(Icons.check_circle_rounded,
                        size: 44, color: AppColors.teal),
                  ),
                  SizedBox(height: 2.h),
                  Text(title,
                      style: TextStyle(
                          fontSize: 15.rf,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary)),
                  SizedBox(height: 0.8.h),
                  Text(subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 11.rf,
                          color: AppColors.textSecondary,
                          height: 1.5)),
                  SizedBox(height: 3.h),
                  actions,
                  SizedBox(height: 1.h),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ── Shared date/time 2×2 grid ──────────────────────────────────────────────────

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
              final d = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime(DateTime.now().year + 10));
              if (d != null) onStartDatePicked(d);
            },
            validator: (v) => v!.isEmpty ? 'Start date can not be empty' : null,
          )),
          SizedBox(width: 3.w),
          Expanded(
              child: InviteFormField(
            label: 'Start Time',
            hint: '00:00 am',
            controller: startTime,
            suffixIcon: const Icon(CupertinoIcons.clock, size: 18),
            onTap: () async {
              final t = await showTimePicker(
                  context: context, initialTime: TimeOfDay.now());
              if (t != null) onStartTimePicked(t);
            },
            validator: (v) => v!.isEmpty ? 'Start time can not be empty' : null,
          )),
        ]),
        SizedBox(height: 1.5.h),
        Row(children: [
          Expanded(
              child: InviteFormField(
            label: 'End Date',
            hint: 'dd/mm/yy',
            controller: endDate,
            suffixIcon: const Icon(Icons.calendar_month, size: 18),
            onTap: () async {
              final d = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime(DateTime.now().year + 10));
              if (d != null) onEndDatePicked(d);
            },
            validator: (v) => v!.isEmpty ? 'End date can not be empty' : null,
          )),
          SizedBox(width: 3.w),
          Expanded(
              child: InviteFormField(
            label: 'End Time',
            hint: '00:00 am',
            controller: endTime,
            suffixIcon: const Icon(CupertinoIcons.clock, size: 20),
            onTap: () async {
              final t = await showTimePicker(
                  context: context, initialTime: TimeOfDay.now());
              if (t != null) onEndTimePicked(t);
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
        SizedBox(height: 2.h),

        ModeToggleLink(showDuration: showDurationWidget, onTap: onToggleMode),
        SizedBox(height: 2.h),

        // PersonsCountLabel(values: nopvalues),
        // SizedBox(height: 0.5.h),
        // SliderTheme(
        //   data: inviteSliderTheme,
        //   child: RangeSlider(
        //     divisions: 10,
        //     min: 0,
        //     max: 10,
        //     values: nopvalues,
        //     labels: noplabels,
        //     onChanged: onNopChanged,
        //   ),
        // ),

        if (showNoteField) ...[
          SizedBox(height: 2.h),
          AppTextFormField(
              minLines: 5,
              title: 'Note to Gate',
              hint: 'You can leave a note here for the gate',
              controller: noteToGate),
          SizedBox(height: 2.h),
        ],
      ],
    );
  }
}

// ── Date/time 2×2 grid ─────────────────────────────────────────────────────────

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
              final d = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime(DateTime.now().year + 10));
              if (d != null) onStartDatePicked(d);
            },
            validator: (v) => v!.isEmpty ? 'Start date can not be empty' : null,
          )),
          SizedBox(width: 3.w),
          Expanded(
              child: InviteFormField(
            label: 'Start Time',
            hint: '00:00 am',
            controller: startTime,
            suffixIcon: const Icon(CupertinoIcons.clock, size: 18),
            onTap: () async {
              final t = await showTimePicker(
                  context: context, initialTime: TimeOfDay.now());
              if (t != null) onStartTimePicked(t);
            },
            validator: (v) => v!.isEmpty ? 'Start time can not be empty' : null,
          )),
        ]),
        SizedBox(height: 1.5.h),
        Row(children: [
          Expanded(
              child: InviteFormField(
            label: 'End Date',
            hint: 'dd/mm/yy',
            controller: endDate,
            suffixIcon: const Icon(Icons.calendar_month, size: 18),
            onTap: () async {
              final d = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime(DateTime.now().year + 10));
              if (d != null) onEndDatePicked(d);
            },
            validator: (v) => v!.isEmpty ? 'End date can not be empty' : null,
          )),
          SizedBox(width: 3.w),
          Expanded(
              child: InviteFormField(
            label: 'End Time',
            hint: '00:00 am',
            controller: endTime,
            suffixIcon: const Icon(CupertinoIcons.clock, size: 18),
            onTap: () async {
              final t = await showTimePicker(
                  context: context, initialTime: TimeOfDay.now());
              if (t != null) onEndTimePicked(t);
            },
            validator: (v) => v!.isEmpty ? 'End time can not be empty' : null,
          )),
        ]),
      ],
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

              // Success icon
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
              Text('Invite Created Successfully',
                  style: TextStyle(
                      fontSize: 14.rf,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
              SizedBox(height: 0.8.h),
              Text('Your invitation code is',
                  style: TextStyle(
                      fontSize: 11.rf, color: AppColors.textSecondary)),
              SizedBox(height: 2.h),

              // Code PIN display
              Pinput(
                length: 6,
                enabled: false,
                controller: TextEditingController(text: inviteCode.code),
                defaultPinTheme: PinTheme(
                  width: 13.w,
                  height: 6.5.h,
                  textStyle: TextStyle(
                    fontSize: 16.rf,
                    fontWeight: FontWeight.w800,
                    color: AppColors.teal,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.tealLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.teal.withOpacity(0.3)),
                  ),
                ),
              ),
              SizedBox(height: 2.h),

              // Copy & Share actions
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                CodeIconBtn(
                  icon: Icons.copy_rounded,
                  onTap: () =>
                       Clipboard.setData(ClipboardData(text: inviteCode.code)).then(
                            (_) => showSuccessSnack(
                                context: context, message: 'Copied to clipboard'),
                          ),
                ),
                SizedBox(width: 3.w),
                SvgIconBtn(
                  asset: 'assets/icons/share_icon.svg',
                  onTap: () => Share.share(
                    '${userData.name} Has invited you to ${userData.address} on ${invite.startDateTime.formatDateMMMDYYY()} between ${invite.startDateTime.getTimeInAmAndPm()} and ${invite.endDateTime.getTimeInAmAndPm()} and your invite code is ${inviteCode.code}. Learn more on\nhttps://www.filterems.com',
                  ),
                ),
              ]),
              SizedBox(height: 3.h),
            ],
          ),
        ),
      ),
    ),
  ).then((_) => onDismiss?.call());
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
