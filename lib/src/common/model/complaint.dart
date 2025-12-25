// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

abstract class StatusType {
  static const String pending = 'Pending';
  static const String acknowledged = 'Acknowledged';
}

class Complaint {
  String complaintId;
  String estateId;
  String userId;
  String subjectOfMatter;
  String status;
  DateTime updatedAt;
  DateTime createdAt;
  Complaint({
    required this.userId,
    required this.complaintId,
    required this.estateId,
    required this.subjectOfMatter,
    required this.status,
    required this.updatedAt,
    required this.createdAt,
  });

  Complaint copyWith({
    String? complaintId,
    String? estateId,
    String? subjectOfMatter,
    String? status,
    String? userId,
    DateTime? updatedAt,
    DateTime? createdAt,
  }) {
    return Complaint(
      userId: userId ?? this.userId,
      complaintId: complaintId ?? this.complaintId,
      estateId: estateId ?? this.estateId,
      subjectOfMatter: subjectOfMatter ?? this.subjectOfMatter,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'complaint_id': complaintId,
      'estate_id': estateId,
      'subject_of_matter': subjectOfMatter,
      'status': status,
      'updated_at': updatedAt,
      'created_at': createdAt,
      'user_id': userId,
    };
  }

  factory Complaint.fromMap(Map<String, dynamic> map) {
    return Complaint(
      userId: map['user_id'] as String,
      complaintId: map['complaint_id'] as String,
      estateId: map['estate_id'] as String,
      subjectOfMatter: map['subject_of_matter'] as String,
      status: map['status'] as String,
      updatedAt:(map['updated_at'] as Timestamp).toDate(),
      createdAt: (map['updated_at'] as Timestamp).toDate(),
    );
  }

  String toJson() => json.encode(toMap());

  factory Complaint.fromJson(String source) =>
      Complaint.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'Complaint(complaintId: $complaintId, estateId: $estateId, subjectOfMatter: $subjectOfMatter, status: $status, updatedAt: $updatedAt, createdAt: $createdAt)';
  }

  @override
  bool operator ==(covariant Complaint other) {
    if (identical(this, other)) return true;

    return other.complaintId == complaintId &&
        other.estateId == estateId &&
        other.subjectOfMatter == subjectOfMatter &&
        other.status == status &&
        other.updatedAt == updatedAt &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return complaintId.hashCode ^
        estateId.hashCode ^
        subjectOfMatter.hashCode ^
        status.hashCode ^
        updatedAt.hashCode ^
        createdAt.hashCode;
  }
}
