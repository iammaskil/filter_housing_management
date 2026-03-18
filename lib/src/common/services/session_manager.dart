import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../modules/auth/controller/auth_controller.dart';

final sessionManagerProvider = Provider<SessionManager>((ref) {
  return SessionManager(ref);
});

class SessionManager extends WidgetsBindingObserver {
  final Ref _ref;
  Timer? _inactivityTimer;

  // Set timeout duration (e.g., 5 minutes)
  final Duration _timeoutDuration = const Duration(minutes: 5);

  SessionManager(this._ref);

  void startListening() {
    WidgetsBinding.instance.addObserver(this);
  }

  void stopListening() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      // App went to background, start the timer
      _startTimer();
    } else if (state == AppLifecycleState.resumed) {
      // App came to foreground
      if (_inactivityTimer != null && _inactivityTimer!.isActive) {
        // User returned before timeout
        _cancelTimer();
      } else if (_inactivityTimer != null && !_inactivityTimer!.isActive) {
        // Timer finished while in background, meaning session expired.
        // We trigger logout since it's already expired.
        _logout();
      }
    }
  }

  void _startTimer() {
    _cancelTimer();
    _inactivityTimer = Timer(_timeoutDuration, () {
      // Timer completed in background. We don't force logout immediately if the app is
      // suspended, but the next time it resumes, the inactive timer will be caught.
      // If the app is active (unlikely if we only start timer on pause), it logs out.
      _logout();
    });
  }

  void _cancelTimer() {
    if (_inactivityTimer != null) {
      _inactivityTimer!.cancel();
    }
  }
  
  void _logout() {
    _cancelTimer();
    // Use the auth container to sign out
    final authNotifier = _ref.read(authControllerProvider.notifier);
    authNotifier.signOut(_ref);

    // We can emit an event or force a router push using a global key
    // if context is not easily available, or wait for the auth stream to redirect.
    // However, GoRouter redirect on AuthState might catch it automatically.
  }
}
