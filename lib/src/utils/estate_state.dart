import 'package:filter_housing_management_app/src/common/model/estate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class EstateState {
  final AsyncValue<Estate> estate;

  EstateState({required this.estate});

  EstateState.initial() : estate = const AsyncValue.loading();

  EstateState copyWith({AsyncValue<Estate>? estate}) {
    return EstateState(estate: estate ?? this.estate);
  }
}