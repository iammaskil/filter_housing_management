// ══════════════════════════════════════════════════════════════════════════════
// MY UNIT FEATURE — COMMENTED OUT
// To re-enable, uncomment everything below this banner.
// ══════════════════════════════════════════════════════════════════════════════

import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/unit/repository/unit_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/widgets/loading_widget.dart';
import '../../../utils/utils.dart';
import '../../../utils/app_snackbar.dart';

final unitControllerProvider =
    ChangeNotifierProvider<UnitController>((ref) => UnitController(ref));

/// Controller for unit/community operations on the resident side.
///
/// Wraps the UnitRepository with loading state, error handling,
/// and toast notifications.
class UnitController extends ChangeNotifier {
  UnitController(this._ref);

  final Ref _ref;

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  UnitRepository get _repository => _ref.read(unitRepositoryProvider);

  /// Accepts a resident directly into the current user's unit.
  /// Replaces the old sendInvite flow.
  Future<bool> acceptAssignedMember(String residentId, BuildContext context) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    LoadingWidget.show(context, message: 'Accepting member...');

    try {
      await _repository.acceptAssignedMember(residentId);
      await _ref.read(userProvider.notifier).getUser();
      _isLoading = false;
      notifyListeners();
      if (context.mounted) LoadingWidget.hide(context);
      showSuccessSnack(context: context, message: 'Member accepted successfully');
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      if (context.mounted) LoadingWidget.hide(context);
      showErrorSnack(context: context, errorMessage: 'Failed to accept member: $e');
      return false;
    }
  }

  /// Accepts a pending unit invite.
  Future<bool> acceptInvite(String inviteId, BuildContext context) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.acceptInvite(inviteId);
      _ref.read(userProvider.notifier).getUser();
      _isLoading = false;
      notifyListeners();
      showSuccessSnack(context: context, message: 'You have joined the unit');
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      showErrorSnack(context: context, errorMessage: 'Failed to accept invite: $e');
      return false;
    }
  }

  /// Declines a pending unit invite.
  Future<bool> declineInvite(String inviteId, BuildContext context) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.declineInvite(inviteId);
      _ref.read(userProvider.notifier).getUser();
      _isLoading = false;
      notifyListeners();
      showSuccessSnack(context: context, message: 'Invite declined');
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      showErrorSnack(context: context, errorMessage: 'Failed to decline invite: $e');
      return false;
    }
  }

  /// Cancels a pending invite (principal cancels their own sent invite).
  Future<bool> cancelInvite(String inviteId, BuildContext context) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.cancelInvite(inviteId);
      _isLoading = false;
      notifyListeners();
      showSuccessSnack(context: context, message: 'Invite cancelled');
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      showErrorSnack(context: context, errorMessage: 'Failed to cancel invite: $e');
      return false;
    }
  }

  /// Removes a sub-tenant from the principal's unit.
  Future<bool> removeMember(String residentId, BuildContext context) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    LoadingWidget.show(context, message: 'Removing member...');

    try {
      await _repository.removeMember(residentId);
      _ref.read(userProvider.notifier).getUser();
      _isLoading = false;
      notifyListeners();
      if (context.mounted) LoadingWidget.hide(context);
      showSuccessSnack(context: context, message: 'Member removed from unit');
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      if (context.mounted) LoadingWidget.hide(context);
      showErrorSnack(context: context, errorMessage: 'Failed to remove member: $e');
      return false;
    }
  }

  /// Sub-tenant leaves their unit voluntarily.
  Future<bool> leaveUnit(BuildContext context) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    LoadingWidget.show(context, message: 'Leaving unit...');

    try {
      await _repository.leaveUnit();
      _ref.read(userProvider.notifier).getUser();
      _isLoading = false;
      notifyListeners();
      if (context.mounted) LoadingWidget.hide(context);
      showSuccessSnack(context: context, message: 'You have left the unit');
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      if (context.mounted) LoadingWidget.hide(context);
      showErrorSnack(context: context, errorMessage: 'Failed to leave unit: $e');
      return false;
    }
  }

  /// Toggles restriction on a sub-tenant in the principal's unit.
  Future<bool> toggleMemberRestriction({
    required String residentId,
    required bool restricted,
    required BuildContext context,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.toggleMemberRestriction(
        residentId: residentId,
        restricted: restricted,
      );
      await _ref.read(userProvider.notifier).getUser();
      _isLoading = false;
      notifyListeners();
      showSuccessSnack(
        context: context,
        message: restricted ? 'Member restricted' : 'Member unrestricted',
      );
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      showErrorSnack(context: context, errorMessage: 'Failed to update restriction: $e');
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
