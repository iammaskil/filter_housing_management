import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Reminder offsets available to the user.
class ReminderOption {
  final String label;
  final String sublabel;
  final Duration offset;
  const ReminderOption({
    required this.label,
    required this.sublabel,
    required this.offset,
  });
}

const List<ReminderOption> kReminderOptions = [
  ReminderOption(label: '10 minutes', sublabel: 'before meeting starts', offset: Duration(minutes: 10)),
  ReminderOption(label: '15 minutes', sublabel: 'before meeting starts', offset: Duration(minutes: 15)),
  ReminderOption(label: '30 minutes', sublabel: 'before meeting starts', offset: Duration(minutes: 30)),
  ReminderOption(label: '1 hour',     sublabel: 'before meeting starts', offset: Duration(hours: 1)),
  ReminderOption(label: '2 hours',    sublabel: 'before meeting starts', offset: Duration(hours: 2)),
  ReminderOption(label: '1 day',      sublabel: 'before meeting starts', offset: Duration(days: 1)),
];

class MeetingReminderService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<bool> _init(BuildContext context) async {
    if (_initialized) return true;

    tz_data.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    final ok = await _plugin.initialize(initSettings);
    if (ok != true) return false;

    if (Platform.isAndroid) {
      final androidPlugin =
          _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();
    }

    _initialized = true;
    return true;
  }

  static Future<bool> scheduleReminder({
    required BuildContext context,
    required String meetingId,
    required String topic,
    required DateTime meetingStart,
    required Duration offset,
  }) async {
    final fireAt = meetingStart.subtract(offset);
    if (fireAt.isBefore(DateTime.now())) return false;

    final ready = await _init(context);
    if (!ready) return false;

    final tzFireAt = tz.TZDateTime.from(fireAt, tz.local);

    const androidDetails = AndroidNotificationDetails(
      'meeting_reminders',
      'Meeting Reminders',
      channelDescription: 'Reminders for upcoming meetings',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final notifId = meetingId.hashCode.abs() % 100000;

    await _plugin.zonedSchedule(
      notifId,
      '📅 Meeting Starting Soon',
      '$topic starts in ${_offsetLabel(offset)}',
      tzFireAt,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      // Required in flutter_local_notifications v17 (housing app version)
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
    return true;
  }

  static String _offsetLabel(Duration d) {
    if (d.inDays >= 1) return '${d.inDays} day${d.inDays > 1 ? 's' : ''}';
    if (d.inHours >= 1) return '${d.inHours} hour${d.inHours > 1 ? 's' : ''}';
    return '${d.inMinutes} minute${d.inMinutes > 1 ? 's' : ''}';
  }
}

Future<bool> showReminderPicker({
  required BuildContext context,
  required String meetingId,
  required String topic,
  required DateTime meetingStart,
}) async {
  final result = await showModalBottomSheet<ReminderOption>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _ReminderPickerSheet(
      meetingTopic: topic,
      meetingStart: meetingStart,
    ),
  );
  if (result == null) return false;

  final ok = await MeetingReminderService.scheduleReminder(
    context: context,
    meetingId: meetingId,
    topic: topic,
    meetingStart: meetingStart,
    offset: result.offset,
  );
  return ok;
}

class _ReminderPickerSheet extends StatelessWidget {
  final String meetingTopic;
  final DateTime meetingStart;
  const _ReminderPickerSheet({
    required this.meetingTopic,
    required this.meetingStart,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final available = kReminderOptions
        .where((o) => meetingStart.subtract(o.offset).isAfter(now))
        .toList();

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: Color(0xFFEBFAF9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.notifications_active_rounded,
                          color: Color(0xFF0D9488),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Set Reminder',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'How early do you want to be reminded?',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: theme.dividerColor),
                const SizedBox(height: 8),
                if (available.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No reminder options available — the meeting starts too soon.',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  ...available.map((opt) => _ReminderOptionTile(
                        option: opt,
                        onTap: () => Navigator.pop(context, opt),
                      )),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReminderOptionTile extends StatelessWidget {
  final ReminderOption option;
  final VoidCallback onTap;
  const _ReminderOptionTile({required this.option, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFEBFAF9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.alarm_rounded,
                color: Color(0xFF0D9488),
                size: 18,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    option.sublabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
