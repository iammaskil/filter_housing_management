import 'package:filter_housing_management_app/src/common/model/payment_transaction.dart';
import 'package:filter_housing_management_app/src/modules/payments/repository/payment_repository.dart';
import 'package:filter_housing_management_app/src/modules/payments/repository/rent_repository.dart';
import 'package:filter_housing_management_app/src/modules/push_notifications/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final paymentControllerProvider =
    ChangeNotifierProvider<PaymentController>((ref) => PaymentController(ref));

final paymentHistoryProvider =
    FutureProvider.autoDispose<List<PaymentTransaction>>((ref) async {
  final controller = ref.watch(paymentControllerProvider.notifier);
  return controller.fetchHistory();
});

/// Controller for resident-side payment operations (placeholder).
///
/// Provides `payDues()` which interacts with the placeholder PaymentRepository.
class PaymentController extends ChangeNotifier {
  PaymentController(this._ref);

  final Ref _ref;

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  PaymentRepository get _repository => _ref.read(paymentRepositoryProvider);
  RentRepository get _rentRepository => _ref.read(rentRepositoryProvider);

  /// Confirms periodic dues payment.
  ///
  /// When [includesOneTimeBill] is true, the repository will also set
  /// `one_time_bill_paid: true` on the resident's payment status.
  Future<bool> payDues({
    required int amount,
    required int frequencyMonths,
    bool includesOneTimeBill = false,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await _repository.confirmDuesPayment(
      amount: amount,
      frequencyMonths: frequencyMonths,
      includesOneTimeBill: includesOneTimeBill,
    );

    _isLoading = false;

    return result.fold(
      (_) {
        // Show local notification for successful dues payment
        NotificationService.showLocalNotification(
          title: 'Payment Successful',
          body: 'Your dues payment of ₦$amount has been confirmed.',
        );
        notifyListeners();
        return true;
      },
      (failure) {
        _error = failure.message;
        notifyListeners();
        return false;
      },
    );
  }

  /// Confirms payment for a specific bill.
  Future<bool> payBill(String billId, {required int amount}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await _repository.confirmBillPayment(billId, amount: amount);

    _isLoading = false;

    return result.fold(
      (_) {
        // Show local notification for successful bill payment
        NotificationService.showLocalNotification(
          title: 'Bill Payment Successful',
          body: 'Your bill payment has been confirmed.',
        );
        notifyListeners();
        return true;
      },
      (failure) {
        _error = failure.message;
        notifyListeners();
        return false;
      },
    );
  }

  /// Confirms rent payment for the current billing cycle.
  Future<bool> payRent({
    required int amount,
    required int frequencyMonths,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await _rentRepository.confirmRentPayment(
      amount: amount,
      frequencyMonths: frequencyMonths,
    );

    _isLoading = false;

    return result.fold(
      (_) {
        NotificationService.showLocalNotification(
          title: 'Rent Payment Successful',
          body: 'Your rent payment of ₦$amount has been confirmed.',
        );
        notifyListeners();
        return true;
      },
      (failure) {
        _error = failure.message;
        notifyListeners();
        return false;
      },
    );
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Fetches payment history.
  ///
  /// Returns a list of transactions or throws an exception on failure.
  /// Using FutureProvider to manage state in the UI.
  Future<List<PaymentTransaction>> fetchHistory() async {
    final result = await _repository.fetchPaymentHistory();
    return result.fold(
      (transactions) => transactions,
      (failure) => throw Exception(failure.message),
    );
  }
}
