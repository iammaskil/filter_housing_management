// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class InviteType {
  static String oneTime = 'one_time';
  static String multiple = 'multiple';
}

class Invite {
  String? duration;
  String inviteId;
  String guestName;
  DateTime createdAt;
  DateTime startDateTime;
  DateTime endDateTime;
  String type;
  int userCount;
  int limitCount;
  String userId;
  String noteToGate;
  String estateId;
  Invite({
    required this.duration,
    required this.userCount,
    required this.inviteId,
    required this.guestName,
    required this.startDateTime,
    required this.endDateTime,
    required this.type,
    required this.limitCount,
    required this.userId,
    required this.noteToGate,
    required this.estateId,
    required this.createdAt,
  });

  Invite copyWith({
    int? userCount,
    String? inviteId,
    String? duration,
    String? guestName,
    DateTime? startDateTime,
    DateTime? endDateTime,
    String? type,
    int? limitCount,
    String? userId,
    String? noteToGate,
    String? estateId,
    DateTime? createdAt,
  }) {
    return Invite(
      duration: duration ?? this.duration,
      userCount: userCount ?? this.userCount,
      inviteId: inviteId ?? this.inviteId,
      guestName: guestName ?? this.guestName,
      startDateTime: startDateTime ?? this.startDateTime,
      endDateTime: endDateTime ?? this.endDateTime,
      type: type ?? this.type,
      limitCount: limitCount ?? this.limitCount,
      userId: userId ?? this.userId,
      noteToGate: noteToGate ?? this.noteToGate,
      estateId: estateId ?? this.estateId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'duration': duration,
      'user_count': userCount,
      'invite_id': inviteId,
      'guest_name': guestName,
      'start_date_time': startDateTime,
      'end_date_time': endDateTime,
      'type': type,
      'limit_count': limitCount,
      'user_id': userId,
      'note_to_gate': noteToGate,
      'estate_id': estateId,
      'created_at': createdAt
    };
  }

  factory Invite.fromMap(Map<String, dynamic> map) {
    return Invite(
      duration: map['duration'],
      userCount: map['user_count'],
      inviteId: map['invite_id'],
      guestName: map['guest_name'],
      startDateTime: (map['start_date_time'] as Timestamp).toDate(),
      endDateTime: (map['end_date_time'] as Timestamp).toDate(),
      type: map['type'],
      limitCount: map['limit_count'],
      userId: map['user_id'],
      noteToGate: map['note_to_gate'],
      estateId: map['estate_id'],
      createdAt:  (map['created_at'] as Timestamp).toDate(),
    );
  }

  String toJson() => json.encode(toMap());

  factory Invite.fromJson(String source) =>
      Invite.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  bool operator ==(covariant Invite other) {
    if (identical(this, other)) return true;

    return other.inviteId == inviteId &&
        other.duration == duration &&
        other.guestName == guestName &&
        other.endDateTime == endDateTime &&
        other.startDateTime == startDateTime &&
        other.type == type &&
        other.limitCount == limitCount &&
        other.userId == userId &&
        other.noteToGate == noteToGate &&
        other.estateId == estateId &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return inviteId.hashCode ^
        guestName.hashCode ^
        duration.hashCode ^
        startDateTime.hashCode ^
        endDateTime.hashCode ^
        type.hashCode ^
        limitCount.hashCode ^
        userId.hashCode ^
        noteToGate.hashCode ^
        estateId.hashCode ^
        createdAt.hashCode;
  }
}
