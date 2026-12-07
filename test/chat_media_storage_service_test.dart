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

  group('gallery media validation', () {
    test('allows photos and videos and rejects audio, PDFs, and other files',
        () {
      expect(
        ChatMediaStorageService.resolveAllowedGalleryMediaType('/tmp/a.jpg'),
        ChatMediaType.image,
      );
      expect(
        ChatMediaStorageService.resolveAllowedGalleryMediaType('/tmp/v.mp4'),
        ChatMediaType.video,
      );
      expect(
        ChatMediaStorageService.resolveAllowedGalleryMediaType(
          'content://media/external/images/media/42',
          mimeType: 'image/png',
        ),
        ChatMediaType.image,
      );
      expect(
        ChatMediaStorageService.resolveAllowedGalleryMediaType('/tmp/doc.pdf'),
        isNull,
      );
      expect(
        ChatMediaStorageService.resolveAllowedGalleryMediaType(
          '/tmp/voice.m4a',
          mimeType: 'audio/mp4',
        ),
        isNull,
      );
    });

    test('rejects >150 MB and non-media items before saving', () {
      const mb = 1024 * 1024;
      final result = ChatMediaStorageService.validateMediaCandidates(
        candidates: const [
          MediaSelectionCandidate(path: '/tmp/doc.pdf', sizeBytes: 2 * mb),
          MediaSelectionCandidate(path: '/tmp/photo.jpg', sizeBytes: 5 * mb),
          MediaSelectionCandidate(
            path: '/tmp/huge_video.mp4',
            sizeBytes: 151 * mb,
          ),
        ],
        existingCount: 0,
        existingTotalBytes: 0,
      );

      expect(result.accepted.length, 1);
      expect(result.accepted.single.candidate.path, '/tmp/photo.jpg');
      expect(result.unsupportedTypeCount, 1);
      expect(result.oversizedCount, 1);
      expect(
        ChatMediaStorageService.buildValidationErrorMessage(result),
        contains('150 MB'),
      );
    });

    test('enforces 150 MB total across existing and new attachments', () {
      const mb = 1024 * 1024;
      final result = ChatMediaStorageService.validateMediaCandidates(
        candidates: const [
          MediaSelectionCandidate(path: '/tmp/vid_60.mp4', sizeBytes: 60 * mb),
          MediaSelectionCandidate(path: '/tmp/img_40.jpg', sizeBytes: 40 * mb),
        ],
        existingCount: 1,
        existingTotalBytes: 100 * mb,
      );

      expect(result.accepted.length, 1);
      expect(result.accepted.single.candidate.path, '/tmp/img_40.jpg');
      expect(result.oversizedCount, 1);
    });
  });
}
