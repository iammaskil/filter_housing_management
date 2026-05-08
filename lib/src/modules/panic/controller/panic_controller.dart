import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/panic_model.dart';
import 'package:filter_housing_management_app/src/common/model/token_model.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/panic/repository/panic_repository.dart';
import 'package:filter_housing_management_app/src/modules/panic/state/panic_state.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oktoast/oktoast.dart';

final panicControllerProvider =
    StateNotifierProvider<PanicController, PanicState>((ref) {
  final repository = ref.read(panicRepositoryProvider);

  return PanicController(repository, ref.read);
});

class PanicController extends StateNotifier<PanicState> {
  final PanicRepository _repository;
  final Reader _reader;
  PanicController(this._repository, this._reader)
      : super(
          PanicState(
            panic: const AsyncLoading(),
            panicLoadingState: PanicLoadingState.idle,
          ),
        );

  Future<void> createPanic(PanicModel model, BuildContext context) async {
    state = PanicState(
        panic: AsyncData(model), panicLoadingState: PanicLoadingState.loading);
    final user = _reader(userProvider).user.value!;
    try {
      await _repository.createPanic(model);

      await sendPushNotification('Panic Alarm',
              '${user.name} from ${user.address} has initiated a panic alarm')
          .then((value) {
        dismissAllToast();
        showToastMessage('Panic Sent ✔️', false);
      });

      state = PanicState(
        panic: AsyncData(model),
        panicLoadingState: PanicLoadingState.idle,
      );
    } on FirebaseException catch (E) {
      state = PanicState(
        panic: AsyncError(E, StackTrace.current),
        panicLoadingState: PanicLoadingState.idle,
      );
    }
  }

  Future<void> sendPushNotification(
    String title,
    String details,
  ) async {
    try {
      List<EstateUser> userList = await _repository.getAllUsers();
      List<TokenModel> tokenList = await _repository.getAllTokens();

      List<String> residentUids = userList
          .where(
            (element) => element.uid != _reader(userProvider).user.value!.uid,
          )
          .where(
            (element) =>
                element.userType == UserType.security ||
                element.userType == UserType.manager,
          )
          .map((element) => element.uid)
          .toList();

      List<String> listOfUids = tokenList
          .where((element) => residentUids.contains(element.uid))
          .map((element) => element.uid)
          .toSet()
          .toList();

      if (listOfUids.isNotEmpty) {
        await _repository.sendOneSignalNotification(
          targetUids: listOfUids,
          title: title,
          body: details,
          route: '/panic',
        );
      }
    } catch (E) {}
  }
}