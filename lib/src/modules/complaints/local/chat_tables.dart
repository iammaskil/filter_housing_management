import 'package:drift/drift.dart';

@DataClassName('HousingLocalChatMessage')
class LocalChatMessages extends Table {
  TextColumn get id => text()();
  TextColumn get complaintId => text()();
  TextColumn get senderId => text()();
  TextColumn get senderName => text().nullable()();
  TextColumn get senderRole => text().nullable()();
  BoolColumn get isManager => boolean().withDefault(const Constant(false))();
  TextColumn get message => text().withDefault(const Constant(''))();
  TextColumn get messageType => text().withDefault(const Constant('text'))();
  TextColumn get remoteMediaUrlsJson => text().nullable()();
  TextColumn get localMediaPathsJson => text().nullable()();
  IntColumn get durationSeconds => integer().nullable()();
  IntColumn get fileSizeBytes => integer().nullable()();
  // Pre-generated video thumbnail URL (uploaded by sender)
  TextColumn get thumbUrl => text().nullable()();
  // Video duration in seconds (stored at send time)
  IntColumn get videoDurationSeconds => integer().nullable()();
  TextColumn get uploadStatus =>
      text().withDefault(const Constant('completed'))();
  IntColumn get retryAttempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  TextColumn get downloadStatus =>
      text().withDefault(const Constant('completed'))();
  RealColumn get transferProgress => real().withDefault(const Constant(1.0))();
  TextColumn get repliedToMsgId => text().nullable()();
  TextColumn get repliedToText => text().nullable()();
  TextColumn get repliedToSenderName => text().nullable()();
  TextColumn get repliedToMediaUrlsJson => text().nullable()();
  TextColumn get repliedToThumbUrl => text().nullable()();
  TextColumn get repliedToLocalMediaPath => text().nullable()();
  TextColumn get readByUidsJson => text().nullable()();
  TextColumn get recipientUidsJson => text().nullable()();
  BoolColumn get isRead => boolean().withDefault(const Constant(true))();
  BoolColumn get isInternal => boolean().withDefault(const Constant(false))();
  BoolColumn get isDeletedForMe =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get isDeletedForEveryone =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalDeletionEventCursor')
class LocalDeletionEventCursors extends Table {
  TextColumn get scopeKey => text()();
  DateTimeColumn get deletedAt => dateTime()();
  TextColumn get eventId => text()();

  @override
  Set<Column> get primaryKey => {scopeKey};
}
