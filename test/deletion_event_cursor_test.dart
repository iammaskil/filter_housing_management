import 'package:drift/native.dart';
import 'package:filter_housing_management_app/src/common/database/chat_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HousingChatDatabase database;

  setUp(() {
    database = HousingChatDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('cursor never moves backwards for an older event', () async {
    final newestAt = DateTime.utc(2026, 11, 18, 9);
    await database.saveDeletionEventCursor(
      scopeKey: 'complaint/chat',
      deletedAt: newestAt,
      eventId: 'message-b',
    );
    await database.saveDeletionEventCursor(
      scopeKey: 'complaint/chat',
      deletedAt: newestAt.subtract(const Duration(seconds: 1)),
      eventId: 'message-z',
    );

    final cursor = await database.getDeletionEventCursor('complaint/chat');
    expect(cursor?.deletedAt.toUtc(), newestAt);
    expect(cursor?.eventId, 'message-b');
  });
}
