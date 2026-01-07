
// network_provider.dart
import 'dart:async';
import 'package:filter_housing_management_app/src/constants/network_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:internet_connection_checker/internet_connection_checker.dart';


class NetworkNotifier extends StateNotifier<NetworkState> {
  static const Duration _checkInterval = Duration(seconds: 5);
  static const Duration _speedTestTimeout = Duration(seconds: 5);
  static const Duration _slowConnectionThreshold = Duration(seconds: 3);
  static const Duration _snackbarAutoHideDuration = Duration(seconds: 3);
  static const String _speedTestUrl = 'https://www.google.com';

  StreamSubscription<InternetConnectionStatus>? _connectionSubscription;
  Timer? _periodicCheckTimer;
  Timer? _snackbarHideTimer;
  bool _wasOffline = false;

  NetworkNotifier() : super(const NetworkState.initial()) {
    _initialize();
  }

  /// Initialize network monitoring
  Future<void> _initialize() async {
    await _performNetworkCheck();
    _startConnectionMonitoring();
    _startPeriodicChecks();
  }

  /// Start listening to connection status changes
  void _startConnectionMonitoring() {
    _connectionSubscription = InternetConnectionChecker()
        .onStatusChange
        .listen(_handleConnectionStatusChange);
  }

  /// Start periodic network quality checks
  void _startPeriodicChecks() {
    _periodicCheckTimer = Timer.periodic(_checkInterval, (_) async {
      final hasConnection = await InternetConnectionChecker().hasConnection;
      if (hasConnection) {
        await _performNetworkCheck();
      } else {
        _updateState(
          isOnline: false,
          message: 'Offline',
          showSnackbar: true,
        );
      }
    });
  }

  /// Handle connection status changes from the listener
  Future<void> _handleConnectionStatusChange(
    InternetConnectionStatus status,
  ) async {
    if (status == InternetConnectionStatus.disconnected) {
      _updateState(
        isOnline: false,
        message: 'Offline',
        showSnackbar: true,
      );
    } else {
      await _performNetworkCheck();
    }
  }

  /// Perform comprehensive network check (connection + speed)
  Future<void> _performNetworkCheck() async {
    try {
      final stopwatch = Stopwatch()..start();
      final response = await http.get(Uri.parse(_speedTestUrl)).timeout(
            _speedTestTimeout,
            onTimeout: () => throw TimeoutException('Connection timeout'),
          );
      stopwatch.stop();

      final bool wasOfflineBefore = !state.isOnline;
      
      if (stopwatch.elapsed > _slowConnectionThreshold) {
        _updateState(
          isOnline: false,
          message: 'Slow',
          showSnackbar: true,
        );
      } else if (response.statusCode == 200) {
        _updateState(
          isOnline: true,
          message: wasOfflineBefore && _wasOffline ? 'Online' : '',
          showSnackbar: wasOfflineBefore && _wasOffline,
        );

        // Auto-hide "Back online" message
        if (wasOfflineBefore && _wasOffline) {
          _scheduleSnackbarHide();
        }
      } else {
        _updateState(
          isOnline: false,
          message: 'Offline',
          showSnackbar: true,
        );
      }
    } catch (e) {
      final message = e is TimeoutException
          ? 'Slow'
          : 'Offline';
      
      _updateState(
        isOnline: false,
        message: message,
        showSnackbar: true,
      );
    }
  }

  /// Update state and manage offline tracking
  void _updateState({
    required bool isOnline,
    required String message,
    required bool showSnackbar,
  }) {
    _snackbarHideTimer?.cancel();
    
    if (!isOnline) {
      _wasOffline = true;
    }
    
    state = state.copyWith(
      isOnline: isOnline,
      message: message,
      showSnackbar: showSnackbar,
    );
  }

  /// Schedule snackbar to hide after duration
  void _scheduleSnackbarHide() {
    _snackbarHideTimer?.cancel();
    _snackbarHideTimer = Timer(_snackbarAutoHideDuration, () {
      state = state.copyWith(showSnackbar: false);
      _wasOffline = false;
    });
  }

  @override
  void dispose() {
    _connectionSubscription?.cancel();
    _periodicCheckTimer?.cancel();
    _snackbarHideTimer?.cancel();
    super.dispose();
  }
}

final networkProvider = StateNotifierProvider<NetworkNotifier, NetworkState>(
  (ref) => NetworkNotifier(),
);
