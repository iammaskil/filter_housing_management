import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:filter_housing_management_app/src/common/database/chat_database.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/services/chat_media_storage_service.dart';

class ChatLocalDbService {
  ChatLocalDbService._() : _openDatabase = _createDatabase;

  static final ChatLocalDbService instance = ChatLocalDbService._();

  static final Set<String> _voiceDownloadsInProgress = {};

  final Future<HousingChatDatabase> Function() _openDatabase;
  Future<HousingChatDatabase>? _databaseFuture;
  final ChatMediaStorageService _storageService =
      ChatMediaStorageService.instance;

  static Future<HousingChatDatabase> _createDatabase() async =>
      HousingChatDatabase();

  @visibleForTesting
  ChatLocalDbService.forTesting(HousingChatDatabase database)
      : _openDatabase = (() async => database);

  Future<HousingChatDatabase> get _database async {
    final pending = _databaseFuture ??= _openDatabase();
    try {
      return await pending;
    } catch (_) {
      if (identical(_databaseFuture, pending)) _databaseFuture = null;
      rethrow;
    }
  }

  LocalChatMessagesCompanion _toCompanion(
    ComplaintConversation message, {
    String? localMediaPathsJson,
    String? downloadStatus,
    String? uploadStatus,
    double? transferProgress,
    int? fileSizeBytes,
  }) {
    final remoteUrls = [
      ...message.imageUrls,
      ...message.videoUrls,
      if (message.voiceNoteUrl != null && message.voiceNoteUrl!.isNotEmpty)
        message.voiceNoteUrl!,
    ];
    final resolvedLocalPaths = localMediaPathsJson ??
        (message.localMediaPaths.isNotEmpty
            ? jsonEncode(message.localMediaPaths)
            : null);

    return LocalChatMessagesCompanion(
      id: Value(message.id),
      complaintId: Value(message.complaintId),
      senderId: Value(message.uid),
      senderName: Value(message.authorName),
      senderRole: Value(message.authorRole),
      isManager: Value(message.isManger),
      message: Value(message.message),
      messageType: Value(message.mediaType),
      remoteMediaUrlsJson: Value(
        remoteUrls.isNotEmpty ? jsonEncode(remoteUrls) : null,
      ),
      localMediaPathsJson: Value(resolvedLocalPaths),
      durationSeconds: Value(message.voiceNoteDurationSeconds),
      fileSizeBytes: Value(fileSizeBytes ?? message.fileSizeBytes),
      uploadStatus: Value(uploadStatus ?? message.uploadStatus),
      retryAttempts: Value(message.retryAttempts),
      lastError: Value(message.lastError),
      downloadStatus: Value(downloadStatus ?? message.downloadStatus),
      transferProgress: Value(transferProgress ?? message.transferProgress),
      repliedToMsgId: Value(message.repliedToMsgId),
      repliedToText: Value(message.repliedToText),
      repliedToSenderName: Value(message.repliedToSenderName),
      repliedToMediaUrlsJson: Value(message.repliedToImageUrls.isNotEmpty
          ? jsonEncode(message.repliedToImageUrls)
          : null),
      repliedToThumbUrl: Value(message.repliedToThumbUrl),
      repliedToLocalMediaPath: Value(message.repliedToLocalMediaPath),
      readByUidsJson: Value(jsonEncode(message.readByUids)),
      recipientUidsJson: Value(jsonEncode(message.recipientUids)),
      isRead: Value(message.isRead),
      isInternal: Value(message.isInternal),
      isDeletedForMe: Value(message.isDeletedForMe),
      isDeletedForEveryone: Value(message.isDeletedForEveryone),
      createdAt: Value(message.createdAt),
      updatedAt: Value(DateTime.now()),
      thumbUrl: Value(message.thumbUrl),
      videoDurationSeconds: Value(message.videoDurationSeconds),
    );
  }

  ComplaintConversation _toDomain(HousingLocalChatMessage row) {
    List<String> decodeUrls(String? value) {
      if (value == null || value.isEmpty) return [];
      try {
        return List<String>.from(jsonDecode(value));
      } on FormatException {
        return [];
      } on TypeError {
        return [];
      }
    }

    final remoteUrls = decodeUrls(row.remoteMediaUrlsJson);
    final localPaths = decodeUrls(row.localMediaPathsJson);
    final verifiedLocalPaths = localPaths.where((path) {
      try {
        return File(path).existsSync();
      } on FileSystemException {
        return false;
      }
    }).toList();

    var downloadStatus = row.downloadStatus;
    if (remoteUrls.isNotEmpty &&
        verifiedLocalPaths.isEmpty &&
        row.senderRole != 'resident' &&
        downloadStatus == 'completed') {
      downloadStatus = 'not_downloaded';
    }

    final repliedUrls = decodeUrls(row.repliedToMediaUrlsJson);
    final isVoice =
        row.messageType == 'voice_note' || row.durationSeconds != null;
    final isVideo = row.messageType == 'video';
    String? voiceUrl;
    final imageUrls = <String>[];
    final videoUrls = <String>[];
    if (isVoice) {
      voiceUrl = verifiedLocalPaths.isNotEmpty
          ? verifiedLocalPaths.first
          : (remoteUrls.isNotEmpty ? remoteUrls.first : null);
    } else if (isVideo) {
      videoUrls.addAll(remoteUrls);
    } else if (row.messageType == 'mixed') {
      for (final url in remoteUrls) {
        if (ChatMediaStorageService.isVideoPath(url)) {
          videoUrls.add(url);
        } else {
          imageUrls.add(url);
        }
      }
    } else {
      imageUrls.addAll(remoteUrls);
    }

    return ComplaintConversation(
      id: row.id,
      complaintId: row.complaintId,
      createdAt: row.createdAt,
      message: row.message,
      imageUrl: imageUrls.isNotEmpty ? imageUrls.first : '',
      imageUrls: imageUrls,
      videoUrls: videoUrls,
      isManger: row.isManager,
      uid: row.senderId,
      isRead: row.isRead,
      readByUids: decodeUrls(row.readByUidsJson),
      recipientUids: decodeUrls(row.recipientUidsJson),
      repliedToMsgId: row.repliedToMsgId,
      repliedToText: row.repliedToText,
      repliedToSenderName: row.repliedToSenderName,
      repliedToImageUrl: repliedUrls.isNotEmpty ? repliedUrls.first : null,
      repliedToImageUrls: repliedUrls,
      repliedToThumbUrl: row.repliedToThumbUrl,
      repliedToLocalMediaPath: row.repliedToLocalMediaPath != null &&
              File(row.repliedToLocalMediaPath!).existsSync()
          ? row.repliedToLocalMediaPath
          : null,
      authorRole: row.senderRole,
      authorName: row.senderName,
      voiceNoteUrl: voiceUrl,
      voiceNoteDurationSeconds: row.durationSeconds,
      isInternal: row.isInternal,
      localMediaPaths: verifiedLocalPaths,
      downloadStatus: downloadStatus,
      uploadStatus: row.uploadStatus,
      retryAttempts: row.retryAttempts,
      lastError: row.lastError,
      isPending:
          row.uploadStatus == 'pending' || row.uploadStatus == 'uploading',
      isFailed: row.uploadStatus == 'failed' ||
          row.uploadStatus == 'unconfirmed' ||
          row.uploadStatus == 'retryable',
      transferProgress: row.transferProgress,
      fileSizeBytes: row.fileSizeBytes,
      isDeletedForMe: row.isDeletedForMe,
      isDeletedForEveryone: row.isDeletedForEveryone,
      mediaType: row.messageType,
      thumbUrl: row.thumbUrl,
      videoDurationSeconds: row.videoDurationSeconds,
    );
  }

  Expression<bool> _visibleToOwner(
    String? ownerUid,
    TextColumn uploadStatus,
    TextColumn senderId,
  ) {
    final uid = ownerUid?.trim();
    if (uid == null) return const Constant(true);
    if (uid.isEmpty) return uploadStatus.equals('completed');
    return uploadStatus.equals('completed') | senderId.equals(uid);
  }

  Future<void> insertOrUpdateChatMessage(ComplaintConversation message) async {
    final database = await _database;
    await database.into(database.localChatMessages).insertOnConflictUpdate(
          _toCompanion(message),
        );
  }

  Future<void> upsertChatMessages(List<ComplaintConversation> messages) async {
    if (messages.isEmpty) return;
    final database = await _database;
    final companions = messages.map(_toCompanion).toList();
    await database.batch((batch) {
      batch.insertAllOnConflictUpdate(
        database.localChatMessages,
        companions,
      );
    });
  }

  Future<void> upsertComplaints(List<Complaint> complaints) async {
    if (complaints.isEmpty) return;
    final database = await _database;
    await database.upsertComplaints(complaints);
  }

  Stream<List<Complaint>> watchComplaintCache({
    required String estateId,
    required String userId,
  }) async* {
    final database = await _database;
    yield* database.watchComplaintsForUser(
      estateId: estateId,
      userId: userId,
    );
  }

  Stream<List<ComplaintConversation>> watchChatMessages(
    String complaintId, {
    String? ownerUid,
  }) async* {
    final database = await _database;
    yield* (database.select(database.localChatMessages)
          ..where((row) {
            final predicate = row.complaintId.equals(complaintId) &
                row.isDeletedForMe.equals(false) &
                row.isDeletedForEveryone.equals(false) &
                row.isInternal.equals(false);
            return predicate &
                _visibleToOwner(ownerUid, row.uploadStatus, row.senderId);
          })
          ..orderBy([
            (row) => OrderingTerm.desc(row.createdAt),
            (row) => OrderingTerm.desc(row.id),
          ])
          ..limit(30))
        .watch()
        .map((rows) => rows.map(_toDomain).toList());
  }

  Future<List<ComplaintConversation>> getChatMessages(
    String complaintId, {
    int limit = 30,
    String? ownerUid,
  }) async {
    final database = await _database;
    final rows = await (database.select(database.localChatMessages)
          ..where((row) {
            final predicate = row.complaintId.equals(complaintId) &
                row.isDeletedForMe.equals(false) &
                row.isDeletedForEveryone.equals(false) &
                row.isInternal.equals(false);
            return predicate &
                _visibleToOwner(ownerUid, row.uploadStatus, row.senderId);
          })
          ..orderBy([
            (row) => OrderingTerm.desc(row.createdAt),
            (row) => OrderingTerm.desc(row.id),
          ])
          ..limit(limit))
        .get();
    return rows.map(_toDomain).toList();
  }

  Future<List<ComplaintConversation>> getAllChatMessagesForComplaint(
    String complaintId,
  ) async {
    final database = await _database;
    final rows = await (database.select(database.localChatMessages)
          ..where((message) => message.complaintId.equals(complaintId)))
        .get();
    return rows.map(_toDomain).toList();
  }

  Future<List<ComplaintConversation>> getRetryableOutboxMessages(
    String complaintId,
    String ownerUid,
  ) async {
    final database = await _database;
    final rows = await (database.select(database.localChatMessages)
          ..where((row) =>
              row.complaintId.equals(complaintId) &
              row.senderId.equals(ownerUid) &
              row.isDeletedForMe.equals(false) &
              row.isDeletedForEveryone.equals(false) &
              row.uploadStatus.isIn(
                const ['pending', 'uploading', 'retryable', 'unconfirmed'],
              )))
        .get();
    return rows.map(_toDomain).toList();
  }

  Future<ComplaintConversation?> getChatMessageById(String messageId) async {
    final database = await _database;
    final row = await (database.select(database.localChatMessages)
          ..where((message) => message.id.equals(messageId)))
        .getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  Future<List<ComplaintConversation>> getChatMessagesBefore(
    String complaintId, {
    required DateTime beforeCreatedAt,
    required String beforeId,
    int limit = 30,
    String? ownerUid,
  }) async {
    final database = await _database;
    final rows = await (database.select(database.localChatMessages)
          ..where((row) {
            final predicate = row.complaintId.equals(complaintId) &
                row.isDeletedForMe.equals(false) &
                row.isDeletedForEveryone.equals(false) &
                row.isInternal.equals(false) &
                (row.createdAt.isSmallerThanValue(beforeCreatedAt) |
                    (row.createdAt.equals(beforeCreatedAt) &
                        row.id.isSmallerThanValue(beforeId)));
            return predicate &
                _visibleToOwner(ownerUid, row.uploadStatus, row.senderId);
          })
          ..orderBy([
            (row) => OrderingTerm.desc(row.createdAt),
            (row) => OrderingTerm.desc(row.id),
          ])
          ..limit(limit))
        .get();
    return rows.map(_toDomain).toList();
  }

  Future<void> deleteChatMessage(String messageId, String complaintId) async {
    final database = await _database;
    await (database.delete(database.localChatMessages)
          ..where((row) => row.id.equals(messageId)))
        .go();
  }

  Future<LocalDeletionEventCursor?> getDeletionEventCursor(
    String scopeKey,
  ) async {
    final database = await _database;
    return database.getDeletionEventCursor(scopeKey);
  }

  Future<void> saveDeletionEventCursor({
    required String scopeKey,
    required DateTime deletedAt,
    required String eventId,
  }) async {
    final database = await _database;
    await database.saveDeletionEventCursor(
      scopeKey: scopeKey,
      deletedAt: deletedAt,
      eventId: eventId,
    );
  }

  Future<void> markMessageDeletedForMe(
      String messageId, String complaintId) async {
    final database = await _database;
    await (database.update(database.localChatMessages)
          ..where((row) => row.id.equals(messageId)))
        .write(const LocalChatMessagesCompanion(
      isDeletedForMe: Value(true),
    ));
  }

  Future<void> updateChatMediaDownload(
    String id, {
    required String downloadStatus,
    List<String>? localPaths,
    double? progress,
    int? fileSizeBytes,
  }) async {
    final database = await _database;
    final existing = await (database.select(database.localChatMessages)
          ..where((row) => row.id.equals(id)))
        .getSingleOrNull();
    if (existing == null) return;

    await (database.update(database.localChatMessages)
          ..where((row) => row.id.equals(id)))
        .write(LocalChatMessagesCompanion(
      downloadStatus: Value(downloadStatus),
      localMediaPathsJson: localPaths == null
          ? const Value.absent()
          : Value(jsonEncode(localPaths)),
      transferProgress:
          progress == null ? const Value.absent() : Value(progress),
      fileSizeBytes:
          fileSizeBytes == null ? const Value.absent() : Value(fileSizeBytes),
      updatedAt: Value(DateTime.now()),
    ));
  }

  Future<void> updateChatUploadProgress(
    String id, {
    required String uploadStatus,
    double? progress,
  }) async {
    final database = await _database;
    await (database.update(database.localChatMessages)
          ..where((row) => row.id.equals(id)))
        .write(LocalChatMessagesCompanion(
      uploadStatus: Value(uploadStatus),
      transferProgress:
          progress == null ? const Value.absent() : Value(progress),
      updatedAt: Value(DateTime.now()),
    ));
  }

  Future<void> markChatMessageDeletedForMe(String id) async {
    final database = await _database;
    await (database.update(database.localChatMessages)
          ..where((row) => row.id.equals(id)))
        .write(LocalChatMessagesCompanion(
      isDeletedForMe: Value(true),
      updatedAt: Value(DateTime.now()),
    ));
  }

  Future<void> markChatMessageDeletedForEveryone(String id) async {
    final database = await _database;
    await (database.update(database.localChatMessages)
          ..where((row) => row.id.equals(id)))
        .write(LocalChatMessagesCompanion(
      isDeletedForEveryone: Value(true),
      message: Value(''),
      remoteMediaUrlsJson: Value(null),
      localMediaPathsJson: Value(null),
      durationSeconds: Value(null),
      fileSizeBytes: Value(null),
      repliedToMsgId: Value(null),
      repliedToText: Value(null),
      repliedToSenderName: Value(null),
      repliedToMediaUrlsJson: Value(null),
      updatedAt: Value(DateTime.now()),
    ));
  }

  Future<void> deleteChatMessagesForComplaint(String complaintId) async {
    final database = await _database;
    await (database.delete(database.localChatMessages)
          ..where((row) => row.complaintId.equals(complaintId)))
        .go();
  }

  Future<ComplaintConversation?> getLastMessageForComplaint(
    String complaintId, {
    String? ownerUid,
  }) async {
    final database = await _database;
    final row = await (database.select(database.localChatMessages)
          ..where((message) {
            final predicate = message.complaintId.equals(complaintId) &
                message.isDeletedForMe.equals(false) &
                message.isDeletedForEveryone.equals(false) &
                message.isInternal.equals(false);
            return predicate &
                _visibleToOwner(
                    ownerUid, message.uploadStatus, message.senderId);
          })
          ..orderBy([
            (message) => OrderingTerm.desc(message.createdAt),
            (message) => OrderingTerm.desc(message.id),
          ])
          ..limit(1))
        .getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  Future<Set<String>> getDeletedMessageIdsForComplaint(
      String complaintId) async {
    final database = await _database;
    final rows = await (database.select(database.localChatMessages)
          ..where((message) =>
              message.complaintId.equals(complaintId) &
              (message.isDeletedForMe.equals(true) |
                  message.isDeletedForEveryone.equals(true))))
        .get();
    return rows.map((row) => row.id).toSet();
  }

  Future<void> syncRemoteMessages(
      List<ComplaintConversation> remoteMessages) async {
    if (remoteMessages.isEmpty) return;
    final database = await _database;
    final remoteIds = remoteMessages.map((message) => message.id).toSet();
    final existingRows = await (database.select(database.localChatMessages)
          ..where((row) => row.id.isIn(remoteIds)))
        .get();
    final existingById = {for (final row in existingRows) row.id: row};
    final companions = <LocalChatMessagesCompanion>[];
    final voiceNotesToDownload = <ComplaintConversation>[];

    for (final message in remoteMessages) {
      final existing = existingById[message.id];
      if (existing?.isDeletedForMe == true ||
          existing?.isDeletedForEveryone == true) {
        continue;
      }

      var localPathsJson = existing?.localMediaPathsJson;
      var downloadStatus = existing?.downloadStatus ??
          (message.hasMedia
              ? (message.isVoiceNote ? 'downloading' : 'not_downloaded')
              : 'completed');
      var validLocalPaths = <String>[];
      if (localPathsJson != null && localPathsJson.isNotEmpty) {
        try {
          final paths = List<String>.from(jsonDecode(localPathsJson));
          validLocalPaths =
              paths.where((path) => File(path).existsSync()).toList();
          if (validLocalPaths.isEmpty) {
            localPathsJson = null;
            if (message.hasMedia && downloadStatus == 'completed') {
              downloadStatus = 'not_downloaded';
            }
          } else {
            localPathsJson = jsonEncode(validLocalPaths);
            downloadStatus = 'completed';
          }
        } on FormatException {
          validLocalPaths = [];
        }
      }

      if (validLocalPaths.isNotEmpty) {
        downloadStatus = 'completed';
      } else if (message.hasMedia &&
          downloadStatus == 'completed' &&
          message.authorRole != 'resident') {
        downloadStatus = 'not_downloaded';
      }

      if (message.isVoiceNote &&
          message.authorRole != 'resident' &&
          validLocalPaths.isEmpty &&
          downloadStatus != 'failed') {
        downloadStatus = 'downloading';
        voiceNotesToDownload.add(message);
      }

      companions.add(_toCompanion(
        message.copyWith(
          repliedToLocalMediaPath:
              message.repliedToLocalMediaPath ?? existing?.repliedToLocalMediaPath,
        ),
        localMediaPathsJson: localPathsJson,
        downloadStatus: downloadStatus,
        uploadStatus: message.isPending ? 'pending' : 'completed',
      ));
    }

    if (companions.isNotEmpty) {
      await database.batch((batch) {
        batch.insertAllOnConflictUpdate(
          database.localChatMessages,
          companions,
        );
      });
    }

    for (final voiceNote in voiceNotesToDownload) {
      _autoDownloadVoiceNote(voiceNote);
    }
  }

  void _autoDownloadVoiceNote(ComplaintConversation message) {
    final url = message.voiceNoteUrl;
    if (url == null ||
        url.isEmpty ||
        !_voiceDownloadsInProgress.add(message.id)) {
      return;
    }

    final extension = ChatMediaStorageService.getExtension(url);
    final filename = 'VN_${message.id}$extension';
    unawaited(Future<void>(() async {
      try {
        final file = await _storageService.downloadMedia(
          remoteUrl: url,
          type: ChatMediaType.voiceNote,
          filename: filename,
        );
        if (file != null && file.existsSync()) {
          await updateChatMediaDownload(
            message.id,
            downloadStatus: 'completed',
            localPaths: [file.path],
            progress: 1.0,
          );
        } else {
          await updateChatMediaDownload(
            message.id,
            downloadStatus: 'failed',
          );
        }
      } catch (error) {
        debugPrint(
            'Error auto-downloading voice note for ${message.id}: $error');
        await updateChatMediaDownload(
          message.id,
          downloadStatus: 'failed',
        );
      } finally {
        _voiceDownloadsInProgress.remove(message.id);
      }
    }));
  }
}
