import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'chat_drift_local_db_service.dart';

class UnsentEventWatcher {
  UnsentEventWatcher({
    required this.collection,
    required this.applyEvent,
    this.scopeKey,
  });

  final CollectionReference<Map<String, dynamic>> collection;
  final String? scopeKey;
  final Future<void> Function(
    String eventId,
    Map<String, dynamic> event,
  ) applyEvent;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  Timer? _retryTimer;
  Future<void> _eventQueue = Future<void>.value();
  DateTime? _cursorAt;
  String? _cursorId;
  int _retryCount = 0;
  bool _disposed = false;

  Future<void> start() async {
    await _reloadCursorAndListen();
  }

  Future<void> _reloadCursorAndListen() async {
    try {
      final service = ChatLocalDbService.instance;
      final cursor =
          await service.getDeletionEventCursor(scopeKey ?? collection.path);
      if (_disposed) return;
      _cursorAt = cursor?.deletedAt.toUtc();
      _cursorId = cursor?.eventId;
      _listen();
    } catch (error) {
      debugPrint('Failed to load unsend cursor for ${collection.path}: $error');
      _scheduleRetry();
    }
  }

  void _listen() {
    if (_disposed) return;
    Query<Map<String, dynamic>> query =
        collection.orderBy('deleted_at').orderBy(FieldPath.documentId);
    final cursorAt = _cursorAt;
    final cursorId = _cursorId;
    if (cursorAt != null && cursorId != null) {
      query = query.startAfter([
        Timestamp.fromDate(cursorAt),
        cursorId,
      ]);
    }

    unawaited(_subscription?.cancel());
    _subscription = query
        .snapshots(includeMetadataChanges: true)
        .listen(_enqueueSnapshot, onError: _onStreamError);
  }

  void _enqueueSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    if (_disposed || snapshot.metadata.isFromCache) return;
    _eventQueue = _eventQueue.then((_) => _applySnapshot(snapshot)).catchError(
      (Object error, StackTrace stackTrace) {
        debugPrint(
            'Failed to apply unsend events for ${collection.path}: $error');
        _scheduleRetry();
      },
    );
  }

  Future<void> _applySnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) async {
    for (final document in snapshot.docs) {
      if (_disposed || document.metadata.hasPendingWrites) continue;
      final deletedAt = document.data()['deleted_at'];
      if (deletedAt is! Timestamp) {
        throw StateError(
          'Unsend event ${document.id} has no server deletion timestamp.',
        );
      }

      final eventTime = deletedAt.toDate().toUtc();
      if (!_isAfterCursor(eventTime, document.id)) continue;
      await applyEvent(document.id, document.data());
      await ChatLocalDbService.instance.saveDeletionEventCursor(
        scopeKey: scopeKey ?? collection.path,
        deletedAt: eventTime,
        eventId: document.id,
      );
      _cursorAt = eventTime;
      _cursorId = document.id;
      _retryCount = 0;
    }
  }

  bool _isAfterCursor(DateTime eventTime, String eventId) {
    final cursorAt = _cursorAt;
    final cursorId = _cursorId;
    if (cursorAt == null || cursorId == null) return true;
    final timestampOrder = eventTime.compareTo(cursorAt);
    return timestampOrder > 0 ||
        (timestampOrder == 0 && eventId.compareTo(cursorId) > 0);
  }

  void _onStreamError(Object error, StackTrace stackTrace) {
    debugPrint('Failed to watch unsend events for ${collection.path}: $error');
    _scheduleRetry();
  }

  void _scheduleRetry() {
    if (_disposed || _retryTimer != null) return;
    unawaited(_subscription?.cancel());
    _subscription = null;
    final delaySeconds = 1 << _retryCount.clamp(0, 5);
    _retryCount++;
    _retryTimer = Timer(
      Duration(seconds: delaySeconds),
      () {
        _retryTimer = null;
        unawaited(_reloadCursorAndListen());
      },
    );
  }

  Future<void> dispose() async {
    _disposed = true;
    _retryTimer?.cancel();
    await _subscription?.cancel();
  }
}
