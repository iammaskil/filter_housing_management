// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/modules/meetings/state/meeting_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:filter_housing_management_app/src/modules/meetings/repository/meeting_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../common/model/meeting_model.dart';

final meetingControllerProvider =
    StateNotifierProvider<MeetingController, MeetingState>((ref) {
  final meetingRepository = ref.read(meetingRepositoryProvider);
  return MeetingController(meetingRepository);
});

class MeetingController extends StateNotifier<MeetingState> {
  final MeetingRepository _repository;
  MeetingController(
    this._repository,
  ) : super(
          MeetingState(const AsyncValue.loading(), MeetingLoadingState.idle),
        );

  Stream<QuerySnapshot> get getMeetings => _repository.getMeetings();

  Future<void> createMeeting(Meeting meeting, BuildContext context) async {
    state =
        MeetingState(const AsyncValue.loading(), MeetingLoadingState.loading);
    String id = const Uuid().v4();
    final meetingUpdate = meeting.copyWith(meetingId: id);
    final result = await _repository.createMeeting(meetingUpdate);
    state = MeetingState(
      result.fold(
        (_) {
          context.pop();
          return AsyncValue.data(meeting);
        },
        (failure) => AsyncValue.error(failure.message, StackTrace.current),
      ),
      MeetingLoadingState.idle,
    );
  }
}
