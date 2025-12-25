import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../common/model/estate.dart';



enum AuthLoadingState {
  idle, // Initial state
  loading,
}

class AuthState {
  final AsyncValue<Estate> estate;
  final AuthLoadingState loadingState;

  AuthState(this.estate, this.loadingState);
}
