import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:filter_housing_management_app/src/common/database/chat_database.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/services/chat_drift_local_db_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HousingChatDatabase database;

  setUp(() {
    database = HousingChatDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('complaint cache is scoped by resident and ordered by latest activity',
      () async {
    final createdAt = DateTime.utc(2026, 11, 10);
    final recentActivity = _complaint(
      id: 'recent',
      userId: 'resident-a',
      createdAt: createdAt,
      updatedAt: DateTime.utc(2026, 11, 18),
    );
    final olderActivity = _complaint(
      id: 'older',
      userId: 'resident-a',
      createdAt: createdAt,
      updatedAt: DateTime.utc(2026, 11, 11),
    );
    final otherResident = _complaint(
      id: 'other-resident',
      userId: 'resident-b',
      createdAt: createdAt,
      updatedAt: DateTime.utc(2026, 11, 19),
    );

    await database.upsertComplaints(
      [olderActivity, recentActivity, otherResident],
    );

    final cached = await database
        .watchComplaintsForUser(estateId: 'estate-a', userId: 'resident-a')
        .first;
    expect(
        cached.map((complaint) => complaint.complaintId), ['recent', 'older']);
    expect(cached.first.unreadCountsByUid['manager'], 2);
    expect(cached.first.assignedAt?.toUtc(), DateTime.utc(2026, 11, 12));

    await database.upsertComplaints([
      olderActivity.copyWith(updatedAt: DateTime.utc(2026, 11, 20)),
    ]);
    final refreshed = await database
        .watchComplaintsForUser(estateId: 'estate-a', userId: 'resident-a')
        .first;
    expect(refreshed.first.complaintId, 'older');
  });

  test('all conversation media rows are available for local cleanup', () async {
    final directory = await Directory.systemTemp.createTemp();
    addTearDown(() => directory.delete(recursive: true));

    final entries = <LocalChatMessagesCompanion>[];
    for (var index = 0; index < 35; index++) {
      final file = File(
        '${directory.path}${Platform.pathSeparator}media-$index.jpg',
      );
      await file.writeAsBytes([index]);
      entries.add(
        LocalChatMessagesCompanion.insert(
          id: 'message-$index',
          complaintId: 'complaint',
          senderId: 'resident',
          createdAt: DateTime.utc(2026, 11, 1).add(Duration(minutes: index)),
          localMediaPathsJson: Value(jsonEncode([file.path])),
        ),
      );
    }

    await database.batch((batch) {
      batch.insertAllOnConflictUpdate(database.localChatMessages, entries);
    });

    final service = ChatLocalDbService.forTesting(database);
    final messages = await service.getAllChatMessagesForComplaint('complaint');
    final localPaths =
        messages.expand((message) => message.localMediaPaths).toSet();
    expect(localPaths, hasLength(35));
  });
}

Complaint _complaint({
  required String id,
  required String userId,
  required DateTime createdAt,
  required DateTime updatedAt,
}) {
  return Complaint(
    complaintId: id,
    estateId: 'estate-a',
    userId: userId,
    subjectOfMatter: 'Subject $id',
    status: StatusType.open,
    createdAt: createdAt,
    updatedAt: updatedAt,
    assignedAt: DateTime.utc(2026, 11, 12),
    unreadCountsByUid: const {'manager': 2},
    deletedForUids: const ['hidden-user'],
  );
}
