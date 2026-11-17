import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/services/chat_media_storage_service.dart';

class ChatLocalDbService {
  ChatLocalDbService._();
  static final ChatLocalDbService instance = ChatLocalDbService._();
  static final Set<String> _voiceDownloadsInProgress = {};

  Database? _db;
  final Map<String, StreamController<List<ComplaintConversation>>>
      _streamControllers = {};
  final ChatMediaStorageService _storageService =
      ChatMediaStorageService.instance;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(docsDir.path, 'filter_housing_chat.db');

    return await openDatabase(
      dbPath,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE local_chat_messages (
            id TEXT PRIMARY KEY,
            complaint_id TEXT NOT NULL,
            sender_id TEXT NOT NULL,
            sender_name TEXT,
            sender_role TEXT,
            is_manager INTEGER NOT NULL,
            message TEXT NOT NULL,
            message_type TEXT NOT NULL,
            remote_media_urls_json TEXT,
            local_media_paths_json TEXT,
            duration_seconds INTEGER,
            file_size_bytes INTEGER,
            upload_status TEXT NOT NULL,
            download_status TEXT NOT NULL,
            transfer_progress REAL NOT NULL,
            replied_to_msg_id TEXT,
            replied_to_text TEXT,
            replied_to_sender_name TEXT,
            replied_to_media_urls_json TEXT,
            is_read INTEGER NOT NULL,
            is_internal INTEGER NOT NULL,
            is_deleted_for_me INTEGER NOT NULL,
            is_deleted_for_everyone INTEGER NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          );
        ''');
        await db.execute(
            'CREATE INDEX idx_chat_complaint_id ON local_chat_messages(complaint_id);');
        await db.execute(
            'CREATE INDEX idx_chat_created_at ON local_chat_messages(created_at);');
        await db.execute(
          'CREATE INDEX idx_chat_complaint_created_id '
          'ON local_chat_messages(complaint_id, created_at DESC, id DESC);',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_chat_complaint_created_id '
            'ON local_chat_messages(complaint_id, created_at DESC, id DESC);',
          );
        }
      },
    );
  }

  Map<String, dynamic> _toMap(
    ComplaintConversation msg, {
    String? localMediaPathsJson,
    String? downloadStatus,
    String? uploadStatus,
    double? transferProgress,
    int? fileSizeBytes,
  }) {
    final remoteUrls = [
      ...msg.imageUrls,
      ...msg.videoUrls,
      if (msg.voiceNoteUrl != null && msg.voiceNoteUrl!.isNotEmpty)
        msg.voiceNoteUrl!,
    ];

    final resolvedLocalPaths = localMediaPathsJson ??
        (msg.localMediaPaths.isNotEmpty
            ? jsonEncode(msg.localMediaPaths)
            : null);

    return {
      'id': msg.id,
      'complaint_id': msg.complaintId,
      'sender_id': msg.uid,
      'sender_name': msg.authorName,
      'sender_role': msg.authorRole,
      'is_manager': msg.isManger ? 1 : 0,
      'message': msg.message,
      'message_type': msg.mediaType,
      'remote_media_urls_json':
          remoteUrls.isNotEmpty ? jsonEncode(remoteUrls) : null,
      'local_media_paths_json': resolvedLocalPaths,
      'duration_seconds': msg.voiceNoteDurationSeconds,
      'file_size_bytes': fileSizeBytes ?? msg.fileSizeBytes,
      'upload_status': uploadStatus ?? msg.uploadStatus,
      'download_status': downloadStatus ?? msg.downloadStatus,
      'transfer_progress': transferProgress ?? msg.transferProgress,
      'replied_to_msg_id': msg.repliedToMsgId,
      'replied_to_text': msg.repliedToText,
      'replied_to_sender_name': msg.repliedToSenderName,
      'replied_to_media_urls_json': msg.repliedToImageUrls.isNotEmpty
          ? jsonEncode(msg.repliedToImageUrls)
          : null,
      'is_read': msg.isRead ? 1 : 0,
      'is_internal': msg.isInternal ? 1 : 0,
      'is_deleted_for_me': msg.isDeletedForMe ? 1 : 0,
      'is_deleted_for_everyone': msg.isDeletedForEveryone ? 1 : 0,
      'created_at': msg.createdAt.millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    };
  }

  ComplaintConversation _fromRow(Map<String, dynamic> row) {
    List<String> remoteUrls = [];
    if (row['remote_media_urls_json'] != null &&
        (row['remote_media_urls_json'] as String).isNotEmpty) {
      try {
        remoteUrls = List<String>.from(
            jsonDecode(row['remote_media_urls_json'] as String));
      } catch (_) {}
    }

    List<String> localPaths = [];
    if (row['local_media_paths_json'] != null &&
        (row['local_media_paths_json'] as String).isNotEmpty) {
      try {
        localPaths = List<String>.from(
            jsonDecode(row['local_media_paths_json'] as String));
      } catch (_) {}
    }

    // Resilience: verify if files exist on disk
    final verifiedLocalPaths = localPaths.where((path) {
      try {
        return File(path).existsSync();
      } catch (_) {
        return false;
      }
    }).toList();

    String downloadState = row['download_status'] as String? ?? 'completed';
    final role = row['sender_role'] as String? ?? '';
    if (remoteUrls.isNotEmpty &&
        verifiedLocalPaths.isEmpty &&
        role != 'resident' &&
        downloadState == 'completed') {
      downloadState = 'not_downloaded';
    }

    List<String> repliedUrls = [];
    if (row['replied_to_media_urls_json'] != null &&
        (row['replied_to_media_urls_json'] as String).isNotEmpty) {
      try {
        repliedUrls = List<String>.from(
            jsonDecode(row['replied_to_media_urls_json'] as String));
      } catch (_) {}
    }

    final messageType = row['message_type'] as String? ?? 'text';
    final duration = row['duration_seconds'] as int?;
    final isVoice = messageType == 'voice_note' || duration != null;
    final isVid = messageType == 'video';

    String? voiceUrl;
    List<String> imgUrls = [];
    List<String> vidUrls = [];

    if (isVoice) {
      voiceUrl = verifiedLocalPaths.isNotEmpty
          ? verifiedLocalPaths.first
          : (remoteUrls.isNotEmpty ? remoteUrls.first : null);
    } else if (isVid) {
      vidUrls = remoteUrls;
    } else if (messageType == 'mixed') {
      for (final url in remoteUrls) {
        if (ChatMediaStorageService.isVideoPath(url)) {
          vidUrls.add(url);
        } else {
          imgUrls.add(url);
        }
      }
    } else {
      imgUrls = remoteUrls;
    }

    final isDeletedEveryone =
        (row['is_deleted_for_everyone'] as int? ?? 0) == 1;

    return ComplaintConversation(
      id: row['id'] as String,
      complaintId: row['complaint_id'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
      message: row['message'] as String? ?? '',
      imageUrl: imgUrls.isNotEmpty ? imgUrls.first : '',
      imageUrls: imgUrls,
      videoUrls: vidUrls,
      isManger: (row['is_manager'] as int? ?? 0) == 1,
      uid: row['sender_id'] as String? ?? '',
      isRead: (row['is_read'] as int? ?? 1) == 1,
      repliedToMsgId: row['replied_to_msg_id'] as String?,
      repliedToText: row['replied_to_text'] as String?,
      repliedToSenderName: row['replied_to_sender_name'] as String?,
      repliedToImageUrl: repliedUrls.isNotEmpty ? repliedUrls.first : null,
      repliedToImageUrls: repliedUrls,
      authorRole: role,
      authorName: row['sender_name'] as String?,
      voiceNoteUrl: voiceUrl,
      voiceNoteDurationSeconds: duration,
      isInternal: (row['is_internal'] as int? ?? 0) == 1,
      localMediaPaths: verifiedLocalPaths,
      downloadStatus: downloadState,
      uploadStatus: row['upload_status'] as String? ?? 'completed',
      isPending: ['pending', 'uploading'].contains(row['upload_status']),
      isFailed: row['upload_status'] == 'failed',
      transferProgress: (row['transfer_progress'] as num?)?.toDouble() ?? 1.0,
      fileSizeBytes: row['file_size_bytes'] as int?,
      isDeletedForMe: (row['is_deleted_for_me'] as int? ?? 0) == 1,
      isDeletedForEveryone: isDeletedEveryone,
      mediaType: messageType,
    );
  }

  Future<void> _notifyListeners(String complaintId) async {
    final controller = _streamControllers[complaintId];
    if (controller != null && !controller.isClosed) {
      final messages = await getChatMessages(complaintId);
      controller.add(messages);
    }
  }

  Stream<List<ComplaintConversation>> watchChatMessages(String complaintId) {
    if (!_streamControllers.containsKey(complaintId) ||
        _streamControllers[complaintId]!.isClosed) {
      _streamControllers[complaintId] =
          StreamController<List<ComplaintConversation>>.broadcast();
    }
    // Emit current cache immediately
    getChatMessages(complaintId).then((initialList) {
      final controller = _streamControllers[complaintId];
      if (controller != null && !controller.isClosed) {
        controller.add(initialList);
      }
    });
    return _streamControllers[complaintId]!.stream;
  }

  Future<List<ComplaintConversation>> getChatMessages(
    String complaintId, {
    int limit = 30,
  }) async {
    final db = await database;
    final results = await db.query(
      'local_chat_messages',
      where: '''
        complaint_id = ? AND is_deleted_for_me = 0
        AND is_deleted_for_everyone = 0 AND is_internal = 0
      ''',
      whereArgs: [complaintId],
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );
    return results.map((row) => _fromRow(row)).toList();
  }

  Future<ComplaintConversation?> getChatMessageById(String messageId) async {
    final db = await database;
    final results = await db.query(
      'local_chat_messages',
      where: 'id = ?',
      whereArgs: [messageId],
      limit: 1,
    );
    return results.isEmpty ? null : _fromRow(results.first);
  }

  Future<List<ComplaintConversation>> getChatMessagesBefore(
    String complaintId, {
    required DateTime beforeCreatedAt,
    required String beforeId,
    int limit = 30,
  }) async {
    final db = await database;
    final results = await db.query(
      'local_chat_messages',
      where: '''
        complaint_id = ? AND is_deleted_for_me = 0 AND is_internal = 0
        AND (created_at < ? OR (created_at = ? AND id < ?))
      ''',
      whereArgs: [
        complaintId,
        beforeCreatedAt.millisecondsSinceEpoch,
        beforeCreatedAt.millisecondsSinceEpoch,
        beforeId,
      ],
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );
    return results.map((row) => _fromRow(row)).toList();
  }

  Future<void> deleteChatMessage(String messageId, String complaintId) async {
    final db = await database;
    await db
        .delete('local_chat_messages', where: 'id = ?', whereArgs: [messageId]);
    await _notifyListeners(complaintId);
  }

  Future<void> markMessageDeletedForMe(
      String messageId, String complaintId) async {
    final db = await database;
    await db.update('local_chat_messages', {'is_deleted_for_me': 1},
        where: 'id = ?', whereArgs: [messageId]);
    await _notifyListeners(complaintId);
  }

  Future<void> insertOrUpdateChatMessage(ComplaintConversation msg) async {
    final db = await database;
    final map = _toMap(msg);
    await db.insert('local_chat_messages', map,
        conflictAlgorithm: ConflictAlgorithm.replace);
    await _notifyListeners(msg.complaintId);
  }

  Future<void> upsertChatMessages(List<ComplaintConversation> msgs) async {
    if (msgs.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final msg in msgs) {
      batch.insert('local_chat_messages', _toMap(msg),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    await _notifyListeners(msgs.first.complaintId);
  }

  Future<void> updateChatMediaDownload(
    String id, {
    required String downloadStatus,
    List<String>? localPaths,
    double? progress,
    int? fileSizeBytes,
  }) async {
    final db = await database;
    final existing = await db.query(
      'local_chat_messages',
      columns: ['complaint_id', 'local_media_paths_json'],
      where: 'id = ?',
      whereArgs: [id],
    );
    if (existing.isEmpty) return;

    final complaintId = existing.first['complaint_id'] as String;
    final Map<String, dynamic> values = {
      'download_status': downloadStatus,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    };
    if (localPaths != null) {
      values['local_media_paths_json'] = jsonEncode(localPaths);
    }
    if (progress != null) {
      values['transfer_progress'] = progress;
    }
    if (fileSizeBytes != null) {
      values['file_size_bytes'] = fileSizeBytes;
    }

    await db.update('local_chat_messages', values,
        where: 'id = ?', whereArgs: [id]);
    await _notifyListeners(complaintId);
  }

  Future<void> updateChatUploadProgress(
    String id, {
    required String uploadStatus,
    double? progress,
  }) async {
    final db = await database;
    final existing = await db.query(
      'local_chat_messages',
      columns: ['complaint_id'],
      where: 'id = ?',
      whereArgs: [id],
    );
    if (existing.isEmpty) return;

    final complaintId = existing.first['complaint_id'] as String;
    final Map<String, dynamic> values = {
      'upload_status': uploadStatus,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    };
    if (progress != null) {
      values['transfer_progress'] = progress;
    }

    await db.update('local_chat_messages', values,
        where: 'id = ?', whereArgs: [id]);
    await _notifyListeners(complaintId);
  }

  Future<void> markChatMessageDeletedForMe(String id) async {
    final db = await database;
    final existing = await db.query(
      'local_chat_messages',
      columns: ['complaint_id'],
      where: 'id = ?',
      whereArgs: [id],
    );
    if (existing.isEmpty) return;
    final complaintId = existing.first['complaint_id'] as String;

    await db.update(
      'local_chat_messages',
      {
        'is_deleted_for_me': 1,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    await _notifyListeners(complaintId);
  }

  Future<void> markChatMessageDeletedForEveryone(String id) async {
    final db = await database;
    final existing = await db.query(
      'local_chat_messages',
      columns: ['complaint_id'],
      where: 'id = ?',
      whereArgs: [id],
    );
    if (existing.isEmpty) return;
    final complaintId = existing.first['complaint_id'] as String;

    await db.update(
      'local_chat_messages',
      {
        'is_deleted_for_everyone': 1,
        'message': '',
        'remote_media_urls_json': null,
        'local_media_paths_json': null,
        'duration_seconds': null,
        'file_size_bytes': null,
        'replied_to_msg_id': null,
        'replied_to_text': null,
        'replied_to_sender_name': null,
        'replied_to_media_urls_json': null,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    await _notifyListeners(complaintId);
  }

  Future<void> deleteChatMessagesForComplaint(String complaintId) async {
    final db = await database;
    await db.delete(
      'local_chat_messages',
      where: 'complaint_id = ?',
      whereArgs: [complaintId],
    );
    await _notifyListeners(complaintId);
  }

  Future<ComplaintConversation?> getLastMessageForComplaint(
      String complaintId) async {
    final db = await database;
    final results = await db.query(
      'local_chat_messages',
      where: '''
        complaint_id = ? AND is_deleted_for_me = 0
        AND is_deleted_for_everyone = 0 AND is_internal = 0
      ''',
      orderBy: 'created_at DESC, id DESC',
      limit: 1,
    );
    if (results.isEmpty) return null;
    return _fromRow(results.first);
  }

  Future<Set<String>> getDeletedMessageIdsForComplaint(
      String complaintId) async {
    final db = await database;
    final results = await db.query(
      'local_chat_messages',
      columns: ['id'],
      where: '''
        complaint_id = ? AND
        (is_deleted_for_me = 1 OR is_deleted_for_everyone = 1)
      ''',
      whereArgs: [complaintId],
    );
    return results.map((row) => row['id'] as String).toSet();
  }

  /// Syncs an incoming list of Firestore [ComplaintConversation] into the local SQLite database.
  /// Uses a single transaction and batch commit to prevent database locks.
  /// Also triggers auto-download for incoming voice notes.
  Future<void> syncRemoteMessages(
      List<ComplaintConversation> remoteMessages) async {
    if (remoteMessages.isEmpty) return;
    final db = await database;
    final voiceNotesToDownload = <ComplaintConversation>[];

    await db.transaction((txn) async {
      final batch = txn.batch();

      for (final msg in remoteMessages) {
        final existingRows = await txn.query(
          'local_chat_messages',
          where: 'id = ?',
          whereArgs: [msg.id],
        );

        // Keep local deletion markers from being overwritten by remote sync.
        if (existingRows.isNotEmpty &&
            ((existingRows.first['is_deleted_for_me'] as int? ?? 0) == 1 ||
                (existingRows.first['is_deleted_for_everyone'] as int? ?? 0) ==
                    1)) {
          continue;
        }

        String downloadState = 'completed';
        String? localPathsJson;

        if (existingRows.isNotEmpty) {
          final row = existingRows.first;
          localPathsJson = row['local_media_paths_json'] as String?;
          downloadState = row['download_status'] as String? ?? 'completed';

          // Check if files still exist
          if (localPathsJson != null && localPathsJson.isNotEmpty) {
            try {
              final paths = List<String>.from(jsonDecode(localPathsJson));
              final valid = paths.where((p) => File(p).existsSync()).toList();
              if (valid.isEmpty) {
                localPathsJson = null;
                if (msg.hasMedia && downloadState == 'completed') {
                  downloadState = 'not_downloaded';
                }
              } else {
                localPathsJson = jsonEncode(valid);
                downloadState = 'completed';
              }
            } catch (_) {}
          }
        } else {
          // Brand new remote message
          if (msg.hasMedia) {
            downloadState = msg.isVoiceNote ? 'downloading' : 'not_downloaded';
          }
        }

        final hasValidLocal = localPathsJson != null &&
            localPathsJson.isNotEmpty &&
            (() {
              try {
                return List<String>.from(jsonDecode(localPathsJson!))
                    .any((path) => File(path).existsSync());
              } catch (_) {
                return false;
              }
            })();
        if (hasValidLocal) {
          downloadState = 'completed';
        } else if (msg.hasMedia &&
            downloadState == 'completed' &&
            msg.authorRole != 'resident') {
          downloadState = 'not_downloaded';
        }

        if (msg.isVoiceNote &&
            msg.authorRole != 'resident' &&
            !hasValidLocal &&
            downloadState != 'failed') {
          downloadState = 'downloading';
          voiceNotesToDownload.add(msg);
        }

        final map = _toMap(
          msg,
          localMediaPathsJson: localPathsJson,
          downloadStatus: downloadState,
          uploadStatus: msg.isPending ? 'pending' : 'completed',
        );

        batch.insert(
          'local_chat_messages',
          map,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await batch.commit(noResult: true);
    });

    for (final vn in voiceNotesToDownload) {
      _autoDownloadVoiceNote(vn);
    }

    await _notifyListeners(remoteMessages.first.complaintId);
  }

  void _autoDownloadVoiceNote(ComplaintConversation msg) {
    if (msg.voiceNoteUrl == null || msg.voiceNoteUrl!.isEmpty) return;
    if (!_voiceDownloadsInProgress.add(msg.id)) return;

    final ext = ChatMediaStorageService.getExtension(msg.voiceNoteUrl!);
    final filename = 'VN_${msg.id}$ext';

    Future<void>(() async {
      try {
        final file = await _storageService.downloadMedia(
          remoteUrl: msg.voiceNoteUrl!,
          type: ChatMediaType.voiceNote,
          filename: filename,
        );
        if (file != null && file.existsSync()) {
          await updateChatMediaDownload(
            msg.id,
            downloadStatus: 'completed',
            localPaths: [file.path],
            progress: 1.0,
          );
        } else {
          await updateChatMediaDownload(
            msg.id,
            downloadStatus: 'failed',
          );
        }
      } catch (e) {
        debugPrint('Error auto-downloading voice note for ${msg.id}: $e');
        await updateChatMediaDownload(
          msg.id,
          downloadStatus: 'failed',
        );
      } finally {
        _voiceDownloadsInProgress.remove(msg.id);
      }
    });
  }
}
