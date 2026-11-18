import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filter_housing_management_app/src/modules/complaints/local/chat_outbox_policy.dart';

void main() {
  test('automatic retries are bounded and exclude permanent failures', () {
    expect(ChatOutboxPolicy.shouldAutomaticallyRetry('retryable', 0), isTrue);
    expect(ChatOutboxPolicy.shouldAutomaticallyRetry('unconfirmed', 2), isTrue);
    expect(ChatOutboxPolicy.shouldAutomaticallyRetry('retryable', 3), isFalse);
    expect(ChatOutboxPolicy.shouldAutomaticallyRetry('failed', 0), isFalse);
  });

  test('only transient delivery errors are automatically retryable', () {
    expect(
      ChatOutboxPolicy.isRetryableError(
        FirebaseException(plugin: 'firestore', code: 'unavailable'),
      ),
      isTrue,
    );
    expect(
      ChatOutboxPolicy.isRetryableError(TimeoutException('timed out')),
      isTrue,
    );
    expect(ChatOutboxPolicy.isRetryableError(StateError('invalid')), isFalse);
  });
}
