import 'package:drift/native.dart';
import 'package:filter_housing_management_app/src/common/database/chat_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('upgrades an old database when a chat column already exists', () async {
    final database = HousingChatDatabase.forTesting(
      NativeDatabase.memory(
        setup: (database) {
          database.execute(
            'CREATE TABLE local_chat_messages ('
            'id TEXT PRIMARY KEY, read_by_uids_json TEXT)',
          );
          database.execute(
            'INSERT INTO local_chat_messages (id, read_by_uids_json) '
            "VALUES ('kept-message', '[\"reader\"]')",
          );
          database.execute('PRAGMA user_version = 2');
        },
      ),
    );
    addTearDown(database.close);

    final schemaVersion =
        await database.customSelect('PRAGMA user_version').getSingle();
    expect(schemaVersion.read<int>('user_version'), 8);

    final columns = await database
        .customSelect('PRAGMA table_info("local_chat_messages")')
        .get();
    final columnNames = columns.map((row) => row.read<String>('name')).toSet();
    expect(
        columnNames,
        containsAll([
          'read_by_uids_json',
          'recipient_uids_json',
          'retry_attempts',
          'last_error',
          'thumb_url',
          'video_duration_seconds',
          'replied_to_thumb_url',
          'replied_to_local_media_path',
        ]));

    final message = await database
        .customSelect(
          'SELECT id, read_by_uids_json FROM local_chat_messages',
        )
        .getSingle();
    expect(message.read<String>('id'), 'kept-message');
    expect(message.read<String>('read_by_uids_json'), '["reader"]');
  });
}
