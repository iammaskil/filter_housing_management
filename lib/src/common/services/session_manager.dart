import 'package:flutter_riverpod/flutter_riverpod.dart';

final sessionManagerProvider = Provider<SessionManager>((ref) {
  return SessionManager();
});

class SessionManager {
  SessionManager();

  void startListening() {}

  void stopListening() {}
}
