// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class ComplaintConversation {
  String id;
  String complaintId;
  DateTime createdAt;
  String message;
  String imageUrl;
  List<String> imageUrls;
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
  List<String> deletedForUids;
  String? authorRole;
  String? authorName;
  String? voiceNoteUrl;
  int? voiceNoteDurationSeconds;
  bool isInternal;
  List<String> repliedToImageUrls;

  ComplaintConversation({
    required this.id,
    required this.complaintId,
    required this.createdAt,
    required this.message,
    required this.imageUrl,
    this.imageUrls = const [],
    required this.isManger,
    required this.uid,
    this.isRead = false,
    this.repliedToMsgId,
    this.repliedToText,
    this.repliedToSenderName,
    this.repliedToImageUrl,
    this.repliedToImageUrls = const [],
    this.isEdited = false,
    this.editedAt,
    this.isPending = false,
    this.isFailed = false,
    this.deletedForUids = const [],
    this.authorRole,
    this.authorName,
    this.voiceNoteUrl,
    this.voiceNoteDurationSeconds,
    this.isInternal = false,
  });

  ComplaintConversation copyWith({
    String? id,
    DateTime? createdAt,
    String? message,
    String? complaintId,
    String? imageUrl,
    List<String>? imageUrls,
    bool? isManger,
    String? uid,
    bool? isRead,
    String? repliedToMsgId,
    String? repliedToText,
    String? repliedToSenderName,
    String? repliedToImageUrl,
    List<String>? repliedToImageUrls,
    bool? isEdited,
    DateTime? editedAt,
    List<String>? deletedForUids,
    String? authorRole,
    String? authorName,
    String? voiceNoteUrl,
    int? voiceNoteDurationSeconds,
    bool? isPending,
    bool? isFailed,
    bool? isInternal,
  }) {
    return ComplaintConversation(
      id: id ?? this.id,
      complaintId: complaintId ?? this.complaintId,
      createdAt: createdAt ?? this.createdAt,
      message: message ?? this.message,
      imageUrl: imageUrl ?? this.imageUrl,
      imageUrls: imageUrls ?? this.imageUrls,
      isManger: isManger ?? this.isManger,
      uid: uid ?? this.uid,
      isRead: isRead ?? this.isRead,
      repliedToMsgId: repliedToMsgId ?? this.repliedToMsgId,
      repliedToText: repliedToText ?? this.repliedToText,
      repliedToSenderName: repliedToSenderName ?? this.repliedToSenderName,
      repliedToImageUrl: repliedToImageUrl ?? this.repliedToImageUrl,
      repliedToImageUrls: repliedToImageUrls ?? this.repliedToImageUrls,
      isEdited: isEdited ?? this.isEdited,
      editedAt: editedAt ?? this.editedAt,
      isPending: isPending ?? this.isPending,
      isFailed: isFailed ?? this.isFailed,
      deletedForUids: deletedForUids ?? this.deletedForUids,
      authorRole: authorRole ?? this.authorRole,
      authorName: authorName ?? this.authorName,
      voiceNoteUrl: voiceNoteUrl ?? this.voiceNoteUrl,
      voiceNoteDurationSeconds:
          voiceNoteDurationSeconds ?? this.voiceNoteDurationSeconds,
      isInternal: isInternal ?? this.isInternal,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'message': message,
      'image_url': imageUrls.isNotEmpty ? imageUrls.first : imageUrl,
      'image_urls': imageUrls.isNotEmpty
          ? imageUrls
          : (imageUrl.isNotEmpty ? [imageUrl] : const []),
      'is_manger': isManger,
      'uid': uid,
      'complaint_id': complaintId,
      'created_at': createdAt,
      'is_read': isRead,
      'replied_to_msg_id': repliedToMsgId,
      'replied_to_text': repliedToText,
      'replied_to_sender_name': repliedToSenderName,
      'replied_to_image_url': repliedToImageUrls.isNotEmpty
          ? repliedToImageUrls.first
          : (repliedToImageUrl ?? ''),
      'replied_to_image_urls': repliedToImageUrls.isNotEmpty
          ? repliedToImageUrls
          : (repliedToImageUrl != null && repliedToImageUrl!.isNotEmpty
              ? [repliedToImageUrl!]
              : const []),
      'is_edited': isEdited,
      'edited_at': editedAt,
      'deleted_for_uids': deletedForUids,
      'author_role': authorRole,
      'author_name': authorName,
      'voice_note_url': voiceNoteUrl,
      'voice_note_duration_seconds': voiceNoteDurationSeconds,
      'is_internal': isInternal,
    };
  }

  factory ComplaintConversation.fromMap(Map<String, dynamic> map) {
    final rawUrl = map['image_url'] as String? ?? '';
    final rawUrls = (map['image_urls'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        (rawUrl.isNotEmpty ? [rawUrl] : const <String>[]);
    final rawRepliedUrl = map['replied_to_image_url'] as String?;
    final rawRepliedUrls = (map['replied_to_image_urls'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        (rawRepliedUrl != null && rawRepliedUrl.isNotEmpty
            ? [rawRepliedUrl]
            : const <String>[]);
    return ComplaintConversation(
      complaintId: map['complaint_id'] as String? ?? '',
      createdAt: map['created_at'] != null ? (map['created_at'] as Timestamp).toDate() : DateTime.now(),
      id: map['id'] as String? ?? '',
      message: map['message'] as String? ?? '',
      imageUrl: rawUrl.isNotEmpty ? rawUrl : (rawUrls.isNotEmpty ? rawUrls.first : ''),
      imageUrls: rawUrls,
      isManger: map['is_manger'] as bool? ?? false,
      uid: map['uid'] as String? ?? '',
      isRead: map['is_read'] as bool? ?? true,
      repliedToMsgId: map['replied_to_msg_id'] as String?,
      repliedToText: map['replied_to_text'] as String?,
      repliedToSenderName: map['replied_to_sender_name'] as String?,
      repliedToImageUrl: rawRepliedUrl,
      repliedToImageUrls: rawRepliedUrls,
      isEdited: map['is_edited'] as bool? ?? false,
      editedAt: map['edited_at'] != null ? (map['edited_at'] as Timestamp).toDate() : null,
      deletedForUids: (map['deleted_for_uids'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      authorRole: map['author_role'] as String? ?? (map['is_manger'] == true ? 'manager' : 'resident'),
      authorName: map['author_name'] as String?,
      voiceNoteUrl: map['voice_note_url'] as String?,
      voiceNoteDurationSeconds: map['voice_note_duration_seconds'] as int?,
      isInternal: map['is_internal'] as bool? ?? false,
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
