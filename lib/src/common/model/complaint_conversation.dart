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
  String? repliedToMsgId;
  String? repliedToText;
  String? repliedToSenderName;
  String? repliedToImageUrl;
  bool isEdited;
  DateTime? editedAt;
  bool isPending;
  bool isFailed;

  ComplaintConversation({
    required this.id,
    required this.complaintId,
    required this.createdAt,
    required this.message,
    required this.imageUrl,
    required this.isManger,
    required this.uid,
    this.isRead = false,
    this.repliedToMsgId,
    this.repliedToText,
    this.repliedToSenderName,
    this.repliedToImageUrl,
    this.isEdited = false,
    this.editedAt,
    this.isPending = false,
    this.isFailed = false,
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
    String? repliedToMsgId,
    String? repliedToText,
    String? repliedToSenderName,
    String? repliedToImageUrl,
    bool? isEdited,
    DateTime? editedAt,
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
      repliedToMsgId: repliedToMsgId ?? this.repliedToMsgId,
      repliedToText: repliedToText ?? this.repliedToText,
      repliedToSenderName: repliedToSenderName ?? this.repliedToSenderName,
      repliedToImageUrl: repliedToImageUrl ?? this.repliedToImageUrl,
      isEdited: isEdited ?? this.isEdited,
      editedAt: editedAt ?? this.editedAt,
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
      'replied_to_msg_id': repliedToMsgId,
      'replied_to_text': repliedToText,
      'replied_to_sender_name': repliedToSenderName,
      'replied_to_image_url': repliedToImageUrl,
      'is_edited': isEdited,
      'edited_at': editedAt,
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
      repliedToMsgId: map['replied_to_msg_id'] as String?,
      repliedToText: map['replied_to_text'] as String?,
      repliedToSenderName: map['replied_to_sender_name'] as String?,
      repliedToImageUrl: map['replied_to_image_url'] as String?,
      isEdited: map['is_edited'] as bool? ?? false,
      editedAt: map['edited_at'] != null ? (map['edited_at'] as Timestamp).toDate() : null,
    );
  }

  String toJson() => json.encode(toMap());

  factory ComplaintConversation.fromJson(String source) =>
      ComplaintConversation.fromMap(
          json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'ComplaintCoversation(id: $id, created:$createdAt, $message, imageUrl: $imageUrl, isManger: $isManger, uid: $uid, isRead: $isRead, isEdited: $isEdited)';
  }

  @override
  bool operator ==(covariant ComplaintConversation other) {
    if (identical(this, other)) return true;

    return other.id == id &&
        other.message == message &&
        other.imageUrl == imageUrl &&
        other.isManger == isManger &&
        other.uid == uid &&
        other.isRead == isRead &&
        other.repliedToMsgId == repliedToMsgId &&
        other.isEdited == isEdited;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        message.hashCode ^
        imageUrl.hashCode ^
        isManger.hashCode ^
        uid.hashCode ^
        isRead.hashCode ^
        repliedToMsgId.hashCode ^
        isEdited.hashCode;
  }
}
