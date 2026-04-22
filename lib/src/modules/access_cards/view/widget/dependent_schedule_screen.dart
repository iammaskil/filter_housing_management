import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Data class returned by this screen.
// ─────────────────────────────────────────────────────────────────────────────

class DependentSchedule {
  /// 0 = Sun  1 = Mon  2 = Tue  3 = Wed  4 = Thu  5 = Fri  6 = Sat
  /// Empty list means every day is allowed.
  final List<int> allowedDays;

  /// 'HH:mm' 24-hour, e.g. '06:00'
  final String startTime;

  /// 'HH:mm' 24-hour, e.g. '18:00'
  final String endTime;

  const DependentSchedule({
    required this.allowedDays,
    required this.startTime,
    required this.endTime,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

class DependentScheduleScreen extends StatefulWidget {
  final String dependentName;

  /// Pre-fill for edit mode. Null when creating a new schedule.
  final DependentSchedule? initial;

  const DependentScheduleScreen({
    super.key,
    required this.dependentName,
    this.initial,
  });

  @override
  State<DependentScheduleScreen> createState() =>
      _DependentScheduleScreenState();
}

class _DependentScheduleScreenState extends State<DependentScheduleScreen>
    with SingleTickerProviderStateMixin {
  late Set<int> _selectedDays;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;

  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  static const _dayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  static const _dayShort = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  @override
  void initState() {
    super.initState();

    final init = widget.initial;
    if (init != null) {
      _selectedDays = Set<int>.from(init.allowedDays);
      _startTime = _parseTime(init.startTime);
      _endTime = _parseTime(init.endTime);
    } else {
      // Sensible defaults: Mon–Fri, 9 AM – 6 PM
      _selectedDays = {1, 2, 3, 4, 5};
      _startTime = const TimeOfDay(hour: 9, minute: 0);
      _endTime = const TimeOfDay(hour: 18, minute: 0);
    }

    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  TimeOfDay _parseTime(String hhmm) {
    final parts = hhmm.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _formatStorage(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String _formatDisplay(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }

  bool get _isValid {
    if (_selectedDays.isEmpty) return false;
    final startMins = _startTime.hour * 60 + _startTime.minute;
    final endMins = _endTime.hour * 60 + _endTime.minute;
    return endMins > startMins;
  }

  String get _previewText {
    final startMins = _startTime.hour * 60 + _startTime.minute;
    final endMins = _endTime.hour * 60 + _endTime.minute;

    String dayStr;
    if (_selectedDays.length == 7) {
      dayStr = 'Every day';
    } else if (_selectedDays.isEmpty) {
      return 'Select at least one day';
    } else {
      final sorted = _selectedDays.toList()..sort();
      dayStr = sorted.map((d) => _dayLabels[d]).join(', ');
    }

    if (endMins <= startMins) {
      return 'End time must be after start';
    }

    return '$dayStr  ·  ${_formatDisplay(_startTime)} – ${_formatDisplay(_endTime)}';
  }

  Future<void> _pickTime(bool isStart) async {
    final initial = isStart ? _startTime : _endTime;
    TimeOfDay picked = initial;
    bool confirmed = false;

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          height: 36.h,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 24,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Handle
              Container(
                width: 10.w,
                height: 0.5.h,
                margin: EdgeInsets.only(top: 1.5.h),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              SizedBox(height: 1.h),
              Text(
                isStart ? 'Start Time' : 'End Time',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 12.rf,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              Expanded(
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.time,
                  use24hFormat: false,
                  backgroundColor: Colors.transparent,
                  initialDateTime:
                      DateTime(2000, 1, 1, initial.hour, initial.minute),
                  onDateTimeChanged: (dt) =>
                      picked = TimeOfDay(hour: dt.hour, minute: dt.minute),
                  itemExtent: 42,
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(5.w, 0, 5.w, 3.h),
                child: GestureDetector(
                  onTap: () {
                    confirmed = true;
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    height: 6.h,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        AppColors.primary,
                        AppColors.tealDark,
                      ]),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        'Confirm',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.rf,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (confirmed) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  void _apply() {
    if (!_isValid) return;
    Navigator.of(context).pop(DependentSchedule(
      allowedDays: _selectedDays.toList()..sort(),
      startTime: _formatStorage(_startTime),
      endTime: _formatStorage(_endTime),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
        title: widget.initial == null
            ? 'Add Schedule '
            : 'Edit Schedule ',
        subtitle: 'Restrict when ${widget.dependentName} can use their access card',
      ),

      body: FadeTransition(
        opacity: _fadeAnim,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding:
                    EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDaysSection(),
                    SizedBox(height: 3.h),
                    _buildTimeSection(),
                    SizedBox(height: 3.h),
                    _buildPreview(),
                    SizedBox(height: 2.h),
                  ],
                ),
              ),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  // ── Days Section ──────────────────────────────────────────────────────────

  Widget _buildDaysSection() {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel('ACTIVE DAYS'),
          SizedBox(height: 2.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) => _buildDayChip(i)),
          ),
          SizedBox(height: 2.h),
          Divider(color: AppColors.border, height: 1),
          SizedBox(height: 1.5.h),
          Row(
            children: [
              _QuickLink(
                label: 'All days',
                onTap: () =>
                    setState(() => _selectedDays = {0, 1, 2, 3, 4, 5, 6}),
              ),
              SizedBox(width: 4.w),
              _QuickLink(
                label: 'Mon – Fri',
                onTap: () => setState(() => _selectedDays = {1, 2, 3, 4, 5}),
              ),
              SizedBox(width: 4.w),
              _QuickLink(
                label: 'Weekends',
                onTap: () => setState(() => _selectedDays = {0, 6}),
              ),
              const Spacer(),
              _QuickLink(
                label: 'Clear',
                onTap: () => setState(() => _selectedDays = {}),
                isDestructive: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDayChip(int day) {
    final selected = _selectedDays.contains(day);
    return GestureDetector(
      onTap: () => setState(() {
        if (selected) {
          _selectedDays.remove(day);
        } else {
          _selectedDays.add(day);
        }
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 11.w,
        height: 11.w,
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  colors: [AppColors.primary, AppColors.tealDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: selected ? null : AppColors.bgBase,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 0 : 1.5,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            _dayShort[day],
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textSecondary,
              fontSize: 10.rf,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  // ── Time Section ──────────────────────────────────────────────────────────

  Widget _buildTimeSection() {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel('TIME WINDOW'),
          SizedBox(height: 2.h),
          Row(
            children: [
              Expanded(child: _buildTimeCard('FROM', _startTime, true)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 3.w),
                child: Icon(Icons.arrow_forward_rounded,
                    color: AppColors.primary, size: 5.w),
              ),
              Expanded(child: _buildTimeCard('TO', _endTime, false)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeCard(String label, TimeOfDay time, bool isStart) {
    return GestureDetector(
      onTap: () => _pickTime(isStart),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 4.w),
        decoration: BoxDecoration(
          color: AppColors.bgBase,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 8.rf,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            SizedBox(height: 0.5.h),
            Text(
              _formatDisplay(time),
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15.rf,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 0.5.h),
            Row(
              children: [
                Icon(Icons.edit_rounded,
                    color: AppColors.textSecondary, size: 3.w),
                SizedBox(width: 1.w),
                Text(
                  'Tap to change',
                  style: TextStyle(
                      color: AppColors.textSecondary, fontSize: 8.rf),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Preview ───────────────────────────────────────────────────────────────

  Widget _buildPreview() {
    final valid = _isValid;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.8.h),
      decoration: BoxDecoration(
        color: valid ? AppColors.tealLight : AppColors.bgBase,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: valid
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            valid
                ? Icons.check_circle_rounded
                : Icons.info_outline_rounded,
            color: valid ? AppColors.primary : AppColors.textSecondary,
            size: 5.w,
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Text(
              _previewText,
              style: TextStyle(
                color: valid ? AppColors.primary : AppColors.textSecondary,
                fontSize: 10.rf,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom Bar ──────────────────────────────────────────────────────────────

  Widget _buildBottomBar() {
    final isEdit = widget.initial != null;

    return Container(
      padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 3.5.h),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: _isValid ? _apply : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 6.5.h,
              decoration: BoxDecoration(
                gradient: _isValid
                    ? LinearGradient(
                        colors: [AppColors.primary, AppColors.tealDark],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      )
                    : null,
                color: _isValid ? null : AppColors.border,
                borderRadius: BorderRadius.circular(16),
                boxShadow: _isValid
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  isEdit ? 'Update Schedule' : 'Apply Schedule',
                  style: TextStyle(
                    color: _isValid ? Colors.white : AppColors.textSecondary,
                    fontSize: 13.rf,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ),
          if (isEdit) ...[
            SizedBox(height: 1.5.h),
            GestureDetector(
              onTap: () => Navigator.of(context).pop(
                const DependentSchedule(
                  allowedDays: [],
                  startTime: '00:00',
                  endTime: '00:00',
                ),
              ),
              child: Text(
                'Remove schedule restrictions',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10.rf,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  Widget _sectionLabel(String text) => Text(
        text,
        style: TextStyle(
          color: AppColors.textSecondary,
          fontSize: 9.rf,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Quick-link chip used in day selection row
// ─────────────────────────────────────────────────────────────────────────────

class _QuickLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const _QuickLink({
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          color: isDestructive
              ? AppColors.statusError.withValues(alpha: 0.8)
              : AppColors.primary,
          fontSize: 9.rf,
          fontWeight: FontWeight.w600,
          decoration: TextDecoration.underline,
          decorationColor: isDestructive
              ? AppColors.statusError.withValues(alpha: 0.5)
              : AppColors.primary.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
