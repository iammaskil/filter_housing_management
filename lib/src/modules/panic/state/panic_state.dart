import 'package:filter_housing_management_app/src/common/model/panic_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum PanicLoadingState { idle, loading }

class PanicState {
  final AsyncValue<PanicModel> panic;
  final PanicLoadingState panicLoadingState;

  PanicState({required this.panic, required this.panicLoadingState});
}
