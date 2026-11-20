import 'package:flutter_test/flutter_test.dart';
import 'package:filter_housing_management_app/src/common/services/passcode_service.dart';

void main() {
  group('PasscodeService.shouldLockAfterBackground', () {
    final backgroundedAt = DateTime.utc(2025, 1, 1);

    test('does not lock before the configured delay', () {
      expect(
        PasscodeService.shouldLockAfterBackground(
          lockAfterSeconds: 60,
          backgroundedAt: backgroundedAt,
          now: backgroundedAt.add(const Duration(seconds: 59)),
        ),
        isFalse,
      );
    });

    test('locks when the configured delay has elapsed', () {
      expect(
        PasscodeService.shouldLockAfterBackground(
          lockAfterSeconds: 60,
          backgroundedAt: backgroundedAt,
          now: backgroundedAt.add(const Duration(seconds: 60)),
        ),
        isTrue,
      );
    });

    test('locks immediately and respects disabled or missing timestamps', () {
      expect(
        PasscodeService.shouldLockAfterBackground(
          lockAfterSeconds: 0,
          backgroundedAt: null,
          now: backgroundedAt,
        ),
        isTrue,
      );
      expect(
        PasscodeService.shouldLockAfterBackground(
          lockAfterSeconds: -1,
          backgroundedAt: backgroundedAt,
          now: backgroundedAt.add(const Duration(days: 1)),
        ),
        isFalse,
      );
      expect(
        PasscodeService.shouldLockAfterBackground(
          lockAfterSeconds: 60,
          backgroundedAt: null,
          now: backgroundedAt.add(const Duration(days: 1)),
        ),
        isFalse,
      );
    });
  });
}
