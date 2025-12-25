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
        estateId: estateId ?? this.estateId);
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
      'estate_id': estateId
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
        estateId: map['estate_id'] as String);
  }

  String toJson() => json.encode(toMap());

  factory Meeting.fromJson(String source) =>
      Meeting.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'Meeting(topic: $topic, startDate: $startDate, startTime: $startTime, duration: $duration, venue: $venue, meetingSummary: $meetingSummary)';
  }

  @override
  bool operator ==(covariant Meeting other) {
    if (identical(this, other)) return true;

    return other.topic == topic &&
        other.startDate == startDate &&
        other.startTime == startTime &&
        other.duration == duration &&
        other.venue == venue &&
        other.meetingSummary == meetingSummary;
  }

  @override
  int get hashCode {
    return topic.hashCode ^
        startDate.hashCode ^
        startTime.hashCode ^
        duration.hashCode ^
        venue.hashCode ^
        meetingSummary.hashCode;
  }
}
