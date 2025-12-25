import 'package:filter_housing_management_app/src/common/model/meeting_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum MeetingLoadingState {
  idle, // Initial state
  loading,
}

class MeetingState {
  final AsyncValue<Meeting> meeting;
  final MeetingLoadingState loadingState;

  MeetingState(this.meeting, this.loadingState);
}
