// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_database.dart';

// ignore_for_file: type=lint
class $LocalChatMessagesTable extends LocalChatMessages
    with TableInfo<$LocalChatMessagesTable, HousingLocalChatMessage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalChatMessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _complaintIdMeta =
      const VerificationMeta('complaintId');
  @override
  late final GeneratedColumn<String> complaintId = GeneratedColumn<String>(
      'complaint_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _senderIdMeta =
      const VerificationMeta('senderId');
  @override
  late final GeneratedColumn<String> senderId = GeneratedColumn<String>(
      'sender_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _senderNameMeta =
      const VerificationMeta('senderName');
  @override
  late final GeneratedColumn<String> senderName = GeneratedColumn<String>(
      'sender_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _senderRoleMeta =
      const VerificationMeta('senderRole');
  @override
  late final GeneratedColumn<String> senderRole = GeneratedColumn<String>(
      'sender_role', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isManagerMeta =
      const VerificationMeta('isManager');
  @override
  late final GeneratedColumn<bool> isManager = GeneratedColumn<bool>(
      'is_manager', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_manager" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _messageMeta =
      const VerificationMeta('message');
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
      'message', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _messageTypeMeta =
      const VerificationMeta('messageType');
  @override
  late final GeneratedColumn<String> messageType = GeneratedColumn<String>(
      'message_type', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('text'));
  static const VerificationMeta _remoteMediaUrlsJsonMeta =
      const VerificationMeta('remoteMediaUrlsJson');
  @override
  late final GeneratedColumn<String> remoteMediaUrlsJson =
      GeneratedColumn<String>('remote_media_urls_json', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _localMediaPathsJsonMeta =
      const VerificationMeta('localMediaPathsJson');
  @override
  late final GeneratedColumn<String> localMediaPathsJson =
      GeneratedColumn<String>('local_media_paths_json', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _durationSecondsMeta =
      const VerificationMeta('durationSeconds');
  @override
  late final GeneratedColumn<int> durationSeconds = GeneratedColumn<int>(
      'duration_seconds', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _fileSizeBytesMeta =
      const VerificationMeta('fileSizeBytes');
  @override
  late final GeneratedColumn<int> fileSizeBytes = GeneratedColumn<int>(
      'file_size_bytes', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _thumbUrlMeta =
      const VerificationMeta('thumbUrl');
  @override
  late final GeneratedColumn<String> thumbUrl = GeneratedColumn<String>(
      'thumb_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _videoDurationSecondsMeta =
      const VerificationMeta('videoDurationSeconds');
  @override
  late final GeneratedColumn<int> videoDurationSeconds = GeneratedColumn<int>(
      'video_duration_seconds', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _uploadStatusMeta =
      const VerificationMeta('uploadStatus');
  @override
  late final GeneratedColumn<String> uploadStatus = GeneratedColumn<String>(
      'upload_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('completed'));
  static const VerificationMeta _retryAttemptsMeta =
      const VerificationMeta('retryAttempts');
  @override
  late final GeneratedColumn<int> retryAttempts = GeneratedColumn<int>(
      'retry_attempts', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _lastErrorMeta =
      const VerificationMeta('lastError');
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
      'last_error', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _downloadStatusMeta =
      const VerificationMeta('downloadStatus');
  @override
  late final GeneratedColumn<String> downloadStatus = GeneratedColumn<String>(
      'download_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('completed'));
  static const VerificationMeta _transferProgressMeta =
      const VerificationMeta('transferProgress');
  @override
  late final GeneratedColumn<double> transferProgress = GeneratedColumn<double>(
      'transfer_progress', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(1.0));
  static const VerificationMeta _repliedToMsgIdMeta =
      const VerificationMeta('repliedToMsgId');
  @override
  late final GeneratedColumn<String> repliedToMsgId = GeneratedColumn<String>(
      'replied_to_msg_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _repliedToTextMeta =
      const VerificationMeta('repliedToText');
  @override
  late final GeneratedColumn<String> repliedToText = GeneratedColumn<String>(
      'replied_to_text', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _repliedToSenderNameMeta =
      const VerificationMeta('repliedToSenderName');
  @override
  late final GeneratedColumn<String> repliedToSenderName =
      GeneratedColumn<String>('replied_to_sender_name', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _repliedToMediaUrlsJsonMeta =
      const VerificationMeta('repliedToMediaUrlsJson');
  @override
  late final GeneratedColumn<String> repliedToMediaUrlsJson =
      GeneratedColumn<String>('replied_to_media_urls_json', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _repliedToThumbUrlMeta =
      const VerificationMeta('repliedToThumbUrl');
  @override
  late final GeneratedColumn<String> repliedToThumbUrl =
      GeneratedColumn<String>('replied_to_thumb_url', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _repliedToLocalMediaPathMeta =
      const VerificationMeta('repliedToLocalMediaPath');
  @override
  late final GeneratedColumn<String> repliedToLocalMediaPath =
      GeneratedColumn<String>('replied_to_local_media_path', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _readByUidsJsonMeta =
      const VerificationMeta('readByUidsJson');
  @override
  late final GeneratedColumn<String> readByUidsJson = GeneratedColumn<String>(
      'read_by_uids_json', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _recipientUidsJsonMeta =
      const VerificationMeta('recipientUidsJson');
  @override
  late final GeneratedColumn<String> recipientUidsJson =
      GeneratedColumn<String>('recipient_uids_json', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isReadMeta = const VerificationMeta('isRead');
  @override
  late final GeneratedColumn<bool> isRead = GeneratedColumn<bool>(
      'is_read', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_read" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _isInternalMeta =
      const VerificationMeta('isInternal');
  @override
  late final GeneratedColumn<bool> isInternal = GeneratedColumn<bool>(
      'is_internal', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_internal" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isDeletedForMeMeta =
      const VerificationMeta('isDeletedForMe');
  @override
  late final GeneratedColumn<bool> isDeletedForMe = GeneratedColumn<bool>(
      'is_deleted_for_me', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_deleted_for_me" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isDeletedForEveryoneMeta =
      const VerificationMeta('isDeletedForEveryone');
  @override
  late final GeneratedColumn<bool> isDeletedForEveryone = GeneratedColumn<bool>(
      'is_deleted_for_everyone', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_deleted_for_everyone" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        complaintId,
        senderId,
        senderName,
        senderRole,
        isManager,
        message,
        messageType,
        remoteMediaUrlsJson,
        localMediaPathsJson,
        durationSeconds,
        fileSizeBytes,
        thumbUrl,
        videoDurationSeconds,
        uploadStatus,
        retryAttempts,
        lastError,
        downloadStatus,
        transferProgress,
        repliedToMsgId,
        repliedToText,
        repliedToSenderName,
        repliedToMediaUrlsJson,
        repliedToThumbUrl,
        repliedToLocalMediaPath,
        readByUidsJson,
        recipientUidsJson,
        isRead,
        isInternal,
        isDeletedForMe,
        isDeletedForEveryone,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_chat_messages';
  @override
  VerificationContext validateIntegrity(
      Insertable<HousingLocalChatMessage> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('complaint_id')) {
      context.handle(
          _complaintIdMeta,
          complaintId.isAcceptableOrUnknown(
              data['complaint_id']!, _complaintIdMeta));
    } else if (isInserting) {
      context.missing(_complaintIdMeta);
    }
    if (data.containsKey('sender_id')) {
      context.handle(_senderIdMeta,
          senderId.isAcceptableOrUnknown(data['sender_id']!, _senderIdMeta));
    } else if (isInserting) {
      context.missing(_senderIdMeta);
    }
    if (data.containsKey('sender_name')) {
      context.handle(
          _senderNameMeta,
          senderName.isAcceptableOrUnknown(
              data['sender_name']!, _senderNameMeta));
    }
    if (data.containsKey('sender_role')) {
      context.handle(
          _senderRoleMeta,
          senderRole.isAcceptableOrUnknown(
              data['sender_role']!, _senderRoleMeta));
    }
    if (data.containsKey('is_manager')) {
      context.handle(_isManagerMeta,
          isManager.isAcceptableOrUnknown(data['is_manager']!, _isManagerMeta));
    }
    if (data.containsKey('message')) {
      context.handle(_messageMeta,
          message.isAcceptableOrUnknown(data['message']!, _messageMeta));
    }
    if (data.containsKey('message_type')) {
      context.handle(
          _messageTypeMeta,
          messageType.isAcceptableOrUnknown(
              data['message_type']!, _messageTypeMeta));
    }
    if (data.containsKey('remote_media_urls_json')) {
      context.handle(
          _remoteMediaUrlsJsonMeta,
          remoteMediaUrlsJson.isAcceptableOrUnknown(
              data['remote_media_urls_json']!, _remoteMediaUrlsJsonMeta));
    }
    if (data.containsKey('local_media_paths_json')) {
      context.handle(
          _localMediaPathsJsonMeta,
          localMediaPathsJson.isAcceptableOrUnknown(
              data['local_media_paths_json']!, _localMediaPathsJsonMeta));
    }
    if (data.containsKey('duration_seconds')) {
      context.handle(
          _durationSecondsMeta,
          durationSeconds.isAcceptableOrUnknown(
              data['duration_seconds']!, _durationSecondsMeta));
    }
    if (data.containsKey('file_size_bytes')) {
      context.handle(
          _fileSizeBytesMeta,
          fileSizeBytes.isAcceptableOrUnknown(
              data['file_size_bytes']!, _fileSizeBytesMeta));
    }
    if (data.containsKey('thumb_url')) {
      context.handle(_thumbUrlMeta,
          thumbUrl.isAcceptableOrUnknown(data['thumb_url']!, _thumbUrlMeta));
    }
    if (data.containsKey('video_duration_seconds')) {
      context.handle(
          _videoDurationSecondsMeta,
          videoDurationSeconds.isAcceptableOrUnknown(
              data['video_duration_seconds']!, _videoDurationSecondsMeta));
    }
    if (data.containsKey('upload_status')) {
      context.handle(
          _uploadStatusMeta,
          uploadStatus.isAcceptableOrUnknown(
              data['upload_status']!, _uploadStatusMeta));
    }
    if (data.containsKey('retry_attempts')) {
      context.handle(
          _retryAttemptsMeta,
          retryAttempts.isAcceptableOrUnknown(
              data['retry_attempts']!, _retryAttemptsMeta));
    }
    if (data.containsKey('last_error')) {
      context.handle(_lastErrorMeta,
          lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta));
    }
    if (data.containsKey('download_status')) {
      context.handle(
          _downloadStatusMeta,
          downloadStatus.isAcceptableOrUnknown(
              data['download_status']!, _downloadStatusMeta));
    }
    if (data.containsKey('transfer_progress')) {
      context.handle(
          _transferProgressMeta,
          transferProgress.isAcceptableOrUnknown(
              data['transfer_progress']!, _transferProgressMeta));
    }
    if (data.containsKey('replied_to_msg_id')) {
      context.handle(
          _repliedToMsgIdMeta,
          repliedToMsgId.isAcceptableOrUnknown(
              data['replied_to_msg_id']!, _repliedToMsgIdMeta));
    }
    if (data.containsKey('replied_to_text')) {
      context.handle(
          _repliedToTextMeta,
          repliedToText.isAcceptableOrUnknown(
              data['replied_to_text']!, _repliedToTextMeta));
    }
    if (data.containsKey('replied_to_sender_name')) {
      context.handle(
          _repliedToSenderNameMeta,
          repliedToSenderName.isAcceptableOrUnknown(
              data['replied_to_sender_name']!, _repliedToSenderNameMeta));
    }
    if (data.containsKey('replied_to_media_urls_json')) {
      context.handle(
          _repliedToMediaUrlsJsonMeta,
          repliedToMediaUrlsJson.isAcceptableOrUnknown(
              data['replied_to_media_urls_json']!,
              _repliedToMediaUrlsJsonMeta));
    }
    if (data.containsKey('replied_to_thumb_url')) {
      context.handle(
          _repliedToThumbUrlMeta,
          repliedToThumbUrl.isAcceptableOrUnknown(
              data['replied_to_thumb_url']!, _repliedToThumbUrlMeta));
    }
    if (data.containsKey('replied_to_local_media_path')) {
      context.handle(
          _repliedToLocalMediaPathMeta,
          repliedToLocalMediaPath.isAcceptableOrUnknown(
              data['replied_to_local_media_path']!,
              _repliedToLocalMediaPathMeta));
    }
    if (data.containsKey('read_by_uids_json')) {
      context.handle(
          _readByUidsJsonMeta,
          readByUidsJson.isAcceptableOrUnknown(
              data['read_by_uids_json']!, _readByUidsJsonMeta));
    }
    if (data.containsKey('recipient_uids_json')) {
      context.handle(
          _recipientUidsJsonMeta,
          recipientUidsJson.isAcceptableOrUnknown(
              data['recipient_uids_json']!, _recipientUidsJsonMeta));
    }
    if (data.containsKey('is_read')) {
      context.handle(_isReadMeta,
          isRead.isAcceptableOrUnknown(data['is_read']!, _isReadMeta));
    }
    if (data.containsKey('is_internal')) {
      context.handle(
          _isInternalMeta,
          isInternal.isAcceptableOrUnknown(
              data['is_internal']!, _isInternalMeta));
    }
    if (data.containsKey('is_deleted_for_me')) {
      context.handle(
          _isDeletedForMeMeta,
          isDeletedForMe.isAcceptableOrUnknown(
              data['is_deleted_for_me']!, _isDeletedForMeMeta));
    }
    if (data.containsKey('is_deleted_for_everyone')) {
      context.handle(
          _isDeletedForEveryoneMeta,
          isDeletedForEveryone.isAcceptableOrUnknown(
              data['is_deleted_for_everyone']!, _isDeletedForEveryoneMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HousingLocalChatMessage map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HousingLocalChatMessage(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      complaintId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}complaint_id'])!,
      senderId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sender_id'])!,
      senderName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sender_name']),
      senderRole: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sender_role']),
      isManager: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_manager'])!,
      message: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}message'])!,
      messageType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}message_type'])!,
      remoteMediaUrlsJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}remote_media_urls_json']),
      localMediaPathsJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}local_media_paths_json']),
      durationSeconds: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}duration_seconds']),
      fileSizeBytes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}file_size_bytes']),
      thumbUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}thumb_url']),
      videoDurationSeconds: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}video_duration_seconds']),
      uploadStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}upload_status'])!,
      retryAttempts: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}retry_attempts'])!,
      lastError: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_error']),
      downloadStatus: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}download_status'])!,
      transferProgress: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}transfer_progress'])!,
      repliedToMsgId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}replied_to_msg_id']),
      repliedToText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}replied_to_text']),
      repliedToSenderName: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}replied_to_sender_name']),
      repliedToMediaUrlsJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}replied_to_media_urls_json']),
      repliedToThumbUrl: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}replied_to_thumb_url']),
      repliedToLocalMediaPath: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}replied_to_local_media_path']),
      readByUidsJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}read_by_uids_json']),
      recipientUidsJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}recipient_uids_json']),
      isRead: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_read'])!,
      isInternal: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_internal'])!,
      isDeletedForMe: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}is_deleted_for_me'])!,
      isDeletedForEveryone: attachedDatabase.typeMapping.read(DriftSqlType.bool,
          data['${effectivePrefix}is_deleted_for_everyone'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $LocalChatMessagesTable createAlias(String alias) {
    return $LocalChatMessagesTable(attachedDatabase, alias);
  }
}

class HousingLocalChatMessage extends DataClass
    implements Insertable<HousingLocalChatMessage> {
  final String id;
  final String complaintId;
  final String senderId;
  final String? senderName;
  final String? senderRole;
  final bool isManager;
  final String message;
  final String messageType;
  final String? remoteMediaUrlsJson;
  final String? localMediaPathsJson;
  final int? durationSeconds;
  final int? fileSizeBytes;
  final String? thumbUrl;
  final int? videoDurationSeconds;
  final String uploadStatus;
  final int retryAttempts;
  final String? lastError;
  final String downloadStatus;
  final double transferProgress;
  final String? repliedToMsgId;
  final String? repliedToText;
  final String? repliedToSenderName;
  final String? repliedToMediaUrlsJson;
  final String? repliedToThumbUrl;
  final String? repliedToLocalMediaPath;
  final String? readByUidsJson;
  final String? recipientUidsJson;
  final bool isRead;
  final bool isInternal;
  final bool isDeletedForMe;
  final bool isDeletedForEveryone;
  final DateTime createdAt;
  final DateTime? updatedAt;
  const HousingLocalChatMessage(
      {required this.id,
      required this.complaintId,
      required this.senderId,
      this.senderName,
      this.senderRole,
      required this.isManager,
      required this.message,
      required this.messageType,
      this.remoteMediaUrlsJson,
      this.localMediaPathsJson,
      this.durationSeconds,
      this.fileSizeBytes,
      this.thumbUrl,
      this.videoDurationSeconds,
      required this.uploadStatus,
      required this.retryAttempts,
      this.lastError,
      required this.downloadStatus,
      required this.transferProgress,
      this.repliedToMsgId,
      this.repliedToText,
      this.repliedToSenderName,
      this.repliedToMediaUrlsJson,
      this.repliedToThumbUrl,
      this.repliedToLocalMediaPath,
      this.readByUidsJson,
      this.recipientUidsJson,
      required this.isRead,
      required this.isInternal,
      required this.isDeletedForMe,
      required this.isDeletedForEveryone,
      required this.createdAt,
      this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['complaint_id'] = Variable<String>(complaintId);
    map['sender_id'] = Variable<String>(senderId);
    if (!nullToAbsent || senderName != null) {
      map['sender_name'] = Variable<String>(senderName);
    }
    if (!nullToAbsent || senderRole != null) {
      map['sender_role'] = Variable<String>(senderRole);
    }
    map['is_manager'] = Variable<bool>(isManager);
    map['message'] = Variable<String>(message);
    map['message_type'] = Variable<String>(messageType);
    if (!nullToAbsent || remoteMediaUrlsJson != null) {
      map['remote_media_urls_json'] = Variable<String>(remoteMediaUrlsJson);
    }
    if (!nullToAbsent || localMediaPathsJson != null) {
      map['local_media_paths_json'] = Variable<String>(localMediaPathsJson);
    }
    if (!nullToAbsent || durationSeconds != null) {
      map['duration_seconds'] = Variable<int>(durationSeconds);
    }
    if (!nullToAbsent || fileSizeBytes != null) {
      map['file_size_bytes'] = Variable<int>(fileSizeBytes);
    }
    if (!nullToAbsent || thumbUrl != null) {
      map['thumb_url'] = Variable<String>(thumbUrl);
    }
    if (!nullToAbsent || videoDurationSeconds != null) {
      map['video_duration_seconds'] = Variable<int>(videoDurationSeconds);
    }
    map['upload_status'] = Variable<String>(uploadStatus);
    map['retry_attempts'] = Variable<int>(retryAttempts);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['download_status'] = Variable<String>(downloadStatus);
    map['transfer_progress'] = Variable<double>(transferProgress);
    if (!nullToAbsent || repliedToMsgId != null) {
      map['replied_to_msg_id'] = Variable<String>(repliedToMsgId);
    }
    if (!nullToAbsent || repliedToText != null) {
      map['replied_to_text'] = Variable<String>(repliedToText);
    }
    if (!nullToAbsent || repliedToSenderName != null) {
      map['replied_to_sender_name'] = Variable<String>(repliedToSenderName);
    }
    if (!nullToAbsent || repliedToMediaUrlsJson != null) {
      map['replied_to_media_urls_json'] =
          Variable<String>(repliedToMediaUrlsJson);
    }
    if (!nullToAbsent || repliedToThumbUrl != null) {
      map['replied_to_thumb_url'] = Variable<String>(repliedToThumbUrl);
    }
    if (!nullToAbsent || repliedToLocalMediaPath != null) {
      map['replied_to_local_media_path'] =
          Variable<String>(repliedToLocalMediaPath);
    }
    if (!nullToAbsent || readByUidsJson != null) {
      map['read_by_uids_json'] = Variable<String>(readByUidsJson);
    }
    if (!nullToAbsent || recipientUidsJson != null) {
      map['recipient_uids_json'] = Variable<String>(recipientUidsJson);
    }
    map['is_read'] = Variable<bool>(isRead);
    map['is_internal'] = Variable<bool>(isInternal);
    map['is_deleted_for_me'] = Variable<bool>(isDeletedForMe);
    map['is_deleted_for_everyone'] = Variable<bool>(isDeletedForEveryone);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  LocalChatMessagesCompanion toCompanion(bool nullToAbsent) {
    return LocalChatMessagesCompanion(
      id: Value(id),
      complaintId: Value(complaintId),
      senderId: Value(senderId),
      senderName: senderName == null && nullToAbsent
          ? const Value.absent()
          : Value(senderName),
      senderRole: senderRole == null && nullToAbsent
          ? const Value.absent()
          : Value(senderRole),
      isManager: Value(isManager),
      message: Value(message),
      messageType: Value(messageType),
      remoteMediaUrlsJson: remoteMediaUrlsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteMediaUrlsJson),
      localMediaPathsJson: localMediaPathsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(localMediaPathsJson),
      durationSeconds: durationSeconds == null && nullToAbsent
          ? const Value.absent()
          : Value(durationSeconds),
      fileSizeBytes: fileSizeBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(fileSizeBytes),
      thumbUrl: thumbUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbUrl),
      videoDurationSeconds: videoDurationSeconds == null && nullToAbsent
          ? const Value.absent()
          : Value(videoDurationSeconds),
      uploadStatus: Value(uploadStatus),
      retryAttempts: Value(retryAttempts),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      downloadStatus: Value(downloadStatus),
      transferProgress: Value(transferProgress),
      repliedToMsgId: repliedToMsgId == null && nullToAbsent
          ? const Value.absent()
          : Value(repliedToMsgId),
      repliedToText: repliedToText == null && nullToAbsent
          ? const Value.absent()
          : Value(repliedToText),
      repliedToSenderName: repliedToSenderName == null && nullToAbsent
          ? const Value.absent()
          : Value(repliedToSenderName),
      repliedToMediaUrlsJson: repliedToMediaUrlsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(repliedToMediaUrlsJson),
      repliedToThumbUrl: repliedToThumbUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(repliedToThumbUrl),
      repliedToLocalMediaPath: repliedToLocalMediaPath == null && nullToAbsent
          ? const Value.absent()
          : Value(repliedToLocalMediaPath),
      readByUidsJson: readByUidsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(readByUidsJson),
      recipientUidsJson: recipientUidsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(recipientUidsJson),
      isRead: Value(isRead),
      isInternal: Value(isInternal),
      isDeletedForMe: Value(isDeletedForMe),
      isDeletedForEveryone: Value(isDeletedForEveryone),
      createdAt: Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory HousingLocalChatMessage.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HousingLocalChatMessage(
      id: serializer.fromJson<String>(json['id']),
      complaintId: serializer.fromJson<String>(json['complaintId']),
      senderId: serializer.fromJson<String>(json['senderId']),
      senderName: serializer.fromJson<String?>(json['senderName']),
      senderRole: serializer.fromJson<String?>(json['senderRole']),
      isManager: serializer.fromJson<bool>(json['isManager']),
      message: serializer.fromJson<String>(json['message']),
      messageType: serializer.fromJson<String>(json['messageType']),
      remoteMediaUrlsJson:
          serializer.fromJson<String?>(json['remoteMediaUrlsJson']),
      localMediaPathsJson:
          serializer.fromJson<String?>(json['localMediaPathsJson']),
      durationSeconds: serializer.fromJson<int?>(json['durationSeconds']),
      fileSizeBytes: serializer.fromJson<int?>(json['fileSizeBytes']),
      thumbUrl: serializer.fromJson<String?>(json['thumbUrl']),
      videoDurationSeconds:
          serializer.fromJson<int?>(json['videoDurationSeconds']),
      uploadStatus: serializer.fromJson<String>(json['uploadStatus']),
      retryAttempts: serializer.fromJson<int>(json['retryAttempts']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      downloadStatus: serializer.fromJson<String>(json['downloadStatus']),
      transferProgress: serializer.fromJson<double>(json['transferProgress']),
      repliedToMsgId: serializer.fromJson<String?>(json['repliedToMsgId']),
      repliedToText: serializer.fromJson<String?>(json['repliedToText']),
      repliedToSenderName:
          serializer.fromJson<String?>(json['repliedToSenderName']),
      repliedToMediaUrlsJson:
          serializer.fromJson<String?>(json['repliedToMediaUrlsJson']),
      repliedToThumbUrl:
          serializer.fromJson<String?>(json['repliedToThumbUrl']),
      repliedToLocalMediaPath:
          serializer.fromJson<String?>(json['repliedToLocalMediaPath']),
      readByUidsJson: serializer.fromJson<String?>(json['readByUidsJson']),
      recipientUidsJson:
          serializer.fromJson<String?>(json['recipientUidsJson']),
      isRead: serializer.fromJson<bool>(json['isRead']),
      isInternal: serializer.fromJson<bool>(json['isInternal']),
      isDeletedForMe: serializer.fromJson<bool>(json['isDeletedForMe']),
      isDeletedForEveryone:
          serializer.fromJson<bool>(json['isDeletedForEveryone']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'complaintId': serializer.toJson<String>(complaintId),
      'senderId': serializer.toJson<String>(senderId),
      'senderName': serializer.toJson<String?>(senderName),
      'senderRole': serializer.toJson<String?>(senderRole),
      'isManager': serializer.toJson<bool>(isManager),
      'message': serializer.toJson<String>(message),
      'messageType': serializer.toJson<String>(messageType),
      'remoteMediaUrlsJson': serializer.toJson<String?>(remoteMediaUrlsJson),
      'localMediaPathsJson': serializer.toJson<String?>(localMediaPathsJson),
      'durationSeconds': serializer.toJson<int?>(durationSeconds),
      'fileSizeBytes': serializer.toJson<int?>(fileSizeBytes),
      'thumbUrl': serializer.toJson<String?>(thumbUrl),
      'videoDurationSeconds': serializer.toJson<int?>(videoDurationSeconds),
      'uploadStatus': serializer.toJson<String>(uploadStatus),
      'retryAttempts': serializer.toJson<int>(retryAttempts),
      'lastError': serializer.toJson<String?>(lastError),
      'downloadStatus': serializer.toJson<String>(downloadStatus),
      'transferProgress': serializer.toJson<double>(transferProgress),
      'repliedToMsgId': serializer.toJson<String?>(repliedToMsgId),
      'repliedToText': serializer.toJson<String?>(repliedToText),
      'repliedToSenderName': serializer.toJson<String?>(repliedToSenderName),
      'repliedToMediaUrlsJson':
          serializer.toJson<String?>(repliedToMediaUrlsJson),
      'repliedToThumbUrl': serializer.toJson<String?>(repliedToThumbUrl),
      'repliedToLocalMediaPath':
          serializer.toJson<String?>(repliedToLocalMediaPath),
      'readByUidsJson': serializer.toJson<String?>(readByUidsJson),
      'recipientUidsJson': serializer.toJson<String?>(recipientUidsJson),
      'isRead': serializer.toJson<bool>(isRead),
      'isInternal': serializer.toJson<bool>(isInternal),
      'isDeletedForMe': serializer.toJson<bool>(isDeletedForMe),
      'isDeletedForEveryone': serializer.toJson<bool>(isDeletedForEveryone),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  HousingLocalChatMessage copyWith(
          {String? id,
          String? complaintId,
          String? senderId,
          Value<String?> senderName = const Value.absent(),
          Value<String?> senderRole = const Value.absent(),
          bool? isManager,
          String? message,
          String? messageType,
          Value<String?> remoteMediaUrlsJson = const Value.absent(),
          Value<String?> localMediaPathsJson = const Value.absent(),
          Value<int?> durationSeconds = const Value.absent(),
          Value<int?> fileSizeBytes = const Value.absent(),
          Value<String?> thumbUrl = const Value.absent(),
          Value<int?> videoDurationSeconds = const Value.absent(),
          String? uploadStatus,
          int? retryAttempts,
          Value<String?> lastError = const Value.absent(),
          String? downloadStatus,
          double? transferProgress,
          Value<String?> repliedToMsgId = const Value.absent(),
          Value<String?> repliedToText = const Value.absent(),
          Value<String?> repliedToSenderName = const Value.absent(),
          Value<String?> repliedToMediaUrlsJson = const Value.absent(),
          Value<String?> repliedToThumbUrl = const Value.absent(),
          Value<String?> repliedToLocalMediaPath = const Value.absent(),
          Value<String?> readByUidsJson = const Value.absent(),
          Value<String?> recipientUidsJson = const Value.absent(),
          bool? isRead,
          bool? isInternal,
          bool? isDeletedForMe,
          bool? isDeletedForEveryone,
          DateTime? createdAt,
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      HousingLocalChatMessage(
        id: id ?? this.id,
        complaintId: complaintId ?? this.complaintId,
        senderId: senderId ?? this.senderId,
        senderName: senderName.present ? senderName.value : this.senderName,
        senderRole: senderRole.present ? senderRole.value : this.senderRole,
        isManager: isManager ?? this.isManager,
        message: message ?? this.message,
        messageType: messageType ?? this.messageType,
        remoteMediaUrlsJson: remoteMediaUrlsJson.present
            ? remoteMediaUrlsJson.value
            : this.remoteMediaUrlsJson,
        localMediaPathsJson: localMediaPathsJson.present
            ? localMediaPathsJson.value
            : this.localMediaPathsJson,
        durationSeconds: durationSeconds.present
            ? durationSeconds.value
            : this.durationSeconds,
        fileSizeBytes:
            fileSizeBytes.present ? fileSizeBytes.value : this.fileSizeBytes,
        thumbUrl: thumbUrl.present ? thumbUrl.value : this.thumbUrl,
        videoDurationSeconds: videoDurationSeconds.present
            ? videoDurationSeconds.value
            : this.videoDurationSeconds,
        uploadStatus: uploadStatus ?? this.uploadStatus,
        retryAttempts: retryAttempts ?? this.retryAttempts,
        lastError: lastError.present ? lastError.value : this.lastError,
        downloadStatus: downloadStatus ?? this.downloadStatus,
        transferProgress: transferProgress ?? this.transferProgress,
        repliedToMsgId:
            repliedToMsgId.present ? repliedToMsgId.value : this.repliedToMsgId,
        repliedToText:
            repliedToText.present ? repliedToText.value : this.repliedToText,
        repliedToSenderName: repliedToSenderName.present
            ? repliedToSenderName.value
            : this.repliedToSenderName,
        repliedToMediaUrlsJson: repliedToMediaUrlsJson.present
            ? repliedToMediaUrlsJson.value
            : this.repliedToMediaUrlsJson,
        repliedToThumbUrl: repliedToThumbUrl.present
            ? repliedToThumbUrl.value
            : this.repliedToThumbUrl,
        repliedToLocalMediaPath: repliedToLocalMediaPath.present
            ? repliedToLocalMediaPath.value
            : this.repliedToLocalMediaPath,
        readByUidsJson:
            readByUidsJson.present ? readByUidsJson.value : this.readByUidsJson,
        recipientUidsJson: recipientUidsJson.present
            ? recipientUidsJson.value
            : this.recipientUidsJson,
        isRead: isRead ?? this.isRead,
        isInternal: isInternal ?? this.isInternal,
        isDeletedForMe: isDeletedForMe ?? this.isDeletedForMe,
        isDeletedForEveryone: isDeletedForEveryone ?? this.isDeletedForEveryone,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  HousingLocalChatMessage copyWithCompanion(LocalChatMessagesCompanion data) {
    return HousingLocalChatMessage(
      id: data.id.present ? data.id.value : this.id,
      complaintId:
          data.complaintId.present ? data.complaintId.value : this.complaintId,
      senderId: data.senderId.present ? data.senderId.value : this.senderId,
      senderName:
          data.senderName.present ? data.senderName.value : this.senderName,
      senderRole:
          data.senderRole.present ? data.senderRole.value : this.senderRole,
      isManager: data.isManager.present ? data.isManager.value : this.isManager,
      message: data.message.present ? data.message.value : this.message,
      messageType:
          data.messageType.present ? data.messageType.value : this.messageType,
      remoteMediaUrlsJson: data.remoteMediaUrlsJson.present
          ? data.remoteMediaUrlsJson.value
          : this.remoteMediaUrlsJson,
      localMediaPathsJson: data.localMediaPathsJson.present
          ? data.localMediaPathsJson.value
          : this.localMediaPathsJson,
      durationSeconds: data.durationSeconds.present
          ? data.durationSeconds.value
          : this.durationSeconds,
      fileSizeBytes: data.fileSizeBytes.present
          ? data.fileSizeBytes.value
          : this.fileSizeBytes,
      thumbUrl: data.thumbUrl.present ? data.thumbUrl.value : this.thumbUrl,
      videoDurationSeconds: data.videoDurationSeconds.present
          ? data.videoDurationSeconds.value
          : this.videoDurationSeconds,
      uploadStatus: data.uploadStatus.present
          ? data.uploadStatus.value
          : this.uploadStatus,
      retryAttempts: data.retryAttempts.present
          ? data.retryAttempts.value
          : this.retryAttempts,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      downloadStatus: data.downloadStatus.present
          ? data.downloadStatus.value
          : this.downloadStatus,
      transferProgress: data.transferProgress.present
          ? data.transferProgress.value
          : this.transferProgress,
      repliedToMsgId: data.repliedToMsgId.present
          ? data.repliedToMsgId.value
          : this.repliedToMsgId,
      repliedToText: data.repliedToText.present
          ? data.repliedToText.value
          : this.repliedToText,
      repliedToSenderName: data.repliedToSenderName.present
          ? data.repliedToSenderName.value
          : this.repliedToSenderName,
      repliedToMediaUrlsJson: data.repliedToMediaUrlsJson.present
          ? data.repliedToMediaUrlsJson.value
          : this.repliedToMediaUrlsJson,
      repliedToThumbUrl: data.repliedToThumbUrl.present
          ? data.repliedToThumbUrl.value
          : this.repliedToThumbUrl,
      repliedToLocalMediaPath: data.repliedToLocalMediaPath.present
          ? data.repliedToLocalMediaPath.value
          : this.repliedToLocalMediaPath,
      readByUidsJson: data.readByUidsJson.present
          ? data.readByUidsJson.value
          : this.readByUidsJson,
      recipientUidsJson: data.recipientUidsJson.present
          ? data.recipientUidsJson.value
          : this.recipientUidsJson,
      isRead: data.isRead.present ? data.isRead.value : this.isRead,
      isInternal:
          data.isInternal.present ? data.isInternal.value : this.isInternal,
      isDeletedForMe: data.isDeletedForMe.present
          ? data.isDeletedForMe.value
          : this.isDeletedForMe,
      isDeletedForEveryone: data.isDeletedForEveryone.present
          ? data.isDeletedForEveryone.value
          : this.isDeletedForEveryone,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HousingLocalChatMessage(')
          ..write('id: $id, ')
          ..write('complaintId: $complaintId, ')
          ..write('senderId: $senderId, ')
          ..write('senderName: $senderName, ')
          ..write('senderRole: $senderRole, ')
          ..write('isManager: $isManager, ')
          ..write('message: $message, ')
          ..write('messageType: $messageType, ')
          ..write('remoteMediaUrlsJson: $remoteMediaUrlsJson, ')
          ..write('localMediaPathsJson: $localMediaPathsJson, ')
          ..write('durationSeconds: $durationSeconds, ')
          ..write('fileSizeBytes: $fileSizeBytes, ')
          ..write('thumbUrl: $thumbUrl, ')
          ..write('videoDurationSeconds: $videoDurationSeconds, ')
          ..write('uploadStatus: $uploadStatus, ')
          ..write('retryAttempts: $retryAttempts, ')
          ..write('lastError: $lastError, ')
          ..write('downloadStatus: $downloadStatus, ')
          ..write('transferProgress: $transferProgress, ')
          ..write('repliedToMsgId: $repliedToMsgId, ')
          ..write('repliedToText: $repliedToText, ')
          ..write('repliedToSenderName: $repliedToSenderName, ')
          ..write('repliedToMediaUrlsJson: $repliedToMediaUrlsJson, ')
          ..write('repliedToThumbUrl: $repliedToThumbUrl, ')
          ..write('repliedToLocalMediaPath: $repliedToLocalMediaPath, ')
          ..write('readByUidsJson: $readByUidsJson, ')
          ..write('recipientUidsJson: $recipientUidsJson, ')
          ..write('isRead: $isRead, ')
          ..write('isInternal: $isInternal, ')
          ..write('isDeletedForMe: $isDeletedForMe, ')
          ..write('isDeletedForEveryone: $isDeletedForEveryone, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        complaintId,
        senderId,
        senderName,
        senderRole,
        isManager,
        message,
        messageType,
        remoteMediaUrlsJson,
        localMediaPathsJson,
        durationSeconds,
        fileSizeBytes,
        thumbUrl,
        videoDurationSeconds,
        uploadStatus,
        retryAttempts,
        lastError,
        downloadStatus,
        transferProgress,
        repliedToMsgId,
        repliedToText,
        repliedToSenderName,
        repliedToMediaUrlsJson,
        repliedToThumbUrl,
        repliedToLocalMediaPath,
        readByUidsJson,
        recipientUidsJson,
        isRead,
        isInternal,
        isDeletedForMe,
        isDeletedForEveryone,
        createdAt,
        updatedAt
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HousingLocalChatMessage &&
          other.id == this.id &&
          other.complaintId == this.complaintId &&
          other.senderId == this.senderId &&
          other.senderName == this.senderName &&
          other.senderRole == this.senderRole &&
          other.isManager == this.isManager &&
          other.message == this.message &&
          other.messageType == this.messageType &&
          other.remoteMediaUrlsJson == this.remoteMediaUrlsJson &&
          other.localMediaPathsJson == this.localMediaPathsJson &&
          other.durationSeconds == this.durationSeconds &&
          other.fileSizeBytes == this.fileSizeBytes &&
          other.thumbUrl == this.thumbUrl &&
          other.videoDurationSeconds == this.videoDurationSeconds &&
          other.uploadStatus == this.uploadStatus &&
          other.retryAttempts == this.retryAttempts &&
          other.lastError == this.lastError &&
          other.downloadStatus == this.downloadStatus &&
          other.transferProgress == this.transferProgress &&
          other.repliedToMsgId == this.repliedToMsgId &&
          other.repliedToText == this.repliedToText &&
          other.repliedToSenderName == this.repliedToSenderName &&
          other.repliedToMediaUrlsJson == this.repliedToMediaUrlsJson &&
          other.repliedToThumbUrl == this.repliedToThumbUrl &&
          other.repliedToLocalMediaPath == this.repliedToLocalMediaPath &&
          other.readByUidsJson == this.readByUidsJson &&
          other.recipientUidsJson == this.recipientUidsJson &&
          other.isRead == this.isRead &&
          other.isInternal == this.isInternal &&
          other.isDeletedForMe == this.isDeletedForMe &&
          other.isDeletedForEveryone == this.isDeletedForEveryone &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class LocalChatMessagesCompanion
    extends UpdateCompanion<HousingLocalChatMessage> {
  final Value<String> id;
  final Value<String> complaintId;
  final Value<String> senderId;
  final Value<String?> senderName;
  final Value<String?> senderRole;
  final Value<bool> isManager;
  final Value<String> message;
  final Value<String> messageType;
  final Value<String?> remoteMediaUrlsJson;
  final Value<String?> localMediaPathsJson;
  final Value<int?> durationSeconds;
  final Value<int?> fileSizeBytes;
  final Value<String?> thumbUrl;
  final Value<int?> videoDurationSeconds;
  final Value<String> uploadStatus;
  final Value<int> retryAttempts;
  final Value<String?> lastError;
  final Value<String> downloadStatus;
  final Value<double> transferProgress;
  final Value<String?> repliedToMsgId;
  final Value<String?> repliedToText;
  final Value<String?> repliedToSenderName;
  final Value<String?> repliedToMediaUrlsJson;
  final Value<String?> repliedToThumbUrl;
  final Value<String?> repliedToLocalMediaPath;
  final Value<String?> readByUidsJson;
  final Value<String?> recipientUidsJson;
  final Value<bool> isRead;
  final Value<bool> isInternal;
  final Value<bool> isDeletedForMe;
  final Value<bool> isDeletedForEveryone;
  final Value<DateTime> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const LocalChatMessagesCompanion({
    this.id = const Value.absent(),
    this.complaintId = const Value.absent(),
    this.senderId = const Value.absent(),
    this.senderName = const Value.absent(),
    this.senderRole = const Value.absent(),
    this.isManager = const Value.absent(),
    this.message = const Value.absent(),
    this.messageType = const Value.absent(),
    this.remoteMediaUrlsJson = const Value.absent(),
    this.localMediaPathsJson = const Value.absent(),
    this.durationSeconds = const Value.absent(),
    this.fileSizeBytes = const Value.absent(),
    this.thumbUrl = const Value.absent(),
    this.videoDurationSeconds = const Value.absent(),
    this.uploadStatus = const Value.absent(),
    this.retryAttempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.downloadStatus = const Value.absent(),
    this.transferProgress = const Value.absent(),
    this.repliedToMsgId = const Value.absent(),
    this.repliedToText = const Value.absent(),
    this.repliedToSenderName = const Value.absent(),
    this.repliedToMediaUrlsJson = const Value.absent(),
    this.repliedToThumbUrl = const Value.absent(),
    this.repliedToLocalMediaPath = const Value.absent(),
    this.readByUidsJson = const Value.absent(),
    this.recipientUidsJson = const Value.absent(),
    this.isRead = const Value.absent(),
    this.isInternal = const Value.absent(),
    this.isDeletedForMe = const Value.absent(),
    this.isDeletedForEveryone = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalChatMessagesCompanion.insert({
    required String id,
    required String complaintId,
    required String senderId,
    this.senderName = const Value.absent(),
    this.senderRole = const Value.absent(),
    this.isManager = const Value.absent(),
    this.message = const Value.absent(),
    this.messageType = const Value.absent(),
    this.remoteMediaUrlsJson = const Value.absent(),
    this.localMediaPathsJson = const Value.absent(),
    this.durationSeconds = const Value.absent(),
    this.fileSizeBytes = const Value.absent(),
    this.thumbUrl = const Value.absent(),
    this.videoDurationSeconds = const Value.absent(),
    this.uploadStatus = const Value.absent(),
    this.retryAttempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.downloadStatus = const Value.absent(),
    this.transferProgress = const Value.absent(),
    this.repliedToMsgId = const Value.absent(),
    this.repliedToText = const Value.absent(),
    this.repliedToSenderName = const Value.absent(),
    this.repliedToMediaUrlsJson = const Value.absent(),
    this.repliedToThumbUrl = const Value.absent(),
    this.repliedToLocalMediaPath = const Value.absent(),
    this.readByUidsJson = const Value.absent(),
    this.recipientUidsJson = const Value.absent(),
    this.isRead = const Value.absent(),
    this.isInternal = const Value.absent(),
    this.isDeletedForMe = const Value.absent(),
    this.isDeletedForEveryone = const Value.absent(),
    required DateTime createdAt,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        complaintId = Value(complaintId),
        senderId = Value(senderId),
        createdAt = Value(createdAt);
  static Insertable<HousingLocalChatMessage> custom({
    Expression<String>? id,
    Expression<String>? complaintId,
    Expression<String>? senderId,
    Expression<String>? senderName,
    Expression<String>? senderRole,
    Expression<bool>? isManager,
    Expression<String>? message,
    Expression<String>? messageType,
    Expression<String>? remoteMediaUrlsJson,
    Expression<String>? localMediaPathsJson,
    Expression<int>? durationSeconds,
    Expression<int>? fileSizeBytes,
    Expression<String>? thumbUrl,
    Expression<int>? videoDurationSeconds,
    Expression<String>? uploadStatus,
    Expression<int>? retryAttempts,
    Expression<String>? lastError,
    Expression<String>? downloadStatus,
    Expression<double>? transferProgress,
    Expression<String>? repliedToMsgId,
    Expression<String>? repliedToText,
    Expression<String>? repliedToSenderName,
    Expression<String>? repliedToMediaUrlsJson,
    Expression<String>? repliedToThumbUrl,
    Expression<String>? repliedToLocalMediaPath,
    Expression<String>? readByUidsJson,
    Expression<String>? recipientUidsJson,
    Expression<bool>? isRead,
    Expression<bool>? isInternal,
    Expression<bool>? isDeletedForMe,
    Expression<bool>? isDeletedForEveryone,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (complaintId != null) 'complaint_id': complaintId,
      if (senderId != null) 'sender_id': senderId,
      if (senderName != null) 'sender_name': senderName,
      if (senderRole != null) 'sender_role': senderRole,
      if (isManager != null) 'is_manager': isManager,
      if (message != null) 'message': message,
      if (messageType != null) 'message_type': messageType,
      if (remoteMediaUrlsJson != null)
        'remote_media_urls_json': remoteMediaUrlsJson,
      if (localMediaPathsJson != null)
        'local_media_paths_json': localMediaPathsJson,
      if (durationSeconds != null) 'duration_seconds': durationSeconds,
      if (fileSizeBytes != null) 'file_size_bytes': fileSizeBytes,
      if (thumbUrl != null) 'thumb_url': thumbUrl,
      if (videoDurationSeconds != null)
        'video_duration_seconds': videoDurationSeconds,
      if (uploadStatus != null) 'upload_status': uploadStatus,
      if (retryAttempts != null) 'retry_attempts': retryAttempts,
      if (lastError != null) 'last_error': lastError,
      if (downloadStatus != null) 'download_status': downloadStatus,
      if (transferProgress != null) 'transfer_progress': transferProgress,
      if (repliedToMsgId != null) 'replied_to_msg_id': repliedToMsgId,
      if (repliedToText != null) 'replied_to_text': repliedToText,
      if (repliedToSenderName != null)
        'replied_to_sender_name': repliedToSenderName,
      if (repliedToMediaUrlsJson != null)
        'replied_to_media_urls_json': repliedToMediaUrlsJson,
      if (repliedToThumbUrl != null) 'replied_to_thumb_url': repliedToThumbUrl,
      if (repliedToLocalMediaPath != null)
        'replied_to_local_media_path': repliedToLocalMediaPath,
      if (readByUidsJson != null) 'read_by_uids_json': readByUidsJson,
      if (recipientUidsJson != null) 'recipient_uids_json': recipientUidsJson,
      if (isRead != null) 'is_read': isRead,
      if (isInternal != null) 'is_internal': isInternal,
      if (isDeletedForMe != null) 'is_deleted_for_me': isDeletedForMe,
      if (isDeletedForEveryone != null)
        'is_deleted_for_everyone': isDeletedForEveryone,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalChatMessagesCompanion copyWith(
      {Value<String>? id,
      Value<String>? complaintId,
      Value<String>? senderId,
      Value<String?>? senderName,
      Value<String?>? senderRole,
      Value<bool>? isManager,
      Value<String>? message,
      Value<String>? messageType,
      Value<String?>? remoteMediaUrlsJson,
      Value<String?>? localMediaPathsJson,
      Value<int?>? durationSeconds,
      Value<int?>? fileSizeBytes,
      Value<String?>? thumbUrl,
      Value<int?>? videoDurationSeconds,
      Value<String>? uploadStatus,
      Value<int>? retryAttempts,
      Value<String?>? lastError,
      Value<String>? downloadStatus,
      Value<double>? transferProgress,
      Value<String?>? repliedToMsgId,
      Value<String?>? repliedToText,
      Value<String?>? repliedToSenderName,
      Value<String?>? repliedToMediaUrlsJson,
      Value<String?>? repliedToThumbUrl,
      Value<String?>? repliedToLocalMediaPath,
      Value<String?>? readByUidsJson,
      Value<String?>? recipientUidsJson,
      Value<bool>? isRead,
      Value<bool>? isInternal,
      Value<bool>? isDeletedForMe,
      Value<bool>? isDeletedForEveryone,
      Value<DateTime>? createdAt,
      Value<DateTime?>? updatedAt,
      Value<int>? rowid}) {
    return LocalChatMessagesCompanion(
      id: id ?? this.id,
      complaintId: complaintId ?? this.complaintId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderRole: senderRole ?? this.senderRole,
      isManager: isManager ?? this.isManager,
      message: message ?? this.message,
      messageType: messageType ?? this.messageType,
      remoteMediaUrlsJson: remoteMediaUrlsJson ?? this.remoteMediaUrlsJson,
      localMediaPathsJson: localMediaPathsJson ?? this.localMediaPathsJson,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      thumbUrl: thumbUrl ?? this.thumbUrl,
      videoDurationSeconds: videoDurationSeconds ?? this.videoDurationSeconds,
      uploadStatus: uploadStatus ?? this.uploadStatus,
      retryAttempts: retryAttempts ?? this.retryAttempts,
      lastError: lastError ?? this.lastError,
      downloadStatus: downloadStatus ?? this.downloadStatus,
      transferProgress: transferProgress ?? this.transferProgress,
      repliedToMsgId: repliedToMsgId ?? this.repliedToMsgId,
      repliedToText: repliedToText ?? this.repliedToText,
      repliedToSenderName: repliedToSenderName ?? this.repliedToSenderName,
      repliedToMediaUrlsJson:
          repliedToMediaUrlsJson ?? this.repliedToMediaUrlsJson,
      repliedToThumbUrl: repliedToThumbUrl ?? this.repliedToThumbUrl,
      repliedToLocalMediaPath:
          repliedToLocalMediaPath ?? this.repliedToLocalMediaPath,
      readByUidsJson: readByUidsJson ?? this.readByUidsJson,
      recipientUidsJson: recipientUidsJson ?? this.recipientUidsJson,
      isRead: isRead ?? this.isRead,
      isInternal: isInternal ?? this.isInternal,
      isDeletedForMe: isDeletedForMe ?? this.isDeletedForMe,
      isDeletedForEveryone: isDeletedForEveryone ?? this.isDeletedForEveryone,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (complaintId.present) {
      map['complaint_id'] = Variable<String>(complaintId.value);
    }
    if (senderId.present) {
      map['sender_id'] = Variable<String>(senderId.value);
    }
    if (senderName.present) {
      map['sender_name'] = Variable<String>(senderName.value);
    }
    if (senderRole.present) {
      map['sender_role'] = Variable<String>(senderRole.value);
    }
    if (isManager.present) {
      map['is_manager'] = Variable<bool>(isManager.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (messageType.present) {
      map['message_type'] = Variable<String>(messageType.value);
    }
    if (remoteMediaUrlsJson.present) {
      map['remote_media_urls_json'] =
          Variable<String>(remoteMediaUrlsJson.value);
    }
    if (localMediaPathsJson.present) {
      map['local_media_paths_json'] =
          Variable<String>(localMediaPathsJson.value);
    }
    if (durationSeconds.present) {
      map['duration_seconds'] = Variable<int>(durationSeconds.value);
    }
    if (fileSizeBytes.present) {
      map['file_size_bytes'] = Variable<int>(fileSizeBytes.value);
    }
    if (thumbUrl.present) {
      map['thumb_url'] = Variable<String>(thumbUrl.value);
    }
    if (videoDurationSeconds.present) {
      map['video_duration_seconds'] = Variable<int>(videoDurationSeconds.value);
    }
    if (uploadStatus.present) {
      map['upload_status'] = Variable<String>(uploadStatus.value);
    }
    if (retryAttempts.present) {
      map['retry_attempts'] = Variable<int>(retryAttempts.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (downloadStatus.present) {
      map['download_status'] = Variable<String>(downloadStatus.value);
    }
    if (transferProgress.present) {
      map['transfer_progress'] = Variable<double>(transferProgress.value);
    }
    if (repliedToMsgId.present) {
      map['replied_to_msg_id'] = Variable<String>(repliedToMsgId.value);
    }
    if (repliedToText.present) {
      map['replied_to_text'] = Variable<String>(repliedToText.value);
    }
    if (repliedToSenderName.present) {
      map['replied_to_sender_name'] =
          Variable<String>(repliedToSenderName.value);
    }
    if (repliedToMediaUrlsJson.present) {
      map['replied_to_media_urls_json'] =
          Variable<String>(repliedToMediaUrlsJson.value);
    }
    if (repliedToThumbUrl.present) {
      map['replied_to_thumb_url'] = Variable<String>(repliedToThumbUrl.value);
    }
    if (repliedToLocalMediaPath.present) {
      map['replied_to_local_media_path'] =
          Variable<String>(repliedToLocalMediaPath.value);
    }
    if (readByUidsJson.present) {
      map['read_by_uids_json'] = Variable<String>(readByUidsJson.value);
    }
    if (recipientUidsJson.present) {
      map['recipient_uids_json'] = Variable<String>(recipientUidsJson.value);
    }
    if (isRead.present) {
      map['is_read'] = Variable<bool>(isRead.value);
    }
    if (isInternal.present) {
      map['is_internal'] = Variable<bool>(isInternal.value);
    }
    if (isDeletedForMe.present) {
      map['is_deleted_for_me'] = Variable<bool>(isDeletedForMe.value);
    }
    if (isDeletedForEveryone.present) {
      map['is_deleted_for_everyone'] =
          Variable<bool>(isDeletedForEveryone.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalChatMessagesCompanion(')
          ..write('id: $id, ')
          ..write('complaintId: $complaintId, ')
          ..write('senderId: $senderId, ')
          ..write('senderName: $senderName, ')
          ..write('senderRole: $senderRole, ')
          ..write('isManager: $isManager, ')
          ..write('message: $message, ')
          ..write('messageType: $messageType, ')
          ..write('remoteMediaUrlsJson: $remoteMediaUrlsJson, ')
          ..write('localMediaPathsJson: $localMediaPathsJson, ')
          ..write('durationSeconds: $durationSeconds, ')
          ..write('fileSizeBytes: $fileSizeBytes, ')
          ..write('thumbUrl: $thumbUrl, ')
          ..write('videoDurationSeconds: $videoDurationSeconds, ')
          ..write('uploadStatus: $uploadStatus, ')
          ..write('retryAttempts: $retryAttempts, ')
          ..write('lastError: $lastError, ')
          ..write('downloadStatus: $downloadStatus, ')
          ..write('transferProgress: $transferProgress, ')
          ..write('repliedToMsgId: $repliedToMsgId, ')
          ..write('repliedToText: $repliedToText, ')
          ..write('repliedToSenderName: $repliedToSenderName, ')
          ..write('repliedToMediaUrlsJson: $repliedToMediaUrlsJson, ')
          ..write('repliedToThumbUrl: $repliedToThumbUrl, ')
          ..write('repliedToLocalMediaPath: $repliedToLocalMediaPath, ')
          ..write('readByUidsJson: $readByUidsJson, ')
          ..write('recipientUidsJson: $recipientUidsJson, ')
          ..write('isRead: $isRead, ')
          ..write('isInternal: $isInternal, ')
          ..write('isDeletedForMe: $isDeletedForMe, ')
          ..write('isDeletedForEveryone: $isDeletedForEveryone, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalComplaintsTable extends LocalComplaints
    with TableInfo<$LocalComplaintsTable, HousingLocalComplaintRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalComplaintsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _complaintIdMeta =
      const VerificationMeta('complaintId');
  @override
  late final GeneratedColumn<String> complaintId = GeneratedColumn<String>(
      'complaint_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _estateIdMeta =
      const VerificationMeta('estateId');
  @override
  late final GeneratedColumn<String> estateId = GeneratedColumn<String>(
      'estate_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
      'user_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _complaintJsonMeta =
      const VerificationMeta('complaintJson');
  @override
  late final GeneratedColumn<String> complaintJson = GeneratedColumn<String>(
      'complaint_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [complaintId, estateId, userId, updatedAt, createdAt, complaintJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_complaints';
  @override
  VerificationContext validateIntegrity(
      Insertable<HousingLocalComplaintRecord> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('complaint_id')) {
      context.handle(
          _complaintIdMeta,
          complaintId.isAcceptableOrUnknown(
              data['complaint_id']!, _complaintIdMeta));
    } else if (isInserting) {
      context.missing(_complaintIdMeta);
    }
    if (data.containsKey('estate_id')) {
      context.handle(_estateIdMeta,
          estateId.isAcceptableOrUnknown(data['estate_id']!, _estateIdMeta));
    } else if (isInserting) {
      context.missing(_estateIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('complaint_json')) {
      context.handle(
          _complaintJsonMeta,
          complaintJson.isAcceptableOrUnknown(
              data['complaint_json']!, _complaintJsonMeta));
    } else if (isInserting) {
      context.missing(_complaintJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {estateId, complaintId};
  @override
  HousingLocalComplaintRecord map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HousingLocalComplaintRecord(
      complaintId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}complaint_id'])!,
      estateId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}estate_id'])!,
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_id'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      complaintJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}complaint_json'])!,
    );
  }

  @override
  $LocalComplaintsTable createAlias(String alias) {
    return $LocalComplaintsTable(attachedDatabase, alias);
  }
}

class HousingLocalComplaintRecord extends DataClass
    implements Insertable<HousingLocalComplaintRecord> {
  final String complaintId;
  final String estateId;
  final String userId;
  final DateTime updatedAt;
  final DateTime createdAt;
  final String complaintJson;
  const HousingLocalComplaintRecord(
      {required this.complaintId,
      required this.estateId,
      required this.userId,
      required this.updatedAt,
      required this.createdAt,
      required this.complaintJson});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['complaint_id'] = Variable<String>(complaintId);
    map['estate_id'] = Variable<String>(estateId);
    map['user_id'] = Variable<String>(userId);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['complaint_json'] = Variable<String>(complaintJson);
    return map;
  }

  LocalComplaintsCompanion toCompanion(bool nullToAbsent) {
    return LocalComplaintsCompanion(
      complaintId: Value(complaintId),
      estateId: Value(estateId),
      userId: Value(userId),
      updatedAt: Value(updatedAt),
      createdAt: Value(createdAt),
      complaintJson: Value(complaintJson),
    );
  }

  factory HousingLocalComplaintRecord.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HousingLocalComplaintRecord(
      complaintId: serializer.fromJson<String>(json['complaintId']),
      estateId: serializer.fromJson<String>(json['estateId']),
      userId: serializer.fromJson<String>(json['userId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      complaintJson: serializer.fromJson<String>(json['complaintJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'complaintId': serializer.toJson<String>(complaintId),
      'estateId': serializer.toJson<String>(estateId),
      'userId': serializer.toJson<String>(userId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'complaintJson': serializer.toJson<String>(complaintJson),
    };
  }

  HousingLocalComplaintRecord copyWith(
          {String? complaintId,
          String? estateId,
          String? userId,
          DateTime? updatedAt,
          DateTime? createdAt,
          String? complaintJson}) =>
      HousingLocalComplaintRecord(
        complaintId: complaintId ?? this.complaintId,
        estateId: estateId ?? this.estateId,
        userId: userId ?? this.userId,
        updatedAt: updatedAt ?? this.updatedAt,
        createdAt: createdAt ?? this.createdAt,
        complaintJson: complaintJson ?? this.complaintJson,
      );
  HousingLocalComplaintRecord copyWithCompanion(LocalComplaintsCompanion data) {
    return HousingLocalComplaintRecord(
      complaintId:
          data.complaintId.present ? data.complaintId.value : this.complaintId,
      estateId: data.estateId.present ? data.estateId.value : this.estateId,
      userId: data.userId.present ? data.userId.value : this.userId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      complaintJson: data.complaintJson.present
          ? data.complaintJson.value
          : this.complaintJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HousingLocalComplaintRecord(')
          ..write('complaintId: $complaintId, ')
          ..write('estateId: $estateId, ')
          ..write('userId: $userId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('complaintJson: $complaintJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      complaintId, estateId, userId, updatedAt, createdAt, complaintJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HousingLocalComplaintRecord &&
          other.complaintId == this.complaintId &&
          other.estateId == this.estateId &&
          other.userId == this.userId &&
          other.updatedAt == this.updatedAt &&
          other.createdAt == this.createdAt &&
          other.complaintJson == this.complaintJson);
}

class LocalComplaintsCompanion
    extends UpdateCompanion<HousingLocalComplaintRecord> {
  final Value<String> complaintId;
  final Value<String> estateId;
  final Value<String> userId;
  final Value<DateTime> updatedAt;
  final Value<DateTime> createdAt;
  final Value<String> complaintJson;
  final Value<int> rowid;
  const LocalComplaintsCompanion({
    this.complaintId = const Value.absent(),
    this.estateId = const Value.absent(),
    this.userId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.complaintJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalComplaintsCompanion.insert({
    required String complaintId,
    required String estateId,
    required String userId,
    required DateTime updatedAt,
    required DateTime createdAt,
    required String complaintJson,
    this.rowid = const Value.absent(),
  })  : complaintId = Value(complaintId),
        estateId = Value(estateId),
        userId = Value(userId),
        updatedAt = Value(updatedAt),
        createdAt = Value(createdAt),
        complaintJson = Value(complaintJson);
  static Insertable<HousingLocalComplaintRecord> custom({
    Expression<String>? complaintId,
    Expression<String>? estateId,
    Expression<String>? userId,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? createdAt,
    Expression<String>? complaintJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (complaintId != null) 'complaint_id': complaintId,
      if (estateId != null) 'estate_id': estateId,
      if (userId != null) 'user_id': userId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (complaintJson != null) 'complaint_json': complaintJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalComplaintsCompanion copyWith(
      {Value<String>? complaintId,
      Value<String>? estateId,
      Value<String>? userId,
      Value<DateTime>? updatedAt,
      Value<DateTime>? createdAt,
      Value<String>? complaintJson,
      Value<int>? rowid}) {
    return LocalComplaintsCompanion(
      complaintId: complaintId ?? this.complaintId,
      estateId: estateId ?? this.estateId,
      userId: userId ?? this.userId,
      updatedAt: updatedAt ?? this.updatedAt,
      createdAt: createdAt ?? this.createdAt,
      complaintJson: complaintJson ?? this.complaintJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (complaintId.present) {
      map['complaint_id'] = Variable<String>(complaintId.value);
    }
    if (estateId.present) {
      map['estate_id'] = Variable<String>(estateId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (complaintJson.present) {
      map['complaint_json'] = Variable<String>(complaintJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalComplaintsCompanion(')
          ..write('complaintId: $complaintId, ')
          ..write('estateId: $estateId, ')
          ..write('userId: $userId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('complaintJson: $complaintJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalDeletionEventCursorsTable extends LocalDeletionEventCursors
    with TableInfo<$LocalDeletionEventCursorsTable, LocalDeletionEventCursor> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalDeletionEventCursorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeKeyMeta =
      const VerificationMeta('scopeKey');
  @override
  late final GeneratedColumn<String> scopeKey = GeneratedColumn<String>(
      'scope_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _eventIdMeta =
      const VerificationMeta('eventId');
  @override
  late final GeneratedColumn<String> eventId = GeneratedColumn<String>(
      'event_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [scopeKey, deletedAt, eventId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_deletion_event_cursors';
  @override
  VerificationContext validateIntegrity(
      Insertable<LocalDeletionEventCursor> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope_key')) {
      context.handle(_scopeKeyMeta,
          scopeKey.isAcceptableOrUnknown(data['scope_key']!, _scopeKeyMeta));
    } else if (isInserting) {
      context.missing(_scopeKeyMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    } else if (isInserting) {
      context.missing(_deletedAtMeta);
    }
    if (data.containsKey('event_id')) {
      context.handle(_eventIdMeta,
          eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta));
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scopeKey};
  @override
  LocalDeletionEventCursor map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalDeletionEventCursor(
      scopeKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}scope_key'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at'])!,
      eventId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}event_id'])!,
    );
  }

  @override
  $LocalDeletionEventCursorsTable createAlias(String alias) {
    return $LocalDeletionEventCursorsTable(attachedDatabase, alias);
  }
}

class LocalDeletionEventCursor extends DataClass
    implements Insertable<LocalDeletionEventCursor> {
  final String scopeKey;
  final DateTime deletedAt;
  final String eventId;
  const LocalDeletionEventCursor(
      {required this.scopeKey, required this.deletedAt, required this.eventId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope_key'] = Variable<String>(scopeKey);
    map['deleted_at'] = Variable<DateTime>(deletedAt);
    map['event_id'] = Variable<String>(eventId);
    return map;
  }

  LocalDeletionEventCursorsCompanion toCompanion(bool nullToAbsent) {
    return LocalDeletionEventCursorsCompanion(
      scopeKey: Value(scopeKey),
      deletedAt: Value(deletedAt),
      eventId: Value(eventId),
    );
  }

  factory LocalDeletionEventCursor.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalDeletionEventCursor(
      scopeKey: serializer.fromJson<String>(json['scopeKey']),
      deletedAt: serializer.fromJson<DateTime>(json['deletedAt']),
      eventId: serializer.fromJson<String>(json['eventId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scopeKey': serializer.toJson<String>(scopeKey),
      'deletedAt': serializer.toJson<DateTime>(deletedAt),
      'eventId': serializer.toJson<String>(eventId),
    };
  }

  LocalDeletionEventCursor copyWith(
          {String? scopeKey, DateTime? deletedAt, String? eventId}) =>
      LocalDeletionEventCursor(
        scopeKey: scopeKey ?? this.scopeKey,
        deletedAt: deletedAt ?? this.deletedAt,
        eventId: eventId ?? this.eventId,
      );
  LocalDeletionEventCursor copyWithCompanion(
      LocalDeletionEventCursorsCompanion data) {
    return LocalDeletionEventCursor(
      scopeKey: data.scopeKey.present ? data.scopeKey.value : this.scopeKey,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalDeletionEventCursor(')
          ..write('scopeKey: $scopeKey, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('eventId: $eventId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scopeKey, deletedAt, eventId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalDeletionEventCursor &&
          other.scopeKey == this.scopeKey &&
          other.deletedAt == this.deletedAt &&
          other.eventId == this.eventId);
}

class LocalDeletionEventCursorsCompanion
    extends UpdateCompanion<LocalDeletionEventCursor> {
  final Value<String> scopeKey;
  final Value<DateTime> deletedAt;
  final Value<String> eventId;
  final Value<int> rowid;
  const LocalDeletionEventCursorsCompanion({
    this.scopeKey = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.eventId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalDeletionEventCursorsCompanion.insert({
    required String scopeKey,
    required DateTime deletedAt,
    required String eventId,
    this.rowid = const Value.absent(),
  })  : scopeKey = Value(scopeKey),
        deletedAt = Value(deletedAt),
        eventId = Value(eventId);
  static Insertable<LocalDeletionEventCursor> custom({
    Expression<String>? scopeKey,
    Expression<DateTime>? deletedAt,
    Expression<String>? eventId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scopeKey != null) 'scope_key': scopeKey,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (eventId != null) 'event_id': eventId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalDeletionEventCursorsCompanion copyWith(
      {Value<String>? scopeKey,
      Value<DateTime>? deletedAt,
      Value<String>? eventId,
      Value<int>? rowid}) {
    return LocalDeletionEventCursorsCompanion(
      scopeKey: scopeKey ?? this.scopeKey,
      deletedAt: deletedAt ?? this.deletedAt,
      eventId: eventId ?? this.eventId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scopeKey.present) {
      map['scope_key'] = Variable<String>(scopeKey.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<String>(eventId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalDeletionEventCursorsCompanion(')
          ..write('scopeKey: $scopeKey, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('eventId: $eventId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$HousingChatDatabase extends GeneratedDatabase {
  _$HousingChatDatabase(QueryExecutor e) : super(e);
  $HousingChatDatabaseManager get managers => $HousingChatDatabaseManager(this);
  late final $LocalChatMessagesTable localChatMessages =
      $LocalChatMessagesTable(this);
  late final $LocalComplaintsTable localComplaints =
      $LocalComplaintsTable(this);
  late final $LocalDeletionEventCursorsTable localDeletionEventCursors =
      $LocalDeletionEventCursorsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [localChatMessages, localComplaints, localDeletionEventCursors];
}

typedef $$LocalChatMessagesTableCreateCompanionBuilder
    = LocalChatMessagesCompanion Function({
  required String id,
  required String complaintId,
  required String senderId,
  Value<String?> senderName,
  Value<String?> senderRole,
  Value<bool> isManager,
  Value<String> message,
  Value<String> messageType,
  Value<String?> remoteMediaUrlsJson,
  Value<String?> localMediaPathsJson,
  Value<int?> durationSeconds,
  Value<int?> fileSizeBytes,
  Value<String?> thumbUrl,
  Value<int?> videoDurationSeconds,
  Value<String> uploadStatus,
  Value<int> retryAttempts,
  Value<String?> lastError,
  Value<String> downloadStatus,
  Value<double> transferProgress,
  Value<String?> repliedToMsgId,
  Value<String?> repliedToText,
  Value<String?> repliedToSenderName,
  Value<String?> repliedToMediaUrlsJson,
  Value<String?> repliedToThumbUrl,
  Value<String?> repliedToLocalMediaPath,
  Value<String?> readByUidsJson,
  Value<String?> recipientUidsJson,
  Value<bool> isRead,
  Value<bool> isInternal,
  Value<bool> isDeletedForMe,
  Value<bool> isDeletedForEveryone,
  required DateTime createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});
typedef $$LocalChatMessagesTableUpdateCompanionBuilder
    = LocalChatMessagesCompanion Function({
  Value<String> id,
  Value<String> complaintId,
  Value<String> senderId,
  Value<String?> senderName,
  Value<String?> senderRole,
  Value<bool> isManager,
  Value<String> message,
  Value<String> messageType,
  Value<String?> remoteMediaUrlsJson,
  Value<String?> localMediaPathsJson,
  Value<int?> durationSeconds,
  Value<int?> fileSizeBytes,
  Value<String?> thumbUrl,
  Value<int?> videoDurationSeconds,
  Value<String> uploadStatus,
  Value<int> retryAttempts,
  Value<String?> lastError,
  Value<String> downloadStatus,
  Value<double> transferProgress,
  Value<String?> repliedToMsgId,
  Value<String?> repliedToText,
  Value<String?> repliedToSenderName,
  Value<String?> repliedToMediaUrlsJson,
  Value<String?> repliedToThumbUrl,
  Value<String?> repliedToLocalMediaPath,
  Value<String?> readByUidsJson,
  Value<String?> recipientUidsJson,
  Value<bool> isRead,
  Value<bool> isInternal,
  Value<bool> isDeletedForMe,
  Value<bool> isDeletedForEveryone,
  Value<DateTime> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});

class $$LocalChatMessagesTableFilterComposer
    extends Composer<_$HousingChatDatabase, $LocalChatMessagesTable> {
  $$LocalChatMessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get complaintId => $composableBuilder(
      column: $table.complaintId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get senderId => $composableBuilder(
      column: $table.senderId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get senderName => $composableBuilder(
      column: $table.senderName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get senderRole => $composableBuilder(
      column: $table.senderRole, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isManager => $composableBuilder(
      column: $table.isManager, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get message => $composableBuilder(
      column: $table.message, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get messageType => $composableBuilder(
      column: $table.messageType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get remoteMediaUrlsJson => $composableBuilder(
      column: $table.remoteMediaUrlsJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get localMediaPathsJson => $composableBuilder(
      column: $table.localMediaPathsJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationSeconds => $composableBuilder(
      column: $table.durationSeconds,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get fileSizeBytes => $composableBuilder(
      column: $table.fileSizeBytes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get thumbUrl => $composableBuilder(
      column: $table.thumbUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get videoDurationSeconds => $composableBuilder(
      column: $table.videoDurationSeconds,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uploadStatus => $composableBuilder(
      column: $table.uploadStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get retryAttempts => $composableBuilder(
      column: $table.retryAttempts, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get downloadStatus => $composableBuilder(
      column: $table.downloadStatus,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get transferProgress => $composableBuilder(
      column: $table.transferProgress,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get repliedToMsgId => $composableBuilder(
      column: $table.repliedToMsgId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get repliedToText => $composableBuilder(
      column: $table.repliedToText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get repliedToSenderName => $composableBuilder(
      column: $table.repliedToSenderName,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get repliedToMediaUrlsJson => $composableBuilder(
      column: $table.repliedToMediaUrlsJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get repliedToThumbUrl => $composableBuilder(
      column: $table.repliedToThumbUrl,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get repliedToLocalMediaPath => $composableBuilder(
      column: $table.repliedToLocalMediaPath,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get readByUidsJson => $composableBuilder(
      column: $table.readByUidsJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get recipientUidsJson => $composableBuilder(
      column: $table.recipientUidsJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isRead => $composableBuilder(
      column: $table.isRead, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isInternal => $composableBuilder(
      column: $table.isInternal, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDeletedForMe => $composableBuilder(
      column: $table.isDeletedForMe,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDeletedForEveryone => $composableBuilder(
      column: $table.isDeletedForEveryone,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$LocalChatMessagesTableOrderingComposer
    extends Composer<_$HousingChatDatabase, $LocalChatMessagesTable> {
  $$LocalChatMessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get complaintId => $composableBuilder(
      column: $table.complaintId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get senderId => $composableBuilder(
      column: $table.senderId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get senderName => $composableBuilder(
      column: $table.senderName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get senderRole => $composableBuilder(
      column: $table.senderRole, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isManager => $composableBuilder(
      column: $table.isManager, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get message => $composableBuilder(
      column: $table.message, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get messageType => $composableBuilder(
      column: $table.messageType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get remoteMediaUrlsJson => $composableBuilder(
      column: $table.remoteMediaUrlsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get localMediaPathsJson => $composableBuilder(
      column: $table.localMediaPathsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationSeconds => $composableBuilder(
      column: $table.durationSeconds,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fileSizeBytes => $composableBuilder(
      column: $table.fileSizeBytes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get thumbUrl => $composableBuilder(
      column: $table.thumbUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get videoDurationSeconds => $composableBuilder(
      column: $table.videoDurationSeconds,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uploadStatus => $composableBuilder(
      column: $table.uploadStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get retryAttempts => $composableBuilder(
      column: $table.retryAttempts,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get downloadStatus => $composableBuilder(
      column: $table.downloadStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get transferProgress => $composableBuilder(
      column: $table.transferProgress,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get repliedToMsgId => $composableBuilder(
      column: $table.repliedToMsgId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get repliedToText => $composableBuilder(
      column: $table.repliedToText,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get repliedToSenderName => $composableBuilder(
      column: $table.repliedToSenderName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get repliedToMediaUrlsJson => $composableBuilder(
      column: $table.repliedToMediaUrlsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get repliedToThumbUrl => $composableBuilder(
      column: $table.repliedToThumbUrl,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get repliedToLocalMediaPath => $composableBuilder(
      column: $table.repliedToLocalMediaPath,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get readByUidsJson => $composableBuilder(
      column: $table.readByUidsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get recipientUidsJson => $composableBuilder(
      column: $table.recipientUidsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isRead => $composableBuilder(
      column: $table.isRead, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isInternal => $composableBuilder(
      column: $table.isInternal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDeletedForMe => $composableBuilder(
      column: $table.isDeletedForMe,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDeletedForEveryone => $composableBuilder(
      column: $table.isDeletedForEveryone,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalChatMessagesTableAnnotationComposer
    extends Composer<_$HousingChatDatabase, $LocalChatMessagesTable> {
  $$LocalChatMessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get complaintId => $composableBuilder(
      column: $table.complaintId, builder: (column) => column);

  GeneratedColumn<String> get senderId =>
      $composableBuilder(column: $table.senderId, builder: (column) => column);

  GeneratedColumn<String> get senderName => $composableBuilder(
      column: $table.senderName, builder: (column) => column);

  GeneratedColumn<String> get senderRole => $composableBuilder(
      column: $table.senderRole, builder: (column) => column);

  GeneratedColumn<bool> get isManager =>
      $composableBuilder(column: $table.isManager, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<String> get messageType => $composableBuilder(
      column: $table.messageType, builder: (column) => column);

  GeneratedColumn<String> get remoteMediaUrlsJson => $composableBuilder(
      column: $table.remoteMediaUrlsJson, builder: (column) => column);

  GeneratedColumn<String> get localMediaPathsJson => $composableBuilder(
      column: $table.localMediaPathsJson, builder: (column) => column);

  GeneratedColumn<int> get durationSeconds => $composableBuilder(
      column: $table.durationSeconds, builder: (column) => column);

  GeneratedColumn<int> get fileSizeBytes => $composableBuilder(
      column: $table.fileSizeBytes, builder: (column) => column);

  GeneratedColumn<String> get thumbUrl =>
      $composableBuilder(column: $table.thumbUrl, builder: (column) => column);

  GeneratedColumn<int> get videoDurationSeconds => $composableBuilder(
      column: $table.videoDurationSeconds, builder: (column) => column);

  GeneratedColumn<String> get uploadStatus => $composableBuilder(
      column: $table.uploadStatus, builder: (column) => column);

  GeneratedColumn<int> get retryAttempts => $composableBuilder(
      column: $table.retryAttempts, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<String> get downloadStatus => $composableBuilder(
      column: $table.downloadStatus, builder: (column) => column);

  GeneratedColumn<double> get transferProgress => $composableBuilder(
      column: $table.transferProgress, builder: (column) => column);

  GeneratedColumn<String> get repliedToMsgId => $composableBuilder(
      column: $table.repliedToMsgId, builder: (column) => column);

  GeneratedColumn<String> get repliedToText => $composableBuilder(
      column: $table.repliedToText, builder: (column) => column);

  GeneratedColumn<String> get repliedToSenderName => $composableBuilder(
      column: $table.repliedToSenderName, builder: (column) => column);

  GeneratedColumn<String> get repliedToMediaUrlsJson => $composableBuilder(
      column: $table.repliedToMediaUrlsJson, builder: (column) => column);

  GeneratedColumn<String> get repliedToThumbUrl => $composableBuilder(
      column: $table.repliedToThumbUrl, builder: (column) => column);

  GeneratedColumn<String> get repliedToLocalMediaPath => $composableBuilder(
      column: $table.repliedToLocalMediaPath, builder: (column) => column);

  GeneratedColumn<String> get readByUidsJson => $composableBuilder(
      column: $table.readByUidsJson, builder: (column) => column);

  GeneratedColumn<String> get recipientUidsJson => $composableBuilder(
      column: $table.recipientUidsJson, builder: (column) => column);

  GeneratedColumn<bool> get isRead =>
      $composableBuilder(column: $table.isRead, builder: (column) => column);

  GeneratedColumn<bool> get isInternal => $composableBuilder(
      column: $table.isInternal, builder: (column) => column);

  GeneratedColumn<bool> get isDeletedForMe => $composableBuilder(
      column: $table.isDeletedForMe, builder: (column) => column);

  GeneratedColumn<bool> get isDeletedForEveryone => $composableBuilder(
      column: $table.isDeletedForEveryone, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalChatMessagesTableTableManager extends RootTableManager<
    _$HousingChatDatabase,
    $LocalChatMessagesTable,
    HousingLocalChatMessage,
    $$LocalChatMessagesTableFilterComposer,
    $$LocalChatMessagesTableOrderingComposer,
    $$LocalChatMessagesTableAnnotationComposer,
    $$LocalChatMessagesTableCreateCompanionBuilder,
    $$LocalChatMessagesTableUpdateCompanionBuilder,
    (
      HousingLocalChatMessage,
      BaseReferences<_$HousingChatDatabase, $LocalChatMessagesTable,
          HousingLocalChatMessage>
    ),
    HousingLocalChatMessage,
    PrefetchHooks Function()> {
  $$LocalChatMessagesTableTableManager(
      _$HousingChatDatabase db, $LocalChatMessagesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalChatMessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalChatMessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalChatMessagesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> complaintId = const Value.absent(),
            Value<String> senderId = const Value.absent(),
            Value<String?> senderName = const Value.absent(),
            Value<String?> senderRole = const Value.absent(),
            Value<bool> isManager = const Value.absent(),
            Value<String> message = const Value.absent(),
            Value<String> messageType = const Value.absent(),
            Value<String?> remoteMediaUrlsJson = const Value.absent(),
            Value<String?> localMediaPathsJson = const Value.absent(),
            Value<int?> durationSeconds = const Value.absent(),
            Value<int?> fileSizeBytes = const Value.absent(),
            Value<String?> thumbUrl = const Value.absent(),
            Value<int?> videoDurationSeconds = const Value.absent(),
            Value<String> uploadStatus = const Value.absent(),
            Value<int> retryAttempts = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            Value<String> downloadStatus = const Value.absent(),
            Value<double> transferProgress = const Value.absent(),
            Value<String?> repliedToMsgId = const Value.absent(),
            Value<String?> repliedToText = const Value.absent(),
            Value<String?> repliedToSenderName = const Value.absent(),
            Value<String?> repliedToMediaUrlsJson = const Value.absent(),
            Value<String?> repliedToThumbUrl = const Value.absent(),
            Value<String?> repliedToLocalMediaPath = const Value.absent(),
            Value<String?> readByUidsJson = const Value.absent(),
            Value<String?> recipientUidsJson = const Value.absent(),
            Value<bool> isRead = const Value.absent(),
            Value<bool> isInternal = const Value.absent(),
            Value<bool> isDeletedForMe = const Value.absent(),
            Value<bool> isDeletedForEveryone = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalChatMessagesCompanion(
            id: id,
            complaintId: complaintId,
            senderId: senderId,
            senderName: senderName,
            senderRole: senderRole,
            isManager: isManager,
            message: message,
            messageType: messageType,
            remoteMediaUrlsJson: remoteMediaUrlsJson,
            localMediaPathsJson: localMediaPathsJson,
            durationSeconds: durationSeconds,
            fileSizeBytes: fileSizeBytes,
            thumbUrl: thumbUrl,
            videoDurationSeconds: videoDurationSeconds,
            uploadStatus: uploadStatus,
            retryAttempts: retryAttempts,
            lastError: lastError,
            downloadStatus: downloadStatus,
            transferProgress: transferProgress,
            repliedToMsgId: repliedToMsgId,
            repliedToText: repliedToText,
            repliedToSenderName: repliedToSenderName,
            repliedToMediaUrlsJson: repliedToMediaUrlsJson,
            repliedToThumbUrl: repliedToThumbUrl,
            repliedToLocalMediaPath: repliedToLocalMediaPath,
            readByUidsJson: readByUidsJson,
            recipientUidsJson: recipientUidsJson,
            isRead: isRead,
            isInternal: isInternal,
            isDeletedForMe: isDeletedForMe,
            isDeletedForEveryone: isDeletedForEveryone,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String complaintId,
            required String senderId,
            Value<String?> senderName = const Value.absent(),
            Value<String?> senderRole = const Value.absent(),
            Value<bool> isManager = const Value.absent(),
            Value<String> message = const Value.absent(),
            Value<String> messageType = const Value.absent(),
            Value<String?> remoteMediaUrlsJson = const Value.absent(),
            Value<String?> localMediaPathsJson = const Value.absent(),
            Value<int?> durationSeconds = const Value.absent(),
            Value<int?> fileSizeBytes = const Value.absent(),
            Value<String?> thumbUrl = const Value.absent(),
            Value<int?> videoDurationSeconds = const Value.absent(),
            Value<String> uploadStatus = const Value.absent(),
            Value<int> retryAttempts = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            Value<String> downloadStatus = const Value.absent(),
            Value<double> transferProgress = const Value.absent(),
            Value<String?> repliedToMsgId = const Value.absent(),
            Value<String?> repliedToText = const Value.absent(),
            Value<String?> repliedToSenderName = const Value.absent(),
            Value<String?> repliedToMediaUrlsJson = const Value.absent(),
            Value<String?> repliedToThumbUrl = const Value.absent(),
            Value<String?> repliedToLocalMediaPath = const Value.absent(),
            Value<String?> readByUidsJson = const Value.absent(),
            Value<String?> recipientUidsJson = const Value.absent(),
            Value<bool> isRead = const Value.absent(),
            Value<bool> isInternal = const Value.absent(),
            Value<bool> isDeletedForMe = const Value.absent(),
            Value<bool> isDeletedForEveryone = const Value.absent(),
            required DateTime createdAt,
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalChatMessagesCompanion.insert(
            id: id,
            complaintId: complaintId,
            senderId: senderId,
            senderName: senderName,
            senderRole: senderRole,
            isManager: isManager,
            message: message,
            messageType: messageType,
            remoteMediaUrlsJson: remoteMediaUrlsJson,
            localMediaPathsJson: localMediaPathsJson,
            durationSeconds: durationSeconds,
            fileSizeBytes: fileSizeBytes,
            thumbUrl: thumbUrl,
            videoDurationSeconds: videoDurationSeconds,
            uploadStatus: uploadStatus,
            retryAttempts: retryAttempts,
            lastError: lastError,
            downloadStatus: downloadStatus,
            transferProgress: transferProgress,
            repliedToMsgId: repliedToMsgId,
            repliedToText: repliedToText,
            repliedToSenderName: repliedToSenderName,
            repliedToMediaUrlsJson: repliedToMediaUrlsJson,
            repliedToThumbUrl: repliedToThumbUrl,
            repliedToLocalMediaPath: repliedToLocalMediaPath,
            readByUidsJson: readByUidsJson,
            recipientUidsJson: recipientUidsJson,
            isRead: isRead,
            isInternal: isInternal,
            isDeletedForMe: isDeletedForMe,
            isDeletedForEveryone: isDeletedForEveryone,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalChatMessagesTableProcessedTableManager = ProcessedTableManager<
    _$HousingChatDatabase,
    $LocalChatMessagesTable,
    HousingLocalChatMessage,
    $$LocalChatMessagesTableFilterComposer,
    $$LocalChatMessagesTableOrderingComposer,
    $$LocalChatMessagesTableAnnotationComposer,
    $$LocalChatMessagesTableCreateCompanionBuilder,
    $$LocalChatMessagesTableUpdateCompanionBuilder,
    (
      HousingLocalChatMessage,
      BaseReferences<_$HousingChatDatabase, $LocalChatMessagesTable,
          HousingLocalChatMessage>
    ),
    HousingLocalChatMessage,
    PrefetchHooks Function()>;
typedef $$LocalComplaintsTableCreateCompanionBuilder = LocalComplaintsCompanion
    Function({
  required String complaintId,
  required String estateId,
  required String userId,
  required DateTime updatedAt,
  required DateTime createdAt,
  required String complaintJson,
  Value<int> rowid,
});
typedef $$LocalComplaintsTableUpdateCompanionBuilder = LocalComplaintsCompanion
    Function({
  Value<String> complaintId,
  Value<String> estateId,
  Value<String> userId,
  Value<DateTime> updatedAt,
  Value<DateTime> createdAt,
  Value<String> complaintJson,
  Value<int> rowid,
});

class $$LocalComplaintsTableFilterComposer
    extends Composer<_$HousingChatDatabase, $LocalComplaintsTable> {
  $$LocalComplaintsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get complaintId => $composableBuilder(
      column: $table.complaintId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get estateId => $composableBuilder(
      column: $table.estateId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get complaintJson => $composableBuilder(
      column: $table.complaintJson, builder: (column) => ColumnFilters(column));
}

class $$LocalComplaintsTableOrderingComposer
    extends Composer<_$HousingChatDatabase, $LocalComplaintsTable> {
  $$LocalComplaintsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get complaintId => $composableBuilder(
      column: $table.complaintId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get estateId => $composableBuilder(
      column: $table.estateId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get complaintJson => $composableBuilder(
      column: $table.complaintJson,
      builder: (column) => ColumnOrderings(column));
}

class $$LocalComplaintsTableAnnotationComposer
    extends Composer<_$HousingChatDatabase, $LocalComplaintsTable> {
  $$LocalComplaintsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get complaintId => $composableBuilder(
      column: $table.complaintId, builder: (column) => column);

  GeneratedColumn<String> get estateId =>
      $composableBuilder(column: $table.estateId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get complaintJson => $composableBuilder(
      column: $table.complaintJson, builder: (column) => column);
}

class $$LocalComplaintsTableTableManager extends RootTableManager<
    _$HousingChatDatabase,
    $LocalComplaintsTable,
    HousingLocalComplaintRecord,
    $$LocalComplaintsTableFilterComposer,
    $$LocalComplaintsTableOrderingComposer,
    $$LocalComplaintsTableAnnotationComposer,
    $$LocalComplaintsTableCreateCompanionBuilder,
    $$LocalComplaintsTableUpdateCompanionBuilder,
    (
      HousingLocalComplaintRecord,
      BaseReferences<_$HousingChatDatabase, $LocalComplaintsTable,
          HousingLocalComplaintRecord>
    ),
    HousingLocalComplaintRecord,
    PrefetchHooks Function()> {
  $$LocalComplaintsTableTableManager(
      _$HousingChatDatabase db, $LocalComplaintsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalComplaintsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalComplaintsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalComplaintsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> complaintId = const Value.absent(),
            Value<String> estateId = const Value.absent(),
            Value<String> userId = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<String> complaintJson = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalComplaintsCompanion(
            complaintId: complaintId,
            estateId: estateId,
            userId: userId,
            updatedAt: updatedAt,
            createdAt: createdAt,
            complaintJson: complaintJson,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String complaintId,
            required String estateId,
            required String userId,
            required DateTime updatedAt,
            required DateTime createdAt,
            required String complaintJson,
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalComplaintsCompanion.insert(
            complaintId: complaintId,
            estateId: estateId,
            userId: userId,
            updatedAt: updatedAt,
            createdAt: createdAt,
            complaintJson: complaintJson,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalComplaintsTableProcessedTableManager = ProcessedTableManager<
    _$HousingChatDatabase,
    $LocalComplaintsTable,
    HousingLocalComplaintRecord,
    $$LocalComplaintsTableFilterComposer,
    $$LocalComplaintsTableOrderingComposer,
    $$LocalComplaintsTableAnnotationComposer,
    $$LocalComplaintsTableCreateCompanionBuilder,
    $$LocalComplaintsTableUpdateCompanionBuilder,
    (
      HousingLocalComplaintRecord,
      BaseReferences<_$HousingChatDatabase, $LocalComplaintsTable,
          HousingLocalComplaintRecord>
    ),
    HousingLocalComplaintRecord,
    PrefetchHooks Function()>;
typedef $$LocalDeletionEventCursorsTableCreateCompanionBuilder
    = LocalDeletionEventCursorsCompanion Function({
  required String scopeKey,
  required DateTime deletedAt,
  required String eventId,
  Value<int> rowid,
});
typedef $$LocalDeletionEventCursorsTableUpdateCompanionBuilder
    = LocalDeletionEventCursorsCompanion Function({
  Value<String> scopeKey,
  Value<DateTime> deletedAt,
  Value<String> eventId,
  Value<int> rowid,
});

class $$LocalDeletionEventCursorsTableFilterComposer
    extends Composer<_$HousingChatDatabase, $LocalDeletionEventCursorsTable> {
  $$LocalDeletionEventCursorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scopeKey => $composableBuilder(
      column: $table.scopeKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get eventId => $composableBuilder(
      column: $table.eventId, builder: (column) => ColumnFilters(column));
}

class $$LocalDeletionEventCursorsTableOrderingComposer
    extends Composer<_$HousingChatDatabase, $LocalDeletionEventCursorsTable> {
  $$LocalDeletionEventCursorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scopeKey => $composableBuilder(
      column: $table.scopeKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get eventId => $composableBuilder(
      column: $table.eventId, builder: (column) => ColumnOrderings(column));
}

class $$LocalDeletionEventCursorsTableAnnotationComposer
    extends Composer<_$HousingChatDatabase, $LocalDeletionEventCursorsTable> {
  $$LocalDeletionEventCursorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scopeKey =>
      $composableBuilder(column: $table.scopeKey, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);
}

class $$LocalDeletionEventCursorsTableTableManager extends RootTableManager<
    _$HousingChatDatabase,
    $LocalDeletionEventCursorsTable,
    LocalDeletionEventCursor,
    $$LocalDeletionEventCursorsTableFilterComposer,
    $$LocalDeletionEventCursorsTableOrderingComposer,
    $$LocalDeletionEventCursorsTableAnnotationComposer,
    $$LocalDeletionEventCursorsTableCreateCompanionBuilder,
    $$LocalDeletionEventCursorsTableUpdateCompanionBuilder,
    (
      LocalDeletionEventCursor,
      BaseReferences<_$HousingChatDatabase, $LocalDeletionEventCursorsTable,
          LocalDeletionEventCursor>
    ),
    LocalDeletionEventCursor,
    PrefetchHooks Function()> {
  $$LocalDeletionEventCursorsTableTableManager(
      _$HousingChatDatabase db, $LocalDeletionEventCursorsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalDeletionEventCursorsTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalDeletionEventCursorsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalDeletionEventCursorsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> scopeKey = const Value.absent(),
            Value<DateTime> deletedAt = const Value.absent(),
            Value<String> eventId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalDeletionEventCursorsCompanion(
            scopeKey: scopeKey,
            deletedAt: deletedAt,
            eventId: eventId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String scopeKey,
            required DateTime deletedAt,
            required String eventId,
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalDeletionEventCursorsCompanion.insert(
            scopeKey: scopeKey,
            deletedAt: deletedAt,
            eventId: eventId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalDeletionEventCursorsTableProcessedTableManager
    = ProcessedTableManager<
        _$HousingChatDatabase,
        $LocalDeletionEventCursorsTable,
        LocalDeletionEventCursor,
        $$LocalDeletionEventCursorsTableFilterComposer,
        $$LocalDeletionEventCursorsTableOrderingComposer,
        $$LocalDeletionEventCursorsTableAnnotationComposer,
        $$LocalDeletionEventCursorsTableCreateCompanionBuilder,
        $$LocalDeletionEventCursorsTableUpdateCompanionBuilder,
        (
          LocalDeletionEventCursor,
          BaseReferences<_$HousingChatDatabase, $LocalDeletionEventCursorsTable,
              LocalDeletionEventCursor>
        ),
        LocalDeletionEventCursor,
        PrefetchHooks Function()>;

class $HousingChatDatabaseManager {
  final _$HousingChatDatabase _db;
  $HousingChatDatabaseManager(this._db);
  $$LocalChatMessagesTableTableManager get localChatMessages =>
      $$LocalChatMessagesTableTableManager(_db, _db.localChatMessages);
  $$LocalComplaintsTableTableManager get localComplaints =>
      $$LocalComplaintsTableTableManager(_db, _db.localComplaints);
  $$LocalDeletionEventCursorsTableTableManager get localDeletionEventCursors =>
      $$LocalDeletionEventCursorsTableTableManager(
          _db, _db.localDeletionEventCursors);
}
