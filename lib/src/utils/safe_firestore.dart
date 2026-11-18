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
      if (e.code == 'unavailable') {
        throw NetworkException(
          'No connection to server. Please check your internet connection.',
        );
      }
      rethrow;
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
