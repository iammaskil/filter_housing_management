import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/invitations/repository/invitation_repository.dart';
import 'package:filter_housing_management_app/src/modules/invitations/state/invitation_state.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/multiple_invite_screen.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/widget/invite_form_helpers.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

final invitationControllerProvider =
    StateNotifierProvider<InvitationController, InvitationState>((ref) {
  final repository = ref.read(invitationRepositoryProvider);
  return InvitationController(repository, ref.read);
});

class InvitationController extends StateNotifier<InvitationState> {
  final InvitationRepository _repository;
  final Reader _reader;

  InvitationController(this._repository, this._reader)
      : super(
          InvitationState(
            invitation: const AsyncLoading(),
            invitationLoadingState: InvitationLoadingState.idle,
          ),
        );

  Stream<QuerySnapshot> get inviteStream => _repository.invitationStream;
  Stream<QuerySnapshot> get inviteCodes => _repository.invitationCodes;

  Future<void> createInvitation(
      Invite invite, BuildContext context, WidgetRef ref) async {
    state = InvitationState(
      invitation: const AsyncLoading(),
      invitationLoadingState: InvitationLoadingState.loading,
    );
    try {
      final user = _reader(userProvider).user.value;
      if (user == null) throw Exception('User not logged in');

      final inviteWithId = invite.copyWith(inviteId: const Uuid().v4());
      final inviteCodeTemplate = InviteCode(
        id: '',
        count: invite.limitCount,
        inviteId: inviteWithId.inviteId,
        stillValid: true,
        estateId: user.estateId,
        residentId: user.uid,
        code: '',
      );

      final result = await _repository.createInviteWithCode(
        invite: inviteWithId,
        inviteCodeTemplate: inviteCodeTemplate,
      );

      state = InvitationState(
        invitation: result.fold(
          (createdCode) {
            showPinBottomSheet(
              invite: inviteWithId,
              inviteCode: createdCode,
              ref: ref,
              context: context,
              userData: user,
              onDismiss: () => context.pop(),
            );
            return AsyncData(inviteWithId);
          },
          (r) => AsyncError(
            r.message,
            StackTrace.current,
          ),
        ),
        invitationLoadingState: InvitationLoadingState.idle,
      );
    } catch (e) {
      state = InvitationState(
        invitation: AsyncError(
          e,
          StackTrace.current,
        ),
        invitationLoadingState: InvitationLoadingState.idle,
      );
    }
  }

  Future<void> updateInvitation(Invite invite, BuildContext context) async {
    state = InvitationState(
      invitation: const AsyncLoading(),
      invitationLoadingState: InvitationLoadingState.loading,
    );
    try {
      final result = await _repository.updateInvite(invite);
      state = InvitationState(
        invitation: result.fold(
          (data) {
            showEditBottomSheet(
              context: context,
              onContinue: () => context.pop(),
            );
            return AsyncData(invite);
          },
          (r) => AsyncError(
            r.message,
            StackTrace.current,
          ),
        ),
        invitationLoadingState: InvitationLoadingState.idle,
      );
    } catch (e) {
      state = InvitationState(
        invitation: AsyncError(
          e,
          StackTrace.current,
        ),
        invitationLoadingState: InvitationLoadingState.idle,
      );
    }
  }



  Future<void> updateAllowExitScan(String inviteId, bool allow) async {
    await _repository.updateAllowExitScan(inviteId, allow);
  }

  /// Resident-initiated force exit. Shows a snackbar on failure.
  Future<void> forceExitGuest(
    BuildContext context,
    Invite invite, {
    String? guestId,
  }) async {
    final result = await _repository.forceExitGuest(invite, guestId: guestId);
    result.fold(
      (_) {},
      (failure) {
        if (context.mounted) {
          showErrorSnack(
            context: context,
            errorMessage: 'Failed to exit guest: ${failure.message}',
          );
        }
      },
    );
  }

  /// Deletes the invitation and invalidates any linked invite code.
  Future<bool> deleteInvitation(
      BuildContext context, String inviteId) async {
    // Invalidate code first (best-effort, no loader needed)
    await _repository.invalidateInviteCode(inviteId);
    final result = await _repository.deleteInvitation(inviteId);
    return result.fold(
      (_) => true,
      (failure) {
        if (context.mounted) {
          showErrorSnack(
            context: context,
            errorMessage: 'Could not delete invitation: ${failure.message}',
          );
        }
        return false;
      },
    );
  }
}
