import 'package:filter_housing_management_app/src/common/model/payment_transaction.dart';
import 'package:filter_housing_management_app/src/modules/payments/repository/payment_repository.dart';
import 'package:filter_housing_management_app/src/modules/payments/repository/paystack_repository.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/payment_webview_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/payments_paused_dialog.dart';
import 'package:filter_housing_management_app/src/common/services/notifications/local_notification_service.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ── Providers ──────────────────────────────────────────────────────────────────

final paymentControllerProvider =
    ChangeNotifierProvider<PaymentController>((ref) => PaymentController(ref));

final paymentHistoryProvider =
    FutureProvider.autoDispose<List<PaymentTransaction>>((ref) async {
  final controller = ref.watch(paymentControllerProvider.notifier);
  return controller.fetchHistory();
});

// ── Controller ─────────────────────────────────────────────────────────────────

/// Controller for resident-side payment operations.
///
/// All real payments (dues, rent, bills) route through the Paystack WebView.
class PaymentController extends ChangeNotifier {
  PaymentController(this._ref);

  final Ref _ref;

  bool    _isLoading            = false;
  String? _error;
  String? _lastPaymentReference;

  /// ✅ Captures the exact moment the payment completed (not when UI renders).
  /// Passed into PaymentReceiptSheet so the timestamp is always accurate.
  DateTime? _lastPaymentCompletedAt;

  bool      get isLoading             => _isLoading;
  String?   get error                 => _error;
  String?   get lastPaymentReference  => _lastPaymentReference;
  DateTime? get lastPaymentCompletedAt => _lastPaymentCompletedAt;

  PaymentRepository   get _repository        => _ref.read(paymentRepositoryProvider);
  PaystackRepository  get _paystackRepository => _ref.read(paystackRepositoryProvider);

  // ── Generic Paystack payment launcher ─────────────────────────────────────

  Future<bool> _launchPaystackPayment({
    required BuildContext context,
    required int amount,
    required PaystackPaymentType type,
    String? description,
    String? billId,
    int? monthsPaid,
    bool? includesOneTimeBill,
  }) async {
    final estate = _ref.read(estateProvider).estate.valueOrNull;
    if (estate != null && !estate.isBankActive) {
      await showPaymentsPausedDialog(context);
      _error = 'Online payments are temporarily paused for this estate.';
      notifyListeners();
      return false;
    }

    final initResult = await _paystackRepository.initalizePayment(
      amount: amount,
      type: type,
      description: description,
      billId: billId,
      monthsPaid: monthsPaid,
      includesOneTimeBill: includesOneTimeBill,
    );

    return initResult.fold(
      // Success — launch WebView
      (init) async {
        try {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PaymentWebViewScreen(
                authorizationUrl: init.authorizationUrl,
                reference: init.reference,
                amount: amount,
              ),
            ),
          );

          if (result == true) {
            // ✅ Capture timestamp immediately — before any awaits or state changes.
            _lastPaymentCompletedAt = DateTime.now();
            _lastPaymentReference   = init.reference;
            notifyListeners();

            LocalNotificationService.instance.showLocalNotification(
              title: 'Payment Successful',
              body:
                  'Your payment of ₦$amount has been received. Your account will be updated shortly.',
            );
            return true;
          } else {
            _error = 'Payment was not completed.';
            notifyListeners();
            return false;
          }
        } on PlatformException catch (e) {
          _error = e.message ?? 'Payment failed';
          notifyListeners();
          return false;
        } catch (e) {
          _error = 'Payment failed: $e';
          notifyListeners();
          return false;
        }
      },
      // Failure — Cloud Function call failed
      (failure) async {
        _error = failure.message;
        notifyListeners();
        return false;
      },
    );
  }

  // ── Public payment methods ─────────────────────────────────────────────────

  /// Pays estate dues via Paystack.
  Future<bool> payDues({
    required BuildContext context,
    required int amount,
    required int frequencyMonths,
    bool includesOneTimeBill = false,
  }) async {
    _isLoading = true;
    _error     = null;
    notifyListeners();

    final description = includesOneTimeBill
        ? 'Dues ($frequencyMonths months) + One-Time Bill'
        : 'Dues ($frequencyMonths months)';

    final success = await _launchPaystackPayment(
      context: context,
      amount: amount,
      type: PaystackPaymentType.dues,
      description: description,
      monthsPaid: frequencyMonths,
      includesOneTimeBill: includesOneTimeBill,
    );

    _isLoading = false;
    notifyListeners();
    return success;
  }

  /// Pays a one-time / optional bill via Paystack.
  Future<bool> payBill(
    String billId, {
    required BuildContext context,
    required int amount,
    String? billTitle,
  }) async {
    _isLoading = true;
    _error     = null;
    notifyListeners();

    final success = await _launchPaystackPayment(
      context: context,
      amount: amount,
      type: PaystackPaymentType.bill,
      description: billTitle ?? 'Bill Payment',
      billId: billId,
    );

    _isLoading = false;
    notifyListeners();
    return success;
  }

  /// Pays rent via Paystack.
  Future<bool> payRent({
    required BuildContext context,
    required int amount,
    required int frequencyMonths,
  }) async {
    _isLoading = true;
    _error     = null;
    notifyListeners();

    final success = await _launchPaystackPayment(
      context: context,
      amount: amount,
      type: PaystackPaymentType.rent,
      description: 'Rent ($frequencyMonths months)',
      monthsPaid: frequencyMonths,
    );

    _isLoading = false;
    notifyListeners();
    return success;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Fetches payment history.
  Future<List<PaymentTransaction>> fetchHistory() async {
    final result = await _repository.fetchPaymentHistory();
    return result.fold(
      (transactions) => transactions,
      (failure) => throw Exception(failure.message),
    );
  }
}