import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

class TypingParticipant {
  final String uid;
  final String name;
  final String role; // 'resident', 'manager', 'technician'
  final bool isRecording; // false = typing, true = recording

  const TypingParticipant({
    required this.uid,
    required this.name,
    this.role = '',
    this.isRecording = false,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TypingParticipant &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          name == other.name &&
          role == other.role &&
          isRecording == other.isRecording;

  @override
  int get hashCode =>
      uid.hashCode ^ name.hashCode ^ role.hashCode ^ isRecording.hashCode;
}

extension TypingParticipantsX on List<TypingParticipant> {
  String formatActivityText() {
    if (isEmpty) return '';

    final recordingList = where((p) => p.isRecording).toList();
    final typingList = where((p) => !p.isRecording).toList();

    String joinNames(List<TypingParticipant> list) {
      final names = list
          .map((p) => p.name.trim().isNotEmpty ? p.name.trim() : 'Someone')
          .toList();
      if (names.length == 1) return names.first;
      if (names.length == 2) return '${names[0]} and ${names[1]}';
      return '${names[0]}, ${names[1]} and others';
    }

    if (recordingList.isNotEmpty && typingList.isNotEmpty) {
      final recNames = joinNames(recordingList);
      final typNames = joinNames(typingList);
      return '$typNames is typing, $recNames is recording...';
    }

    if (recordingList.isNotEmpty) {
      final names = joinNames(recordingList);
      final verb = recordingList.length > 1
          ? 'are recording audio...'
          : 'is recording a voice note...';
      return '$names $verb';
    }

    if (typingList.isNotEmpty) {
      final names = joinNames(typingList);
      final verb = typingList.length > 1 ? 'are typing...' : 'is typing...';
      return '$names $verb';
    }

    return '';
  }

  bool get hasRecording => any((p) => p.isRecording);
}

/// Uses Firebase Realtime Database to broadcast and observe multi-participant typing/recording state.
/// Path: typing/{complaintId}/{uid} = { isTyping: bool, name: String, role: String, timestamp: int }
/// Path: recording/{complaintId}/{uid} = { isRecording: bool, name: String, role: String, timestamp: int }
class TypingIndicatorService {
  final FirebaseDatabase _db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: 'https://filter-2abf1-default-rtdb.firebaseio.com/',
  );
  Timer? _clearTimer;

  DatabaseReference _ref(String complaintId, String uid) =>
      _db.ref('typing/$complaintId/$uid');

  /// Call when the local user starts or stops typing.
  Future<void> setTyping({
    required String complaintId,
    required String uid,
    required bool isTyping,
    String? name,
    String? role,
  }) async {
    final ref = _ref(complaintId, uid);
    if (isTyping) {
      await ref.set({
        'isTyping': true,
        if (name != null && name.isNotEmpty) 'name': name,
        if (role != null && role.isNotEmpty) 'role': role,
        'timestamp': ServerValue.timestamp,
      });
      await ref.onDisconnect().remove();
      _clearTimer?.cancel();
      _clearTimer = Timer(const Duration(seconds: 5), () {
        ref.remove();
      });
    } else {
      _clearTimer?.cancel();
      await ref.remove();
    }
  }

  /// Call when the local user starts or stops recording.
  Future<void> setRecording({
    required String complaintId,
    required String uid,
    required bool isRecording,
    String? name,
    String? role,
  }) async {
    final ref = _db.ref('recording/$complaintId/$uid');
    if (isRecording) {
      await ref.set({
        'isRecording': true,
        if (name != null && name.isNotEmpty) 'name': name,
        if (role != null && role.isNotEmpty) 'role': role,
        'timestamp': ServerValue.timestamp,
      });
      await ref.onDisconnect().remove();
      Timer(const Duration(minutes: 1), () {
        ref.remove();
      });
    } else {
      await ref.remove();
    }
  }

  /// Stream of active participants (typing or recording), excluding [myUid].
  Stream<List<TypingParticipant>> watchActiveParticipants({
    required String complaintId,
    required String myUid,
    String Function(String uid, String role)? nameResolver,
  }) {
    final typingRef = _db.ref('typing/$complaintId');
    final recordingRef = _db.ref('recording/$complaintId');

    late StreamController<List<TypingParticipant>> controller;
    StreamSubscription<DatabaseEvent>? typingSub;
    StreamSubscription<DatabaseEvent>? recordingSub;

    Map<dynamic, dynamic> typingData = {};
    Map<dynamic, dynamic> recordingData = {};

    void emitCombined() {
      if (controller.isClosed) return;
      final List<TypingParticipant> participants = [];
      final Set<String> handledUids = {};

      // 1. Check recording users first (takes visual priority over typing)
      for (final entry in recordingData.entries) {
        final uid = entry.key.toString();
        if (uid == myUid) continue;
        final val = entry.value;
        if (val is Map && val['isRecording'] == true) {
          final role = (val['role'] as String?) ?? '';
          String name = (val['name'] as String?) ?? '';
          if (name.trim().isEmpty && nameResolver != null) {
            name = nameResolver(uid, role);
          }
          if (name.trim().isEmpty) {
            name = role.isNotEmpty
                ? '${role[0].toUpperCase()}${role.substring(1)}'
                : 'Someone';
          }
          participants.add(TypingParticipant(
            uid: uid,
            name: name,
            role: role,
            isRecording: true,
          ));
          handledUids.add(uid);
        }
      }

      // 2. Check typing users (if not already recorded as recording)
      for (final entry in typingData.entries) {
        final uid = entry.key.toString();
        if (uid == myUid || handledUids.contains(uid)) continue;
        final val = entry.value;
        if (val is Map && val['isTyping'] == true) {
          final role = (val['role'] as String?) ?? '';
          String name = (val['name'] as String?) ?? '';
          if (name.trim().isEmpty && nameResolver != null) {
            name = nameResolver(uid, role);
          }
          if (name.trim().isEmpty) {
            name = role.isNotEmpty
                ? '${role[0].toUpperCase()}${role.substring(1)}'
                : 'Someone';
          }
          participants.add(TypingParticipant(
            uid: uid,
            name: name,
            role: role,
            isRecording: false,
          ));
        }
      }

      controller.add(participants);
    }

    controller = StreamController<List<TypingParticipant>>.broadcast(
      onListen: () {
        typingSub = typingRef.onValue.listen((event) {
          final val = event.snapshot.value;
          typingData = (val is Map) ? val : {};
          emitCombined();
        });
        recordingSub = recordingRef.onValue.listen((event) {
          final val = event.snapshot.value;
          recordingData = (val is Map) ? val : {};
          emitCombined();
        });
      },
      onCancel: () {
        typingSub?.cancel();
        recordingSub?.cancel();
      },
    );

    return controller.stream;
  }

  /// Legacy stream of whether the OTHER party is typing.
  Stream<bool> watchOtherTyping({
    required String complaintId,
    required String myUid,
  }) {
    return watchActiveParticipants(complaintId: complaintId, myUid: myUid)
        .map((list) => list.any((p) => !p.isRecording));
  }

  /// Legacy stream of whether the OTHER party is recording.
  Stream<bool> watchOtherRecording({
    required String complaintId,
    required String myUid,
  }) {
    return watchActiveParticipants(complaintId: complaintId, myUid: myUid)
        .map((list) => list.any((p) => p.isRecording));
  }

  void dispose() {
    _clearTimer?.cancel();
  }
}
