import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/utils/complaint_preview_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ComplaintConversation conversation({
    String imageUrl = '',
    List<String> imageUrls = const [],
    List<String> videoUrls = const [],
    String mediaType = 'text',
  }) {
    return ComplaintConversation(
      id: 'message-id',
      complaintId: 'complaint-id',
      createdAt: DateTime(2024),
      message: '',
      imageUrl: imageUrl,
      imageUrls: imageUrls,
      videoUrls: videoUrls,
      mediaType: mediaType,
      isManger: false,
      uid: 'user-id',
    );
  }

  test('labels a single photo and video by type', () {
    expect(
      ComplaintPreviewHelper.mediaSummary(
        conversation(imageUrls: const ['https://example.com/photo.jpg']),
      ),
      'Photo',
    );
    expect(
      ComplaintPreviewHelper.mediaSummary(
        conversation(
          videoUrls: const ['https://example.com/clip.mp4'],
          mediaType: 'video',
        ),
      ),
      'Video',
    );
  });

  test('counts unique mixed media attachments', () {
    final message = conversation(
      imageUrl: 'https://example.com/clip.mp4',
      imageUrls: const [
        'https://example.com/photo.jpg',
        'https://example.com/clip.mp4',
      ],
      videoUrls: const ['https://example.com/clip.mp4'],
      mediaType: 'mixed',
    );

    expect(
      ComplaintPreviewHelper.mediaSummary(message),
      '2 files sent',
    );
    expect(
      ComplaintPreviewHelper.formatLastMessage(message),
      '2 files sent',
    );
  });
}
