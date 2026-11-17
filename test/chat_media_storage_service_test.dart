import 'package:flutter_test/flutter_test.dart';
import 'package:filter_housing_management_app/src/common/services/chat_media_storage_service.dart';

void main() {
  test('recognizes video files and media URLs with query strings', () {
    expect(
      ChatMediaStorageService.isVideoPath(
        'https://example.com/video.MP4?token=abc',
      ),
      isTrue,
    );
    expect(
      ChatMediaStorageService.isVideoPath('/storage/VID_123.3gp'),
      isTrue,
    );
    expect(
      ChatMediaStorageService.isVideoPath('/storage/IMG_123.jpg'),
      isFalse,
    );
  });
}
