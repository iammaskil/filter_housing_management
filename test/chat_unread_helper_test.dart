import 'package:flutter_test/flutter_test.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/modules/complaints/local/chat_unread_helper.dart';

ComplaintConversation _message({
  String uid = '',
  String? authorRole,
  bool isManager = false,
  bool isRead = false,
  bool isPending = false,
  bool isFailed = false,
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
  );
}

void main() {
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
