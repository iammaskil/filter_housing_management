// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:filter_housing_management_app/src/common/model/polls.dart';

enum PollLoadingState { idle, loading }

class PollState {
  final AsyncValue<Poll> poll;
  final File? file;
  final PollLoadingState loadingState;
  PollState({
    required this.poll,
    this.file,
    required this.loadingState,
  });

  PollState copyWith({
    AsyncValue<Poll>? poll,
    File? file,
    PollLoadingState? loadingState,
  }) {
    return PollState(
      poll: poll ?? this.poll,
      file: file ?? this.file,
      loadingState: loadingState ?? this.loadingState,
    );
  }
}
