// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:filter_housing_management_app/src/common/model/invite.dart';

enum InvitationLoadingState { idle, loading }

class InvitationState {
  final AsyncValue<Invite> invitation;
  final InvitationLoadingState invitationLoadingState;
  InvitationState({
    required this.invitation,
    required this.invitationLoadingState,
  });
}
