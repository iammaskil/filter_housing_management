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

  test('labels legacy video messages as video', () {
    final message = conversation(imageUrl: 'https://example.com/clip.mp4');

    expect(ComplaintPreviewHelper.formatLastMessage(message), 'Video');
  });

  test('includes photo and video labels for mixed media', () {
    final message = conversation(
      imageUrls: ['https://example.com/photo.jpg'],
      videoUrls: ['https://example.com/clip.mp4'],
      mediaType: 'mixed',
    );

    expect(
      ComplaintPreviewHelper.formatLastMessage(message),
      'Video, Photo',
    );
  });

  test('counts a legacy photo URL alongside video URLs', () {
    final message = conversation(
      imageUrl: 'https://example.com/photo.jpg',
      videoUrls: ['https://example.com/clip.mp4'],
      mediaType: 'mixed',
    );

    expect(
      ComplaintPreviewHelper.formatLastMessage(message),
      'Video, Photo',
    );
  });
}
