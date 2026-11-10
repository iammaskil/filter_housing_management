import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';

class NetworkException extends FirebaseException {
  @override
  final String message;

  NetworkException([this.message = 'No connection to server. Please check your internet connection.'])
      : super(
          plugin: 'cloud_firestore',
          code: 'unavailable',
          message: message,
        );

  @override
  String toString() => message;
}

/// Utility for executing Firestore writes that MUST be confirmed by the server
/// and fail quickly if offline (instead of silently queueing into local cache).
class SafeFirestore {
  static const Duration defaultTimeout = Duration(seconds: 10);

  /// Executes operations inside [runTransaction] with an enforced server [timeout].
  ///
  /// In Cloud Firestore, transactions bypass the offline pending-write queue and
  /// require a direct handshake with the server. If the device is offline or the
  /// server does not respond within [timeout], a [NetworkException] is thrown.
  static Future<T> write<T>(
    FirebaseFirestore db,
    Future<T> Function(Transaction tx) action, {
    Duration timeout = defaultTimeout,
  }) async {
    try {
      return await db.runTransaction(action).timeout(timeout);
    } on TimeoutException {
      throw NetworkException(
        'Connection timed out. Please check your internet connection and try again.',
      );
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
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

