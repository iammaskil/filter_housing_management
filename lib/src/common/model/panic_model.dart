// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

class PanicModel {
  final String uid;
  final String createdAt;
  final String panicId;
  final String estateId;
  PanicModel({
    required this.uid,
    required this.createdAt,
    required this.panicId,
    required this.estateId,
  });

  PanicModel copyWith({
    String? uid,
    String? createdAt,
    String? panicId,
    String? estateId,
  }) {
    return PanicModel(
      uid: uid ?? this.uid,
      createdAt: createdAt ?? this.createdAt,
      panicId: panicId ?? this.panicId,
      estateId: estateId ?? this.estateId,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'createdAt': createdAt,
      'panicId': panicId,
      'estateId': estateId,
    };
  }

  factory PanicModel.fromMap(Map<String, dynamic> map) {
    return PanicModel(
      uid: map['uid'] as String,
      createdAt: map['createdAt'] as String,
      panicId: map['panicId'] as String,
      estateId: map['estateId'] as String,
    );
  }

  String toJson() => json.encode(toMap());

  factory PanicModel.fromJson(String source) =>
      PanicModel.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'PanicModel(uid: $uid, createdAt: $createdAt, panicId: $panicId, estateId: $estateId)';
  }

  @override
  bool operator ==(covariant PanicModel other) {
    if (identical(this, other)) return true;
  
    return 
      other.uid == uid &&
      other.createdAt == createdAt &&
      other.panicId == panicId &&
      other.estateId == estateId;
  }

  @override
  int get hashCode {
    return uid.hashCode ^
      createdAt.hashCode ^
      panicId.hashCode ^
      estateId.hashCode;
  }
}
