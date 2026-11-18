import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';

bool isUnreadIncomingChatMessage(
  ComplaintConversation message, {
  required String currentUid,
  required String currentRole,
}) {
  if (message.isPending || message.isFailed) return false;

  if (currentUid.isNotEmpty && message.uid.isNotEmpty) {
    return message.uid != currentUid &&
        (!message.recipientUids.isNotEmpty ||
            message.recipientUids.contains(currentUid)) &&
        !message.isReadByUid(currentUid);
  }

  if (message.isRead) return false;
  final normalizedCurrentRole = _normalizeRole(currentRole) ?? '';
  if (normalizedCurrentRole.isEmpty) return false;

  final messageRole = _normalizeRole(message.authorRole) ??
      (message.isManger ? 'manager' : 'resident');
  return messageRole != normalizedCurrentRole;
}

String? _normalizeRole(String? role) {
  final normalized = role?.trim().toLowerCase();
  if (normalized == null || normalized.isEmpty) return null;
  if (normalized == 'user') return 'resident';
  if (normalized == 'financial secretary') return 'financial_secretary';
  return normalized;
}
