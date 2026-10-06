import 'dart:io';

import 'package:filter_housing_management_app/src/common/model/access_card_request.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/repository/access_cards_repository.dart';
import 'package:filter_housing_management_app/src/modules/payments/repository/paystack_repository.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/payment_webview_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/payments_paused_dialog.dart';
import 'package:filter_housing_management_app/src/common/services/notifications/local_notification_service.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final accessCardsControllerProvider =
    ChangeNotifierProvider<AccessCardsController>(
        (ref) => AccessCardsController(ref));

class AccessCardsController extends ChangeNotifier {
  AccessCardsController(this._ref);

  final Ref _ref;

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  AccessCardsRepository get _repository =>
      _ref.read(accessCardsRepositoryProvider);

  String _cleanError(dynamic e) {
    String msg = e.toString();
    if (msg.startsWith('Exception: ')) {
      return msg.replaceFirst('Exception: ', '');
    }
    return msg;
  }

  Future<bool> addDependent({
    required String name,
    required String role,
    required File imageFile,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.addDependent(
          name: name, role: role, imageFile: imageFile);
      _isLoading = false;
      notifyListeners();
      showToastMessage('Dependent added successfully', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage('Failed to add dependent: $_error', true);
      return false;
    }
  }

  Future<bool> toggleDependentRestriction({
    required String dependentId,
    required bool restricted,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.toggleDependentRestriction(
          dependentId: dependentId, restricted: restricted);
      _isLoading = false;
      notifyListeners();
      showToastMessage(restricted ? 'Card blocked' : 'Card unblocked', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage('Failed to change status: $_error', true);
      return false;
    }
  }

  // ── Principal Self-Request ──

  /// Principal requests an access card for themselves.
  Future<bool> requestMyCard() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.requestMyCard();
      _isLoading = false;
      notifyListeners();
      showToastMessage(
          'Card requested! Please pay the card fee to proceed.', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage('Failed to request card: $_error', true);
      return false;
    }
  }

  /// Requests a card for a dependent or member (principal-initiated).
  Future<bool> requestAccessCard({
    required String targetId,
    required String targetName,
    required String targetType,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.requestAccessCard(
          targetId: targetId, targetName: targetName, targetType: targetType);
      _isLoading = false;
      notifyListeners();
      showToastMessage(
          'Card requested! Please pay the card fee to proceed.', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage('Failed to request card: $_error', true);
      return false;
    }
  }

  // ── Member Self-Request Flow ──

  /// Member requests an access card for themselves.
  Future<bool> memberRequestCard() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.memberRequestCard();
      _isLoading = false;
      notifyListeners();
      showToastMessage(
          'Card request sent to your principal for approval.', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage('Failed to request card: $_error', true);
      return false;
    }
  }

  /// Principal approves a member's card request.
  Future<bool> approveCardRequest(String requestId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.approveCardRequest(requestId);
      _isLoading = false;
      notifyListeners();
      showToastMessage(
          'Card request approved. A card fee bill has been generated.', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage('Failed to approve request: $_error', true);
      return false;
    }
  }

  /// Principal rejects a member's card request.
  Future<bool> rejectCardRequest(String requestId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.rejectCardRequest(requestId);
      _isLoading = false;
      notifyListeners();
      showToastMessage('Card request rejected.', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage('Failed to reject request: $_error', true);
      return false;
    }
  }

  // ── Cancel Request ──

  /// Cancels a pending-payment card request and returns the slot.
  Future<bool> cancelCardRequest(String requestId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.cancelCardRequest(requestId);
      _isLoading = false;
      notifyListeners();
      showToastMessage(
          'Card request cancelled. Your slot has been released.', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage('Failed to cancel request: $_error', true);
      return false;
    }
  }

  // ── Dependent Schedule ──

  /// Updates access schedule for a dependent.
  Future<bool> updateDependentSchedule({
    required String dependentId,
    required bool scheduleEnabled,
    required List<int> allowedDays,
    required String startTime,
    required String endTime,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.updateDependentSchedule(
        dependentId: dependentId,
        scheduleEnabled: scheduleEnabled,
        allowedDays: allowedDays,
        startTime: startTime,
        endTime: endTime,
      );
      _isLoading = false;
      notifyListeners();
      showToastMessage('Schedule updated successfully.', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage('Failed to update schedule: $_error', true);
      return false;
    }
  }

  // ── Paystack Payment Flow ──

  /// Pays the card fee bill via Paystack gateway.
  Future<CardPaymentResult> payForCard({
    required BuildContext context,
    required AccessCardRequest request,
    required int amount,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final estate = _ref.read(estateProvider).estate.valueOrNull;
      if (estate != null && !estate.isBankActive) {
        _isLoading = false;
        notifyListeners();
        await showPaymentsPausedDialog(context);
        return const CardPaymentResult(success: false);
      }

      if (request.billId == null) {
        throw Exception('No bill linked to this card request');
      }

      // Calculate time left to prevent payments exactly at expiration
      Duration? webViewTimeout;
      if (request.expiresAt != null) {
        final timeLeft = request.expiresAt!.difference(DateTime.now());
        if (timeLeft.inMinutes < 2) {
          _isLoading = false;
          notifyListeners();
          showToastMessage(
              'Your reservation is expiring too soon to complete a payment. Please request a new card.',
              true);
          return const CardPaymentResult(success: false);
        }

        final safeTime = timeLeft - const Duration(minutes: 1);
        final maxTime = const Duration(minutes: 30);
        webViewTimeout = safeTime < maxTime ? safeTime : maxTime;
      }

      final paystackRepo = _ref.read(paystackRepositoryProvider);
      final initResult = await paystackRepo.initalizePayment(
        amount: amount,
        type: PaystackPaymentType.bill,
        description: 'Access Card: ${request.targetName}',
        billId: request.billId,
      );

      final result = await initResult.fold(
        (init) async {
          final webviewResult = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (context) => PaymentWebViewScreen(
                authorizationUrl: init.authorizationUrl,
                reference: init.reference,
                amount: amount,
                timeoutDuration: webViewTimeout,
              ),
            ),
          );

          if (webviewResult == true) {
            // Update Firestore card request state & log transaction
            await _repository.payForCard(
              request.id,
              reference: init.reference,
              amount: amount,
            );
            LocalNotificationService.instance.showLocalNotification(
              title: 'Payment Successful',
              body:
                  'Your access card payment of ₦$amount has been received. Request sent to estate.',
            );
            return CardPaymentResult(
              success: true,
              reference: init.reference,
              amount: amount,
            );
          } else {
            _error = 'Payment was not completed.';
            return const CardPaymentResult(success: false);
          }
        },
        (failure) async {
          _error = failure.message;
          return const CardPaymentResult(success: false);
        },
      );

      _isLoading = false;
      notifyListeners();
      if (!result.success && _error != null) {
        showToastMessage('Payment failed: $_error', true);
      }
      return result;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage('Payment failed: $_error', true);
      return const CardPaymentResult(success: false);
    }
  }

  /// Deletes a card request (issued or any status).
  Future<bool> deleteCardRequest(String requestId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.deleteCardRequest(requestId);
      _isLoading = false;
      notifyListeners();
      showToastMessage('Card removed successfully', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage('Failed to remove card: $_error', true);
      return false;
    }
  }

  /// Deletes a dependent and their associated card requests.
  Future<bool> deleteDependent(String dependentId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.deleteDependent(dependentId);
      _isLoading = false;
      notifyListeners();
      showToastMessage('Dependent removed successfully', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage('Failed to remove dependent: $_error', true);
      return false;
    }
  }

  /// Toggles the block status of an access card directly.
  Future<bool> toggleCardBlock({
    required String requestId,
    required bool block,
    required String role,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.toggleCardBlock(
        requestId: requestId,
        block: block,
        role: role,
      );
      _isLoading = false;
      notifyListeners();
      if (block) {
        showToastMessage('Card blocked', false);
      } else {
        showToastMessage('Card unblocked', false);
      }
      return true;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage(_error ?? "Error", true);
      return false;
    }
  }

  /// Blacklists an access card permanently.
  Future<bool> blacklistCard(String requestId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.blacklistCard(requestId);
      _isLoading = false;
      notifyListeners();
      showToastMessage('Card has been permanently blacklisted.', false);
      return true;
    } catch (e) {
      _isLoading = false;
      _error = _cleanError(e);
      notifyListeners();
      showToastMessage('Failed to blacklist card: $_error', true);
      return false;
    }
  }
}

class CardPaymentResult {
  final bool success;
  final String? reference;
  final int amount;

  const CardPaymentResult({
    required this.success,
    this.reference,
    this.amount = 0,
  });
}
