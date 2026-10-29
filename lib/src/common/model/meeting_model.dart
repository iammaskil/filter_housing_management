// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

class Meeting {
  final String topic;
  final String createdAt;
  final String meetingId;
  final String startDate;
  final String startTime;
  final String duration;
  final String venue;
  final String meetingSummary;
  final String estateId;
  final bool isStarted;
  final String? startedAt;
  final List<String>? attendedUids;
  final bool hasAttendanceSaved;

  Meeting({
    required this.topic,
    required this.createdAt,
    required this.meetingId,
    required this.startDate,
    required this.startTime,
    required this.duration,
    required this.venue,
    required this.meetingSummary,
    required this.estateId,
    this.isStarted = false,
    this.startedAt,
    this.attendedUids,
    this.hasAttendanceSaved = false,
  });

  Meeting copyWith({
    String? topic,
    String? startDate,
    String? createdAt,
    String? startTime,
    String? duration,
    String? venue,
    String? meetingSummary,
    String? meetingId,
    String? estateId,
    bool? isStarted,
    String? startedAt,
    List<String>? attendedUids,
    bool? hasAttendanceSaved,
  }) {
    return Meeting(
      createdAt: createdAt ?? this.createdAt,
      meetingId: meetingId ?? this.meetingId,
      topic: topic ?? this.topic,
      startDate: startDate ?? this.startDate,
      startTime: startTime ?? this.startTime,
      duration: duration ?? this.duration,
      venue: venue ?? this.venue,
      meetingSummary: meetingSummary ?? this.meetingSummary,
      estateId: estateId ?? this.estateId,
      isStarted: isStarted ?? this.isStarted,
      startedAt: startedAt ?? this.startedAt,
      attendedUids: attendedUids ?? this.attendedUids,
      hasAttendanceSaved: hasAttendanceSaved ?? this.hasAttendanceSaved,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'created_at': createdAt,
      'topic': topic,
      'start_date': startDate,
      'start_time': startTime,
      'duration': duration,
      'venue': venue,
      'meeting_summary': meetingSummary,
      'meeting_id': meetingId,
      'estate_id': estateId,
      'is_started': isStarted,
      if (startedAt != null) 'started_at': startedAt,
      if (attendedUids != null) 'attended_uids': attendedUids,
      'has_attendance_saved': hasAttendanceSaved,
    };
  }

  factory Meeting.fromMap(Map<String, dynamic> map) {
    return Meeting(
      createdAt: map['created_at'] as String,
      meetingId: map['meeting_id'] as String,
      topic: map['topic'] as String,
      startDate: map['start_date'] as String,
      startTime: map['start_time'] as String,
      duration: map['duration'] as String,
      venue: map['venue'] as String,
      meetingSummary: map['meeting_summary'] as String,
      estateId: map['estate_id'] as String,
      isStarted: (map['is_started'] as bool?) ?? false,
      startedAt: map['started_at'] as String?,
      attendedUids: (map['attended_uids'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
      hasAttendanceSaved: (map['has_attendance_saved'] as bool?) ?? false,
    );
  }

  String toJson() => json.encode(toMap());

  factory Meeting.fromJson(String source) =>
      Meeting.fromMap(json.decode(source) as Map<String, dynamic>);

  /// Parses meeting start date and time string into a DateTime
  DateTime? get startDateTime {
    try {
      final date = DateTime.tryParse(startDate);
      if (date == null) return null;
      final upper = startTime.trim().toUpperCase();
      final isPm = upper.contains('PM');
      final isAm = upper.contains('AM');
      final match = RegExp(r'(\d+):(\d+)').firstMatch(upper);
      if (match == null) return date;
      int h = int.tryParse(match.group(1) ?? '0') ?? 0;
      final m = int.tryParse(match.group(2) ?? '0') ?? 0;
      if (isPm && h < 12) h += 12;
      if (isAm && h == 12) h = 0;
      return DateTime(date.year, date.month, date.day, h, m);
    } catch (_) {
      return DateTime.tryParse(startDate);
    }
  }

  /// Parses meeting duration string (e.g. "30M", "1HR") into a Duration
  Duration get durationParsed {
    try {
      final upper = duration.trim().toUpperCase();
      if (upper.endsWith('HR')) {
        final h = int.tryParse(upper.replaceAll('HR', '').trim()) ?? 1;
        return Duration(hours: h);
      }
      final m = int.tryParse(upper.replaceAll('M', '').trim()) ?? 60;
      return Duration(minutes: m);
    } catch (_) {
      return const Duration(hours: 1);
    }
  }

  /// Whether the meeting end time has passed
  bool get hasEnded {
    final start = startDateTime;
    if (start == null) return false;
    final end = start.add(durationParsed);
    return DateTime.now().isAfter(end);
  }

  /// Whether the meeting is currently in progress:
  /// It must have been marked started, and has not yet passed its end time.
  bool get isInProgress => isStarted && !hasEnded;

  @override
  String toString() {
    return 'Meeting(topic: $topic, startDate: $startDate, startTime: $startTime, duration: $duration, venue: $venue, isStarted: $isStarted, hasAttendanceSaved: $hasAttendanceSaved)';
  }

  @override
  bool operator ==(covariant Meeting other) {
    if (identical(this, other)) return true;
    return other.topic == topic &&
        other.startDate == startDate &&
        other.startTime == startTime &&
        other.duration == duration &&
        other.venue == venue &&
        other.meetingSummary == meetingSummary &&
        other.isStarted == isStarted &&
        other.hasAttendanceSaved == hasAttendanceSaved;
  }

  @override
  int get hashCode {
    return topic.hashCode ^
        startDate.hashCode ^
        startTime.hashCode ^
        duration.hashCode ^
        venue.hashCode ^
        meetingSummary.hashCode ^
        isStarted.hashCode ^
        hasAttendanceSaved.hashCode;
  }
}
