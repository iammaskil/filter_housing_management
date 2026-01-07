import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


enum SettingsLoadingState {
  idle, // Initial state
  loading,
}

class SettingsState {
  final AsyncValue<EstateUser> user;
  final SettingsLoadingState loadingState;

  SettingsState(this.user, this.loadingState);
}

// Separate state for password reset to keep concerns separated
class PasswordResetState {
  final bool isLoading;
  final bool isEmailSent;
  final bool isAuthenticated;
  final String? error;
  
  PasswordResetState({
    this.isLoading = false,
    this.isEmailSent = false,
    this.isAuthenticated = false,
    this.error,
  });
  
  PasswordResetState copyWith({
    bool? isLoading,
    bool? isEmailSent,
    bool? isAuthenticated,
    String? error,
  }) {
    return PasswordResetState(
      isLoading: isLoading ?? this.isLoading,
      isEmailSent: isEmailSent ?? this.isEmailSent,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      error: error,
    );
  }
}
