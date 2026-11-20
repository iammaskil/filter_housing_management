// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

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
  List<String> readByUids;
  List<String> recipientUids;
  String? repliedToMsgId;
  String? repliedToText;
  String? repliedToSenderName;
  String? repliedToImageUrl;
  bool isEdited;
  DateTime? editedAt;
  bool isPending;
  bool isFailed;
  int retryAttempts;
  String? lastError;
  List<String> deletedForUids;
  String? authorRole;
  String? authorName;
  String? voiceNoteUrl;
  int? voiceNoteDurationSeconds;
  bool isInternal;
  List<String> repliedToImageUrls;
  String? repliedToThumbUrl;
  String? repliedToLocalMediaPath;

  // ── Local-first & Rich Media additions ──
  List<String> localMediaPaths;
  String downloadStatus; // 'completed', 'not_downloaded', 'downloading', 'failed'
  String uploadStatus; // 'completed', 'pending', 'uploading', 'failed'
  double transferProgress;
  int? fileSizeBytes;
  bool isDeletedForMe;
  bool isDeletedForEveryone;
  String mediaType; // 'text', 'photo', 'video', 'voice_note', 'mixed', 'system'
  List<String> videoUrls;
  String? thumbUrl;
  int? videoDurationSeconds;
  int? videoWidth;
  int? videoHeight;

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
    this.readByUids = const [],
    this.recipientUids = const [],
    this.repliedToMsgId,
    this.repliedToText,
    this.repliedToSenderName,
    this.repliedToImageUrl,
    this.repliedToImageUrls = const [],
    this.repliedToThumbUrl,
    this.repliedToLocalMediaPath,
    this.isEdited = false,
    this.editedAt,
    this.isPending = false,
    this.isFailed = false,
    this.retryAttempts = 0,
    this.lastError,
    this.deletedForUids = const [],
    this.authorRole,
    this.authorName,
    this.voiceNoteUrl,
    this.voiceNoteDurationSeconds,
    this.isInternal = false,
    this.localMediaPaths = const [],
    this.downloadStatus = 'completed',
    this.uploadStatus = 'completed',
    this.transferProgress = 1.0,
    this.fileSizeBytes,
    this.isDeletedForMe = false,
    this.isDeletedForEveryone = false,
    this.mediaType = 'text',
    this.videoUrls = const [],
    this.thumbUrl,
    this.videoDurationSeconds,
    this.videoWidth,
    this.videoHeight,
  });

  bool get hasMedia =>
      imageUrls.isNotEmpty ||
      imageUrl.isNotEmpty ||
      videoUrls.isNotEmpty ||
      (voiceNoteUrl != null && voiceNoteUrl!.isNotEmpty) ||
      localMediaPaths.isNotEmpty;

  bool get isVoiceNote =>
      mediaType == 'voice_note' ||
      (voiceNoteUrl != null && voiceNoteUrl!.isNotEmpty);

  bool get isVideo =>
      mediaType == 'video' ||
      videoUrls.isNotEmpty;

  List<String> get replyMediaUrls {
    final urls = <String>[];
    for (final url in [...imageUrls, ...videoUrls]) {
      if (url.isNotEmpty && !urls.contains(url)) {
        urls.add(url);
      }
    }
    if (imageUrl.isNotEmpty && !urls.contains(imageUrl)) {
      urls.add(imageUrl);
    }
    return urls;
  }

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
    List<String>? readByUids,
    List<String>? recipientUids,
    String? repliedToMsgId,
    String? repliedToText,
    String? repliedToSenderName,
    String? repliedToImageUrl,
    List<String>? repliedToImageUrls,
    String? repliedToThumbUrl,
    String? repliedToLocalMediaPath,
    bool? isEdited,
    DateTime? editedAt,
    List<String>? deletedForUids,
    String? authorRole,
    String? authorName,
    String? voiceNoteUrl,
    int? voiceNoteDurationSeconds,
    bool? isPending,
    bool? isFailed,
    int? retryAttempts,
    String? lastError,
    bool clearLastError = false,
    bool? isInternal,
    List<String>? localMediaPaths,
    String? downloadStatus,
    String? uploadStatus,
    double? transferProgress,
    int? fileSizeBytes,
    bool? isDeletedForMe,
    bool? isDeletedForEveryone,
    String? mediaType,
    List<String>? videoUrls,
    String? thumbUrl,
    int? videoDurationSeconds,
    int? videoWidth,
    int? videoHeight,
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
      readByUids: readByUids ?? this.readByUids,
      recipientUids: recipientUids ?? this.recipientUids,
      repliedToMsgId: repliedToMsgId ?? this.repliedToMsgId,
      repliedToText: repliedToText ?? this.repliedToText,
      repliedToSenderName: repliedToSenderName ?? this.repliedToSenderName,
      repliedToImageUrl: repliedToImageUrl ?? this.repliedToImageUrl,
      repliedToImageUrls: repliedToImageUrls ?? this.repliedToImageUrls,
      repliedToThumbUrl: repliedToThumbUrl ?? this.repliedToThumbUrl,
      repliedToLocalMediaPath:
          repliedToLocalMediaPath ?? this.repliedToLocalMediaPath,
      isEdited: isEdited ?? this.isEdited,
      editedAt: editedAt ?? this.editedAt,
      isPending: isPending ?? this.isPending,
      isFailed: isFailed ?? this.isFailed,
      retryAttempts: retryAttempts ?? this.retryAttempts,
      lastError: clearLastError ? null : lastError ?? this.lastError,
      deletedForUids: deletedForUids ?? this.deletedForUids,
      authorRole: authorRole ?? this.authorRole,
      authorName: authorName ?? this.authorName,
      voiceNoteUrl: voiceNoteUrl ?? this.voiceNoteUrl,
      voiceNoteDurationSeconds:
          voiceNoteDurationSeconds ?? this.voiceNoteDurationSeconds,
      isInternal: isInternal ?? this.isInternal,
      localMediaPaths: localMediaPaths ?? this.localMediaPaths,
      downloadStatus: downloadStatus ?? this.downloadStatus,
      uploadStatus: uploadStatus ?? this.uploadStatus,
      transferProgress: transferProgress ?? this.transferProgress,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      isDeletedForMe: isDeletedForMe ?? this.isDeletedForMe,
      isDeletedForEveryone: isDeletedForEveryone ?? this.isDeletedForEveryone,
      mediaType: mediaType ?? this.mediaType,
      videoUrls: videoUrls ?? this.videoUrls,
      thumbUrl: thumbUrl ?? this.thumbUrl,
      videoDurationSeconds: videoDurationSeconds ?? this.videoDurationSeconds,
      videoWidth: videoWidth ?? this.videoWidth,
      videoHeight: videoHeight ?? this.videoHeight,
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
      'read_by_uids': readByUids,
      'recipient_uids': recipientUids,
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
      'replied_to_thumb_url': repliedToThumbUrl,
      'is_edited': isEdited,
      'edited_at': editedAt,
      'deleted_for_uids': deletedForUids,
      'author_role': authorRole,
      'author_name': authorName,
      'voice_note_url': voiceNoteUrl,
      'voice_note_duration_seconds': voiceNoteDurationSeconds,
      'is_internal': isInternal,
      'video_urls': videoUrls,
      'media_type': mediaType,
      'is_deleted_for_everyone': isDeletedForEveryone,
      'file_size_bytes': fileSizeBytes,
      'thumb_url': thumbUrl,
      'video_duration_seconds': videoDurationSeconds,
      'video_width': videoWidth,
      'video_height': videoHeight,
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
    final rawVideoUrls = (map['video_urls'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];

    final isDeletedEveryone = map['is_deleted_for_everyone'] as bool? ?? false;
    final displayMessage = map['message'] as String? ?? '';

    final voiceUrl = map['voice_note_url'] as String?;
    final resolvedUrls = rawUrls;
    final resolvedVideoUrls = rawVideoUrls;

    String resolvedType = map['media_type'] as String? ?? 'text';
    if (resolvedType == 'text') {
      if (voiceUrl != null && voiceUrl.isNotEmpty) {
        resolvedType = 'voice_note';
      } else if (resolvedVideoUrls.isNotEmpty) {
        resolvedType = 'video';
      } else if (resolvedUrls.isNotEmpty) {
        resolvedType = 'photo';
      }
    }

    return ComplaintConversation(
      complaintId: map['complaint_id'] as String? ?? '',
      createdAt: map['created_at'] != null
          ? (map['created_at'] is Timestamp
              ? (map['created_at'] as Timestamp).toDate()
              : (map['created_at'] is String
                  ? DateTime.tryParse(map['created_at']) ?? DateTime.now()
                  : DateTime.now()))
          : DateTime.now(),
      id: map['id'] as String? ?? '',
      message: displayMessage,
      imageUrl: resolvedUrls.isNotEmpty ? resolvedUrls.first : '',
      imageUrls: resolvedUrls,
      isManger: map['is_manger'] as bool? ?? false,
      uid: map['uid'] as String? ?? '',
      isRead: map['is_read'] as bool? ?? true,
      readByUids: (map['read_by_uids'] as List?)
              ?.map((uid) => uid.toString())
              .toList() ??
          const [],
      recipientUids: (map['recipient_uids'] as List?)
              ?.map((uid) => uid.toString())
              .toList() ??
          const [],
      repliedToMsgId: map['replied_to_msg_id'] as String?,
      repliedToText: map['replied_to_text'] as String?,
      repliedToSenderName: map['replied_to_sender_name'] as String?,
      repliedToImageUrl: rawRepliedUrl,
      repliedToImageUrls: rawRepliedUrls,
      repliedToThumbUrl: map['replied_to_thumb_url'] as String?,
      isEdited: map['is_edited'] as bool? ?? false,
      editedAt: map['edited_at'] != null
          ? (map['edited_at'] is Timestamp
              ? (map['edited_at'] as Timestamp).toDate()
              : null)
          : null,
      deletedForUids: (map['deleted_for_uids'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      authorRole: map['author_role'] as String? ??
          (map['is_manger'] == true ? 'manager' : 'resident'),
      authorName: map['author_name'] as String?,
      voiceNoteUrl: voiceUrl,
      voiceNoteDurationSeconds: map['voice_note_duration_seconds'] as int?,
      isInternal: map['is_internal'] as bool? ?? false,
      videoUrls: resolvedVideoUrls,
      mediaType: resolvedType,
      isDeletedForEveryone: isDeletedEveryone,
      fileSizeBytes: map['file_size_bytes'] as int?,
      thumbUrl: map['thumb_url'] as String?,
      videoDurationSeconds: map['video_duration_seconds'] as int?,
      videoWidth: map['video_width'] as int?,
      videoHeight: map['video_height'] as int?,
    );
  }

  bool isReadByUid(String uid) {
    if (readByUids.contains(uid)) return true;
    return recipientUids.isEmpty && isRead;
  }

  String toJson() => json.encode(toMap());

  factory ComplaintConversation.fromJson(String source) =>
      ComplaintConversation.fromMap(
          json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'ComplaintConversation(id: $id, created: $createdAt, message: $message, imageUrl: $imageUrl, isManger: $isManger, uid: $uid, isRead: $isRead)';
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
        listEquals(other.readByUids, readByUids) &&
        listEquals(other.recipientUids, recipientUids) &&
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
        Object.hashAll(readByUids) ^
        Object.hashAll(recipientUids) ^
        repliedToMsgId.hashCode ^
        isEdited.hashCode;
  }
}
