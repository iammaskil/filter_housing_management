// ignore_for_file: avoid_print
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/modules/polls/repository/poll_repository.dart';
import 'package:filter_housing_management_app/src/modules/polls/state/poll_state.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../../../common/model/polls.dart';

final pollControllerProvider =
    StateNotifierProvider.autoDispose<PollController, PollState>((ref) {
  final repository = ref.read(pollRepositoryProvider);
  return PollController(repository);
});

class PollController extends StateNotifier<PollState> {
  final PollRepository _repository;

  PollController(this._repository)
      : super(
          PollState(
            poll: const AsyncLoading(),
            loadingState: PollLoadingState.idle,
          ),
        );

  Stream<QuerySnapshot> get pollStream => _repository.getPolls;

  Future<void> addUserToViewedUsersList({
    required String pollId,
    required String userId,
  }) async =>
      _repository.addUserToViewedUsersList(
        pollId,
        userId,
      );

  Future<File?> pickImage() async {
    try {
      final imageTemp = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 25,
      );

      final image = File(imageTemp!.path);

      state = PollState(
          file: image,
          poll: const AsyncLoading(),
          loadingState: PollLoadingState.idle);

      return image;
    } catch (e) {
      state = PollState(
          poll: const AsyncLoading(), loadingState: PollLoadingState.idle);
    }
    return null;
  }

  Future<void> createPoll(
      {required Poll poll, required BuildContext context}) async {
    state = PollState(
      poll: const AsyncLoading(),
      file: state.file,
      loadingState: PollLoadingState.loading,
    );
    String id = const Uuid().v4();
    final pollWithId = poll.copyWith(id: id);

    final result = await _repository.createPoll(pollWithId);

    if (!mounted) return;

    state = PollState(
      poll: result.fold((_) {
        if (state.file != null) {
          uploadImage(poll: pollWithId, context: context);
        } else if (context.mounted) {
          context.pop();
        }

        return AsyncData(pollWithId);
      }, (failure) => AsyncError(failure.message, StackTrace.current)),
      file: state.file,
      loadingState: PollLoadingState.loading,
    );
  }

  Future<void> updatePoll(Poll poll, BuildContext context) async {
    state = PollState(
      poll: const AsyncLoading(),
      file: state.file,
      loadingState: PollLoadingState.loading,
    );

    final result = await _repository.updatePoll(poll);

    if (!mounted) return;

    state = PollState(
      poll: result.fold(
        (_) {
          if (context.mounted) {
            context.pushReplacement(AppRoutes.poll);
          }
          return AsyncData(poll);
        },
        (failure) => AsyncError(failure.message, StackTrace.current),
      ),
      file: state.file,
      loadingState: PollLoadingState.idle,
    );
  }

  Future<void> uploadImage(
      {required Poll poll, required BuildContext context}) async {
    print('Upload pic called tho');
    state = PollState(
      poll: const AsyncValue.loading(),
      file: state.file,
      loadingState: PollLoadingState.loading,
    );

    final result = await _repository.uploadImage(state.file!, poll);

    if (!mounted) return;

    state = PollState(
      poll: result.fold(
        (downlaodUrl) {
          if (context.mounted) {
            updatePoll(poll.copyWith(imageUrl: downlaodUrl), context);
          }
          return AsyncData(poll);
        },
        (failure) => AsyncValue.error(failure.message, StackTrace.current),
      ),
      file: state.file,
      loadingState: PollLoadingState.idle,
    );
  }
  void removeImage() {
    state = PollState(
        poll: state.poll, loadingState: state.loadingState, file: null);
  }
}
