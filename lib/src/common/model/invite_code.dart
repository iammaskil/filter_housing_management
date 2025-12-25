// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

class InviteCode {
  final String id;
  final int count;
  final String inviteId;
  final bool stillValid;
  final String estateId;
  final String residentId;
  final String code;
  InviteCode({
    required this.count,
    required this.inviteId,
    required this.id,
    required this.stillValid,
    required this.estateId,
    required this.residentId,
    required this.code,
  });

  InviteCode copyWith({
    int? count,
    String? inviteId,
    String? id,
    bool? stillValid,
    String? estateId,
    String? residentId,
    String? code,
  }) {
    return InviteCode(
      count: count ?? this.count,
      inviteId: inviteId ?? this.inviteId,
      id: id ?? this.id,
      stillValid: stillValid ?? this.stillValid,
      estateId: estateId ?? this.estateId,
      residentId: residentId ?? this.residentId,
      code: code ?? this.code,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'invite_id': inviteId,
      'count': count,
      'id': id,
      'still_valid': stillValid,
      'estate_id': estateId,
      'resident_id': residentId,
      'code': code,
    };
  }

  factory InviteCode.fromMap(Map<String, dynamic> map) {
    return InviteCode(
      count: map['count'] as int,
      id: map['id'] as String,
      inviteId: map['invite_id'] as String,
      stillValid: map['still_valid'] as bool,
      estateId: map['estate_id'] as String,
      residentId: map['resident_id'] as String,
      code: map['code'] as String,
    );
  }

  String toJson() => json.encode(toMap());

  factory InviteCode.fromJson(String source) =>
      InviteCode.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'InviteCode(stillValid: $stillValid, estateId: $estateId, residentId: $residentId, code: $code)';
  }

  @override
  bool operator ==(covariant InviteCode other) {
    if (identical(this, other)) return true;

    return other.stillValid == stillValid &&
        other.estateId == estateId &&
        other.residentId == residentId &&
        other.code == code;
  }

  @override
  int get hashCode {
    return stillValid.hashCode ^
        estateId.hashCode ^
        residentId.hashCode ^
        code.hashCode;
  }
}
