// ══════════════════════════════════════════════════════════════════════════════
// MY UNIT FEATURE — COMMENTED OUT
// To re-enable, uncomment everything below this banner.
// ══════════════════════════════════════════════════════════════════════════════

import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/unit/repository/unit_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../utils/utils.dart';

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
  Future<bool> acceptAssignedMember(String residentId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.acceptAssignedMember(residentId);
      _isLoading = false;
      notifyListeners();
      showToastMessage('Member accepted successfully', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      showToastMessage('Failed to accept member: $e', true);
      return false;
    }
  }

  /// Accepts a pending unit invite.
  Future<bool> acceptInvite(String inviteId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.acceptInvite(inviteId);
      _ref.read(userProvider.notifier).getUser();
      _isLoading = false;
      notifyListeners();
      showToastMessage('You have joined the unit', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      showToastMessage('Failed to accept invite: $e', true);
      return false;
    }
  }

  /// Declines a pending unit invite.
  Future<bool> declineInvite(String inviteId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.declineInvite(inviteId);
      _ref.read(userProvider.notifier).getUser();
      _isLoading = false;
      notifyListeners();
      showToastMessage('Invite declined', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      showToastMessage('Failed to decline invite: $e', true);
      return false;
    }
  }

  /// Cancels a pending invite (principal cancels their own sent invite).
  Future<bool> cancelInvite(String inviteId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.cancelInvite(inviteId);
      _isLoading = false;
      notifyListeners();
      showToastMessage('Invite cancelled', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      showToastMessage('Failed to cancel invite: $e', true);
      return false;
    }
  }

  /// Removes a sub-tenant from the principal's unit.
  Future<bool> removeMember(String residentId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.removeMember(residentId);
      _ref.read(userProvider.notifier).getUser();
      _isLoading = false;
      notifyListeners();
      showToastMessage('Member removed from unit', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      showToastMessage('Failed to remove member: $e', true);
      return false;
    }
  }

  /// Sub-tenant leaves their unit voluntarily.
  Future<bool> leaveUnit() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.leaveUnit();
      _ref.read(userProvider.notifier).getUser();
      _isLoading = false;
      notifyListeners();
      showToastMessage('You have left the unit', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      showToastMessage('Failed to leave unit: $e', true);
      return false;
    }
  }

  /// Toggles restriction on a sub-tenant in the principal's unit.
  Future<bool> toggleMemberRestriction({
    required String residentId,
    required bool restricted,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.toggleMemberRestriction(
        residentId: residentId,
        restricted: restricted,
      );
      _isLoading = false;
      notifyListeners();
      showToastMessage(
        restricted ? 'Member restricted' : 'Member unrestricted',
        false,
      );
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      showToastMessage('Failed to update restriction: $e', true);
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
