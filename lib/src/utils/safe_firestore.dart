import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';

class NetworkException extends FirebaseException {
  @override
  final String message;

  NetworkException([
    this.message =
        'No connection to server. Please check your internet connection.',
    String code = 'unavailable',
  ]) : super(
          plugin: 'cloud_firestore',
          code: code,
          message: message,
        );

  @override
  String toString() => message;
}

class UnconfirmedWriteException extends NetworkException {
  UnconfirmedWriteException([
    String message =
        "Couldn't confirm this was saved. Please check before retrying.",
  ]) : super(message, 'deadline-exceeded');
}

/// Utility for executing Firestore writes that MUST be confirmed by the server
/// and fail quickly if offline (instead of silently queueing into local cache).
class SafeFirestore {
  static const Duration defaultTimeout = Duration(seconds: 10);
  static const int defaultMaxAttempts = 1;

  /// Maps a [FirebaseException] error code to a short, user-friendly message.
  /// All Firestore errors are funnelled through here so callers never see
  /// raw SDK strings like "[cloud_firestore/unavailable] The service is…".
  static String _humanize(FirebaseException e) {
    switch (e.code) {
      case 'unavailable':
        return 'No internet. Please check your connection and try again.';
      case 'deadline-exceeded':
        return "Couldn't reach the server. Please try again.";
      case 'permission-denied':
        return "You don't have permission to do that.";
      case 'unauthenticated':
        return "You're not signed in. Please log in and try again.";
      case 'not-found':
        return 'The requested item no longer exists.';
      case 'already-exists':
        return 'This item already exists.';
      case 'resource-exhausted':
        return 'Too many requests. Please wait a moment and try again.';
      case 'cancelled':
        return 'The operation was cancelled.';
      case 'aborted':
      case 'failed-precondition':
        return 'Operation failed. Please refresh and try again.';
      case 'internal':
        return 'Something went wrong on our end. Please try again.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  /// Executes operations inside [runTransaction] with an enforced server [timeout].
  ///
  /// Transactions require a server connection. Offline errors throw
  /// [NetworkException]; a timeout throws [UnconfirmedWriteException] because
  /// the client cannot confirm whether the server committed the transaction.
  static Future<T> write<T>(
    FirebaseFirestore db,
    Future<T> Function(Transaction tx) action, {
    Duration timeout = defaultTimeout,
    int maxAttempts = defaultMaxAttempts,
  }) async {
    try {
      return await db.runTransaction(
        action,
        timeout: timeout,
        maxAttempts: maxAttempts,
      );
    } on TimeoutException {
      throw UnconfirmedWriteException();
    } on FirebaseException catch (e) {
      if (e.code == 'deadline-exceeded') {
        throw UnconfirmedWriteException();
      }
      // All Firebase errors become a friendly NetworkException so callers
      // never surface raw SDK strings to the user.
      throw NetworkException(_humanize(e), e.code);
    } catch (_) {
      throw NetworkException('Something went wrong. Please try again.');
    }
  }

  /// Runs a single document set/merge operation safely with server confirmation.
  static Future<void> setDoc(
    FirebaseFirestore db,
    DocumentReference<Map<String, dynamic>> docRef,
    Map<String, dynamic> data, {
    bool merge = false,
    Duration timeout = defaultTimeout,
  }) async {
    await write(db, (tx) async {
      tx.set(docRef, data, SetOptions(merge: merge));
    }, timeout: timeout);
  }

  /// Runs a single document update safely with server confirmation.
  static Future<void> updateDoc(
    FirebaseFirestore db,
    DocumentReference<Map<String, dynamic>> docRef,
    Map<String, dynamic> data, {
    Duration timeout = defaultTimeout,
  }) async {
    await write(db, (tx) async {
      tx.update(docRef, data);
    }, timeout: timeout);
  }

  /// Runs a single document deletion safely with server confirmation.
  static Future<void> deleteDoc(
    FirebaseFirestore db,
    DocumentReference<Map<String, dynamic>> docRef, {
    Duration timeout = defaultTimeout,
  }) async {
    await write(db, (tx) async {
      tx.delete(docRef);
    }, timeout: timeout);
  }
}
