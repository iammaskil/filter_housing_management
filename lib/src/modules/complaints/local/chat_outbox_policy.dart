import 'dart:async';
import 'package:firebase_core/firebase_core.dart';

class ChatOutboxPolicy {
  static const int maxAutomaticAttempts = 3;

  static bool shouldAutomaticallyRetry(String status, int attempts) =>
      attempts < maxAutomaticAttempts &&
      const {'pending', 'uploading', 'retryable', 'unconfirmed'}
          .contains(status);

  static String statusForFailure({
    required bool isRetryable,
    required bool isUnconfirmed,
  }) {
    if (isUnconfirmed) return 'unconfirmed';
    return isRetryable ? 'retryable' : 'failed';
  }

  static bool isRetryableError(Object error) {
    if (error is TimeoutException) return true;
    if (error is! FirebaseException) return false;
    return const {
      'unavailable',
      'deadline-exceeded',
      'network-request-failed',
      'retry-limit-exceeded',
    }.contains(error.code);
  }
}
