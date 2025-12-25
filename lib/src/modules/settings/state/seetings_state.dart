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
