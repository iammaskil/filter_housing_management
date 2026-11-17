import '../common/model/complaint_conversation.dart';
import '../common/services/chat_media_storage_service.dart';

class ComplaintPreviewHelper {
  /// Converts internal system messages into clean, modern human-readable text for chat bubbles.
  static String formatSystemMessage(String rawMessage, {bool isManager = false}) {
    var text = rawMessage.trim();
    if (text.startsWith('system:')) {
      text = text.substring(7).trim();
    }

    if (text == 'opened_by_management') {
      return isManager
          ? 'You opened this complaint'
          : 'Management opened your complaint';
    }
    if (text == 'closed_by_manager') {
      return isManager
          ? 'You manually closed this ticket'
          : 'Management manually closed this ticket';
    }
    if (text == 'closed_by_resident') {
      return isManager
          ? 'Resident manually closed this ticket'
          : 'You manually closed this ticket';
    }
    if (text == 'closed_inactivity') {
      return 'Ticket closed due to inactivity';
    }
    if (text.contains('Resident signed off this complaint as resolved') ||
        text.contains('Resident successfully signed off')) {
      return isManager
          ? 'Resident signed off this complaint as resolved'
          : 'You signed off this complaint as resolved';
    }
    if (text.contains('Management signed off this complaint as completed') ||
        text.contains('Manager successfully signed off')) {
      return isManager
          ? 'You signed off this complaint as completed'
          : 'Management signed off this complaint as completed';
    }
    if (text.contains('Work order was cancelled by management')) {
      return 'Work order was cancelled by Management';
    }
    if (text.contains('Work completed by technician')) {
      return 'Work completed by technician. Please inspect and sign off.';
    }
    if (text.contains('Technician unassigned')) {
      return 'Technician unassigned. Ticket returned to queue.';
    }

    if (text.isNotEmpty) {
      return text[0].toUpperCase() + text.substring(1);
    }
    return text;
  }

  /// System message formatting specifically for the complaint list tile preview.
  static String formatSystemMessageForList(String rawMessage) {
    var text = rawMessage.trim();
    if (text.startsWith('system:')) {
      text = text.substring(7).trim();
    }

    if (text == 'opened_by_management') {
      return 'Ticket opened by Management';
    }
    if (text == 'closed_by_manager') {
      return 'Ticket closed by Management';
    }
    if (text == 'closed_by_resident') {
      return 'Ticket closed by Resident';
    }
    if (text == 'closed_inactivity') {
      return 'Ticket closed due to inactivity';
    }
    if (text.contains('Work completed by technician') ||
        text.toLowerCase().contains('technician')) {
      return 'Work completed by technician';
    }
    if (text.contains('signed off') ||
        text.contains('resolved') ||
        text.contains('completed')) {
      if (text.toLowerCase().contains('resident')) {
        return 'Resident marked ticket as resolved';
      }
      return 'Management marked ticket as completed';
    }
    if (text.contains('assigned to technician') ||
        text.contains('has been assigned')) {
      return text;
    }
    if (text.contains('started work')) {
      return text;
    }
    if (text.contains('cancelled by management')) {
      return 'Work order cancelled by Management';
    }

    if (text.isNotEmpty) {
      return text[0].toUpperCase() + text.substring(1);
    }
    return text;
  }

  /// Formats the last message preview on complaint list cards (swipe-to-delete cards).
  static String formatLastMessage(ComplaintConversation? conversation) {
    if (conversation == null) return '';

    final message = conversation.message.trim();
    final hasVoiceNote = conversation.voiceNoteUrl != null &&
        conversation.voiceNoteUrl!.isNotEmpty;
    final videosCount = conversation.videoUrls.length;
    final isLegacyVideo = conversation.isVideo ||
        ChatMediaStorageService.isVideoPath(conversation.imageUrl);
    final photosCount = conversation.imageUrls.isNotEmpty
        ? conversation.imageUrls
            .where((url) => !ChatMediaStorageService.isVideoPath(url))
            .length
        : (conversation.imageUrl.isNotEmpty &&
                !ChatMediaStorageService.isVideoPath(conversation.imageUrl)
            ? 1
            : 0);

    // 1. System messages
    if (message.startsWith('system:')) {
      return formatSystemMessageForList(message);
    }

    // 2. Voice Note
    if (hasVoiceNote) {
      final duration = conversation.voiceNoteDurationSeconds;
      if (duration != null && duration > 0) {
        final m = duration ~/ 60;
        final s = (duration % 60).toString().padLeft(2, '0');
        return 'Voice note ($m:$s)';
      }
      return 'Voice note';
    }

    // 3. Videos and photos
    if (videosCount > 0 || isLegacyVideo) {
      final videoCount = videosCount > 0 ? videosCount : 1;
      final videoTag = videoCount > 1 ? '$videoCount Videos' : 'Video';
      final mediaTag = photosCount > 0
          ? '$videoTag, ${photosCount > 1 ? '$photosCount Photos' : 'Photo'}'
          : videoTag;
      return message.isNotEmpty ? '$mediaTag • $message' : mediaTag;
    }

    // 4. Photos
    if (photosCount > 0) {
      final photoTag = photosCount > 1 ? '$photosCount Photos' : 'Photo';
      if (message.isNotEmpty) {
        return '$photoTag • $message';
      }
      return photoTag;
    }

    // 4. Regular Text Message
    return message;
  }
}
