// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class InviteGuest {
  final String id;
  final String name;
  DateTime? inTime;
  DateTime? outTime;
  /// True when the resident manually exited this guest (not via gate scan).
  bool isForceExited;

  InviteGuest({
    required this.id,
    required this.name,
    this.inTime,
    this.outTime,
    this.isForceExited = false,
  });

  InviteGuest copyWith({
    String? id,
    String? name,
    DateTime? inTime,
    DateTime? outTime,
    bool? isForceExited,
  }) {
    return InviteGuest(
      id: id ?? this.id,
      name: name ?? this.name,
      inTime: inTime ?? this.inTime,
      outTime: outTime ?? this.outTime,
      isForceExited: isForceExited ?? this.isForceExited,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'in_time': inTime != null ? Timestamp.fromDate(inTime!) : null,
      'out_time': outTime != null ? Timestamp.fromDate(outTime!) : null,
      'is_force_exited': isForceExited,
    };
  }

  factory InviteGuest.fromMap(Map<String, dynamic> map) {
    return InviteGuest(
      id: map['id'] as String,
      name: map['name'] as String,
      inTime: map['in_time'] != null
          ? (map['in_time'] as Timestamp).toDate()
          : null,
      outTime: map['out_time'] != null
          ? (map['out_time'] as Timestamp).toDate()
          : null,
      isForceExited: map['is_force_exited'] ?? false,
    );
  }

  @override
  bool operator ==(covariant InviteGuest other) {
    if (identical(this, other)) return true;
    return other.id == id &&
        other.name == name &&
        other.inTime == inTime &&
        other.outTime == outTime &&
        other.isForceExited == isForceExited;
  }

  @override
  int get hashCode =>
      id.hashCode ^ name.hashCode ^ inTime.hashCode ^ outTime.hashCode ^ isForceExited.hashCode;
}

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

  /// Actual timestamp when the guest physically entered (first code scan).
  DateTime? inTime;

  /// Actual timestamp when the guest physically left (second code scan).
  DateTime? outTime;

  /// Whether the guest is allowed to use the code a second time to exit.
  /// When false the guard cannot grant exit; the resident must enable it.
  bool allowExitScan;

  /// True when the resident manually exited this guest (not via gate scan).
  bool isForceExited;

  /// List of specific guests for Multiple invites.
  List<InviteGuest>? guests;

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
    this.inTime,
    this.outTime,
    this.allowExitScan = true,
    this.isForceExited = false,
    this.guests,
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
    DateTime? inTime,
    DateTime? outTime,
    bool? allowExitScan,
    bool? isForceExited,
    List<InviteGuest>? guests,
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
      inTime: inTime ?? this.inTime,
      outTime: outTime ?? this.outTime,
      allowExitScan: allowExitScan ?? this.allowExitScan,
      isForceExited: isForceExited ?? this.isForceExited,
      guests: guests ?? this.guests,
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
      'created_at': createdAt,
      'in_time': inTime != null ? Timestamp.fromDate(inTime!) : null,
      'out_time': outTime != null ? Timestamp.fromDate(outTime!) : null,
      'allow_exit_scan': allowExitScan,
      'is_force_exited': isForceExited,
      'guests': guests?.map((x) => x.toMap()).toList(),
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
      createdAt: (map['created_at'] as Timestamp).toDate(),
      inTime: map['in_time'] != null
          ? (map['in_time'] as Timestamp).toDate()
          : null,
      outTime: map['out_time'] != null
          ? (map['out_time'] as Timestamp).toDate()
          : null,
      allowExitScan: map['allow_exit_scan'] ?? true,
      isForceExited: map['is_force_exited'] ?? false,
      guests: map['guests'] != null
          ? List<InviteGuest>.from(
              (map['guests'] as List<dynamic>).map<InviteGuest?>(
                (x) => InviteGuest.fromMap(x as Map<String, dynamic>),
              ),
            )
          : null,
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
        other.createdAt == createdAt &&
        other.guests == guests;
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
        createdAt.hashCode ^
        guests.hashCode;
  }
}
