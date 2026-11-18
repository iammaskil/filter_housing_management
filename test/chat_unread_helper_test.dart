import 'package:flutter_test/flutter_test.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/modules/complaints/local/chat_unread_helper.dart';

ComplaintConversation _message({
  String uid = '',
  String? authorRole,
  bool isManager = false,
  bool isRead = false,
  bool isPending = false,
  bool isFailed = false,
  List<String> readByUids = const [],
  List<String> recipientUids = const [],
}) {
  return ComplaintConversation(
    id: 'message',
    complaintId: 'complaint',
    createdAt: DateTime(2026),
    message: '',
    imageUrl: '',
    isManger: isManager,
    uid: uid,
    authorRole: authorRole,
    isRead: isRead,
    isPending: isPending,
    isFailed: isFailed,
    readByUids: readByUids,
    recipientUids: recipientUids,
  );
}

void main() {
  test('unread state is scoped to the message recipient', () {
    final message = _message(
      uid: 'sender',
      recipientUids: const ['resident', 'manager', 'technician'],
    );

    expect(
      isUnreadIncomingChatMessage(
        message,
        currentUid: 'resident',
        currentRole: 'resident',
      ),
      isTrue,
    );
    expect(
      isUnreadIncomingChatMessage(
        message,
        currentUid: 'other-user',
        currentRole: 'resident',
      ),
      isFalse,
    );
  });

  test('reading a message for one participant leaves others unread', () {
    final message = _message(
      uid: 'sender',
      recipientUids: const ['resident', 'manager'],
      readByUids: const ['resident'],
      isRead: false,
    );

    expect(
      isUnreadIncomingChatMessage(
        message,
        currentUid: 'resident',
        currentRole: 'resident',
      ),
      isFalse,
    );
    expect(
      isUnreadIncomingChatMessage(
        message,
        currentUid: 'manager',
        currentRole: 'manager',
      ),
      isTrue,
    );
  });

  test('complaint unread counts fall back to the legacy count', () {
    final complaint = Complaint(
      userId: 'resident',
      complaintId: 'complaint',
      estateId: 'estate',
      subjectOfMatter: 'Subject',
      status: 'Open',
      updatedAt: DateTime(2026),
      createdAt: DateTime(2026),
      unreadCount: 4,
      unreadCountsByUid: const {'manager': 2},
      lastSenderId: 'manager',
    );

    expect(complaint.unreadCountFor('manager'), 2);
    expect(complaint.unreadCountFor('resident'), 4);
  });

  test('does not count the current manager when sender uid is missing', () {
    expect(
      isUnreadIncomingChatMessage(
        _message(authorRole: 'manager', isManager: true),
        currentUid: '',
        currentRole: 'manager',
      ),
      isFalse,
    );
  });

  test('does not count the current resident when sender uid is missing', () {
    expect(
      isUnreadIncomingChatMessage(
        _message(),
        currentUid: '',
        currentRole: 'user',
      ),
      isFalse,
    );
  });

  test('counts an unread message from a different role', () {
    expect(
      isUnreadIncomingChatMessage(
        _message(authorRole: 'resident'),
        currentUid: '',
        currentRole: 'manager',
      ),
      isTrue,
    );
  });

  test('sender uid takes precedence over role fallback', () {
    expect(
      isUnreadIncomingChatMessage(
        _message(uid: 'current-user', authorRole: 'resident'),
        currentUid: 'current-user',
        currentRole: 'manager',
      ),
      isFalse,
    );
  });

  test('does not count pending outgoing messages', () {
    expect(
      isUnreadIncomingChatMessage(
        _message(isPending: true),
        currentUid: '',
        currentRole: 'manager',
      ),
      isFalse,
    );
  });
}
