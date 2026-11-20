import 'dart:io';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../model/complaint.dart';
import '../../modules/complaints/local/chat_tables.dart';
import '../../modules/complaints/local/complaint_tables.dart';

part 'chat_database.g.dart';

@DriftDatabase(
  tables: [
    LocalChatMessages,
    LocalComplaints,
    LocalDeletionEventCursors,
  ],
)
class HousingChatDatabase extends _$HousingChatDatabase {
  HousingChatDatabase() : super(_openConnection());

  HousingChatDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_chat_complaint_created_id '
            'ON local_chat_messages (complaint_id, created_at DESC, id DESC)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_local_complaints_user_updated '
            'ON local_complaints (estate_id, user_id, updated_at DESC)',
          );
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await customStatement(
              'DROP TABLE IF EXISTS local_chat_migration_states',
            );
          }
          if (from < 3) {
            await _addColumnIfMissing(
              tableName: localChatMessages.actualTableName,
              columnName: 'read_by_uids_json',
              columnType: 'TEXT',
            );
            await _addColumnIfMissing(
              tableName: localChatMessages.actualTableName,
              columnName: 'recipient_uids_json',
              columnType: 'TEXT',
            );
          }
          if (from < 4) {
            await _addColumnIfMissing(
              tableName: localChatMessages.actualTableName,
              columnName: 'retry_attempts',
              columnType: 'INTEGER NOT NULL DEFAULT 0',
            );
            await _addColumnIfMissing(
              tableName: localChatMessages.actualTableName,
              columnName: 'last_error',
              columnType: 'TEXT',
            );
          }
          if (from < 5) {
            await _createTableIfMissing(
              localDeletionEventCursors.actualTableName,
              () => m.createTable(localDeletionEventCursors),
            );
          }
          if (from < 6) {
            await _createTableIfMissing(
              localComplaints.actualTableName,
              () => m.createTable(localComplaints),
            );
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_local_complaints_user_updated '
              'ON local_complaints (estate_id, user_id, updated_at DESC)',
            );
          }
          if (from < 7) {
            await _addColumnIfMissing(
              tableName: localChatMessages.actualTableName,
              columnName: 'thumb_url',
              columnType: 'TEXT',
            );
            await _addColumnIfMissing(
              tableName: localChatMessages.actualTableName,
              columnName: 'video_duration_seconds',
              columnType: 'INTEGER',
            );
          }
          if (from < 8) {
            await _addColumnIfMissing(
              tableName: localChatMessages.actualTableName,
              columnName: 'replied_to_thumb_url',
              columnType: 'TEXT',
            );
            await _addColumnIfMissing(
              tableName: localChatMessages.actualTableName,
              columnName: 'replied_to_local_media_path',
              columnType: 'TEXT',
            );
          }
        },
      );

  Future<void> _addColumnIfMissing({
    required String tableName,
    required String columnName,
    required String columnType,
  }) async {
    final columns = await customSelect('PRAGMA table_info("$tableName")').get();
    if (columns.any((row) => row.read<String>('name') == columnName)) return;

    await customStatement(
      'ALTER TABLE "$tableName" ADD COLUMN "$columnName" $columnType',
    );
  }

  Future<void> _createTableIfMissing(
    String tableName,
    Future<void> Function() createTable,
  ) async {
    final existing = await customSelect(
      "SELECT 1 FROM sqlite_master WHERE type = 'table' "
      "AND name = '$tableName'",
    ).get();
    if (existing.isEmpty) await createTable();
  }

  Future<void> upsertComplaints(List<Complaint> complaints) async {
    if (complaints.isEmpty) return;
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        localComplaints,
        complaints.map((complaint) {
          return LocalComplaintsCompanion.insert(
            complaintId: complaint.complaintId,
            estateId: complaint.estateId,
            userId: complaint.userId,
            updatedAt: complaint.updatedAt,
            createdAt: complaint.createdAt,
            complaintJson: jsonEncode(
              complaint.toMap(),
              toEncodable: (value) {
                if (value is Timestamp) {
                  return value.toDate().toIso8601String();
                }
                if (value is DateTime) return value.toIso8601String();
                throw UnsupportedError(
                  'Cannot serialize complaint value of type '
                  '${value.runtimeType}',
                );
              },
            ),
          );
        }).toList(),
      );
    });
  }

  Stream<List<Complaint>> watchComplaintsForUser({
    required String estateId,
    required String userId,
  }) {
    final query = select(localComplaints)
      ..where(
          (row) => row.estateId.equals(estateId) & row.userId.equals(userId))
      ..orderBy([
        (row) => OrderingTerm.desc(row.updatedAt),
        (row) => OrderingTerm.desc(row.createdAt),
      ]);
    return query.watch().map((rows) =>
        rows.map((row) => Complaint.fromJson(row.complaintJson)).toList());
  }

  Future<LocalDeletionEventCursor?> getDeletionEventCursor(
    String scopeKey,
  ) =>
      (select(localDeletionEventCursors)
            ..where((row) => row.scopeKey.equals(scopeKey)))
          .getSingleOrNull();

  Future<void> saveDeletionEventCursor({
    required String scopeKey,
    required DateTime deletedAt,
    required String eventId,
  }) async {
    await transaction(() async {
      final current = await getDeletionEventCursor(scopeKey);
      final nextAt = deletedAt.toUtc();
      final isAfterCurrent = current == null ||
          nextAt.isAfter(current.deletedAt.toUtc()) ||
          (nextAt.isAtSameMomentAs(current.deletedAt.toUtc()) &&
              eventId.compareTo(current.eventId) > 0);
      if (!isAfterCurrent) return;
      await into(localDeletionEventCursors).insertOnConflictUpdate(
        LocalDeletionEventCursorsCompanion.insert(
          scopeKey: scopeKey,
          deletedAt: nextAt,
          eventId: eventId,
        ),
      );
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, 'filter_housing_chat_drift.db'));
    return NativeDatabase.createInBackground(file);
  });
}
