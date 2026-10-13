import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

/// Uses Firebase Realtime Database to broadcast and observe typing state.
/// Path: typing/{complaintId}/{uid} = { isTyping: bool, timestamp: int }
class TypingIndicatorService {
  final FirebaseDatabase _db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: 'https://filter-2abf1-default-rtdb.firebaseio.com/',
  );
  Timer? _clearTimer;

  DatabaseReference _ref(String complaintId, String uid) =>
      _db.ref('typing/$complaintId/$uid');

  /// Call when the local user starts typing.
  Future<void> setTyping({
    required String complaintId,
    required String uid,
    required bool isTyping,
  }) async {
    final ref = _ref(complaintId, uid);
    if (isTyping) {
      await ref.set({
        'isTyping': true,
        'timestamp': ServerValue.timestamp,
      });
      // Auto-register removal on disconnect
      await ref.onDisconnect().remove();
      // Safety timer: clear after 5s of inactivity (debounce reset by caller)
      _clearTimer?.cancel();
      _clearTimer = Timer(const Duration(seconds: 5), () {
        ref.remove();
      });
    } else {
      _clearTimer?.cancel();
      await ref.remove();
    }
  }

  /// Stream of whether the OTHER party (not [myUid]) is currently typing.
  Stream<bool> watchOtherTyping({
    required String complaintId,
    required String myUid,
  }) {
    final ref = _db.ref('typing/$complaintId');
    return ref.onValue.map((event) {
      final data = event.snapshot.value;
      if (data == null || data is! Map) return false;
      for (final entry in (data).entries) {
        if (entry.key == myUid) continue;
        final val = entry.value;
        if (val is Map && val['isTyping'] == true) {
          return true;
        }
      }
      return false;
    });
  }

  /// Call when the local user starts recording.
  Future<void> setRecording({
    required String complaintId,
    required String uid,
    required bool isRecording,
  }) async {
    final ref = _db.ref('recording/$complaintId/$uid');
    if (isRecording) {
      await ref.set({
        'isRecording': true,
        'timestamp': ServerValue.timestamp,
      });
      await ref.onDisconnect().remove();
      
      // Auto clear after 1 minute as safety fallback
      Timer(const Duration(minutes: 1), () {
        ref.remove();
      });
    } else {
      await ref.remove();
    }
  }

  /// Stream of whether the OTHER party (not [myUid]) is currently recording.
  Stream<bool> watchOtherRecording({
    required String complaintId,
    required String myUid,
  }) {
    final ref = _db.ref('recording/$complaintId');
    return ref.onValue.map((event) {
      final data = event.snapshot.value;
      if (data == null || data is! Map) return false;
      for (final entry in (data).entries) {
        if (entry.key == myUid) continue;
        final val = entry.value;
        if (val is Map && val['isRecording'] == true) {
          return true;
        }
      }
      return false;
    });
  }

  void dispose() {
    _clearTimer?.cancel();
  }
}
