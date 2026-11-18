import 'package:drift/native.dart';
import 'package:filter_housing_management_app/src/common/database/chat_database.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/services/chat_drift_local_db_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HousingChatDatabase database;
  late ChatLocalDbService localStore;

  setUp(() {
    database = HousingChatDatabase.forTesting(NativeDatabase.memory());
    localStore = ChatLocalDbService.forTesting(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('upserts are ordered and hide internal or locally deleted messages',
      () async {
    await localStore.upsertChatMessages([
      _message('older', DateTime(2026, 1, 1)),
      _message('newer', DateTime(2026, 1, 2)),
      _message('internal', DateTime(2026, 1, 3), isInternal: true),
      _message('deleted', DateTime(2026, 1, 4), isDeletedForMe: true),
    ]);

    final visible = await localStore.getChatMessages('complaint-1');

    expect(visible.map((message) => message.id), ['newer', 'older']);
  });

  test('remote sync does not overwrite local delete-for-me state', () async {
    await localStore.insertOrUpdateChatMessage(
      _message('message-1', DateTime(2026, 1, 1), isDeletedForMe: true),
    );

    await localStore.syncRemoteMessages([
      _message('message-1', DateTime(2026, 1, 1), message: 'Remote version'),
    ]);

    expect(await localStore.getChatMessages('complaint-1'), isEmpty);
    expect(
      await localStore.getDeletedMessageIdsForComplaint('complaint-1'),
      contains('message-1'),
    );
  });

  test('local reads only include incomplete messages from their sender',
      () async {
    await localStore.upsertChatMessages([
      _message(
        'completed',
        DateTime(2026, 1, 1),
        uid: 'another-user',
        uploadStatus: 'completed',
      ),
      _message(
        'own-failed',
        DateTime(2026, 1, 2),
        uid: 'current-user',
        uploadStatus: 'failed',
      ),
      _message(
        'other-failed',
        DateTime(2026, 1, 3),
        uid: 'another-user',
        uploadStatus: 'failed',
      ),
    ]);

    final visible = await localStore.getChatMessages(
      'complaint-1',
      ownerUid: 'current-user',
    );
    final watched = await localStore
        .watchChatMessages('complaint-1', ownerUid: 'current-user')
        .first;
    final olderPage = await localStore.getChatMessagesBefore(
      'complaint-1',
      beforeCreatedAt: DateTime(2026, 1, 4),
      beforeId: 'message-cursor',
      ownerUid: 'current-user',
    );

    expect(visible.map((message) => message.id), ['own-failed', 'completed']);
    expect(watched.map((message) => message.id), ['own-failed', 'completed']);
    expect(olderPage.map((message) => message.id), ['own-failed', 'completed']);
    expect(
      (await localStore.getLastMessageForComplaint(
        'complaint-1',
        ownerUid: 'current-user',
      ))
          ?.id,
      'own-failed',
    );
    expect(
      (await localStore.getLastMessageForComplaint(
        'complaint-1',
        ownerUid: '',
      ))
          ?.id,
      'completed',
    );
  });
}

ComplaintConversation _message(
  String id,
  DateTime createdAt, {
  String message = 'Message',
  String uid = 'resident-1',
  String uploadStatus = 'completed',
  bool isInternal = false,
  bool isDeletedForMe = false,
}) =>
    ComplaintConversation(
      id: id,
      complaintId: 'complaint-1',
      createdAt: createdAt,
      message: message,
      imageUrl: '',
      isManger: false,
      uid: uid,
      authorRole: 'resident',
      isInternal: isInternal,
      isDeletedForMe: isDeletedForMe,
      uploadStatus: uploadStatus,
    );
