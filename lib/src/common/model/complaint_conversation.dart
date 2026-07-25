// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class ComplaintConversation {
  String id;
  String complaintId;
  DateTime createdAt;
  String message;
  String imageUrl;
  bool isManger;
  String uid;
  bool isRead;
  ComplaintConversation({
    required this.id,
    required this.complaintId,
    required this.createdAt,
    required this.message,
    required this.imageUrl,
    required this.isManger,
    required this.uid,
    this.isRead = false,
  });

  ComplaintConversation copyWith({
    String? id,
    DateTime? createdAt,
    String? message,
    String? complaintId,
    String? imageUrl,
    bool? isManger,
    String? uid,
    bool? isRead,
  }) {
    return ComplaintConversation(
      id: id ?? this.id,
      complaintId: complaintId ?? this.complaintId,
      createdAt: createdAt ?? this.createdAt,
      message: message ?? this.message,
      imageUrl: imageUrl ?? this.imageUrl,
      isManger: isManger ?? this.isManger,
      uid: uid ?? this.uid,
      isRead: isRead ?? this.isRead,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'message': message,
      'image_url': imageUrl,
      'is_manger': isManger,
      'uid': uid,
      'complaint_id': complaintId,
      'created_at': createdAt,
      'is_read': isRead,
    };
  }

  factory ComplaintConversation.fromMap(Map<String, dynamic> map) {
    return ComplaintConversation(
      complaintId: map['complaint_id'] as String,
      createdAt: (map['created_at'] as Timestamp).toDate(),
      id: map['id'] as String,
      message: map['message'] as String,
      imageUrl: map['image_url'] as String,
      isManger: map['is_manger'] as bool,
      uid: map['uid'] as String,
      isRead: map['is_read'] as bool? ?? true,
    );
  }

  String toJson() => json.encode(toMap());

  factory ComplaintConversation.fromJson(String source) =>
      ComplaintConversation.fromMap(
          json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'ComplaintCoversation(id: $id, created:$createdAt, $message, imageUrl: $imageUrl, isManger: $isManger, uid: $uid, isRead: $isRead)';
  }

  @override
  bool operator ==(covariant ComplaintConversation other) {
    if (identical(this, other)) return true;

    return other.id == id &&
        other.message == message &&
        other.imageUrl == imageUrl &&
        other.isManger == isManger &&
        other.uid == uid &&
        other.isRead == isRead;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        message.hashCode ^
        imageUrl.hashCode ^
        isManger.hashCode ^
        uid.hashCode ^
        isRead.hashCode;
  }
}
