import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum UserLoadingState {
  idle, // Initial state
  loading,
}

class UserState {
  final AsyncValue<EstateUser> user;
  final UserLoadingState loadingState;

  UserState(this.user, this.loadingState);
}
