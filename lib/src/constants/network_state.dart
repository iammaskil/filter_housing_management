// network_state.dart
import 'package:flutter/foundation.dart';

@immutable
class NetworkState {
  final bool isOnline;
  final String message;
  final bool showSnackbar;

  const NetworkState({
    required this.isOnline,
    required this.message,
    required this.showSnackbar,
  });

  const NetworkState.initial()
      : isOnline = true,
        message = '',
        showSnackbar = false;

  NetworkState copyWith({
    bool? isOnline,
    String? message,
    bool? showSnackbar,
  }) {
    return NetworkState(
      isOnline: isOnline ?? this.isOnline,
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
          message == other.message &&
          showSnackbar == other.showSnackbar;

  @override
  int get hashCode => Object.hash(isOnline, message, showSnackbar);
}
