// network_state.dart
import 'package:flutter/foundation.dart';

@immutable
class NetworkState {
  final bool isOnline;
  final bool isSlow;
  final String message;
  final bool showSnackbar;

  const NetworkState({
    required this.isOnline,
    this.isSlow = false,
    required this.message,
    required this.showSnackbar,
  });

  const NetworkState.initial()
      : isOnline = true,
        isSlow = false,
        message = '',
        showSnackbar = false;

  NetworkState copyWith({
    bool? isOnline,
    bool? isSlow,
    String? message,
    bool? showSnackbar,
  }) {
    return NetworkState(
      isOnline: isOnline ?? this.isOnline,
      isSlow: isSlow ?? this.isSlow,
      message: message ?? this.message,
      showSnackbar: showSnackbar ?? this.showSnackbar,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NetworkState &&
          runtimeType == other.runtimeType &&
          isOnline == other.isOnline &&
          isSlow == other.isSlow &&
          message == other.message &&
          showSnackbar == other.showSnackbar;

  @override
  int get hashCode => Object.hash(isOnline, isSlow, message, showSnackbar);
}
