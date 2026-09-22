import 'package:cloud_functions/cloud_functions.dart';
import 'package:filter_housing_management_app/src/common/model/failure.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../utils/utils.dart' as reader;

final paystackRepositoryProvider =
    Provider<PaystackRepository>((ref) => PaystackRepository(ref.read));

/// Result of a successful payment initialization — passed to the Paystack SDK.
class PaystackInitResult {
  final String accessCode;
  final String reference;
  final String authorizationUrl;

  const PaystackInitResult({
    required this.accessCode,
    required this.reference,
    required this.authorizationUrl,
  });
}

/// Payment type — used in metadata so the webhook can update the correct
/// Firestore document.
enum PaystackPaymentType {
  dues,
  rent,
  bill,
}

/// Repository that handles all Paystack interactions from the Flutter client.
///
/// The actual Paystack API calls happen in Cloud Functions — this class only
/// calls those functions and returns the results the SDK needs.
class PaystackRepository {
  PaystackRepository(this._reader);

  final reader.Reader _reader;

  String get _eId => _reader(userProvider).user.value!.estateId;

  String? get _currentUserId {
    final userState = _reader(userProvider);
    return userState.user.value?.uid;
  }

  /// Calls the `initializeEstatePayment` Cloud Function to get an `access_code`
  /// that the Paystack SDK uses to launch the payment sheet.
  ///
  /// [amount]  — Amount in **naira** (the function converts to kobo).
  /// [type]    — Payment type for webhook routing.
  /// [description] — Human-readable label for this payment.
  Future<Either<PaystackInitResult, Failure>> initalizePayment({
    required int amount,
    required PaystackPaymentType type,
    String? description,
    String? billId,
    int? monthsPaid,
    bool? includesOneTimeBill,
  }) async {
    try {
      final authUser = FirebaseAuth.instance.currentUser;
      if (authUser == null) {
        return Right(Failure(message: 'User not logged in'));
      }
      final residentId = authUser.uid;
      await authUser.getIdToken(true);
      
      final userState = _reader(userProvider);
      final estateUser = userState.user.value;
      
      final callable =
          FirebaseFunctions.instance.httpsCallable('initializeEstatePayment');

      final result = await callable.call<Map<dynamic, dynamic>>({
        'estateId': _eId,
        'residentId': residentId,
        'amount': amount,
        'paymentType': type.name,
        'description': description ?? _defaultDescription(type),
        'residentName': estateUser?.name ?? 'Resident',
        'residentAddress': estateUser?.houseNumber ?? '',
        if (billId != null) 'billId': billId,
        if (monthsPaid != null) 'monthsPaid': monthsPaid,
        if (includesOneTimeBill != null) 'includesOneTimeBill': includesOneTimeBill,
      });

      final data = result.data;

      return Left(PaystackInitResult(
        accessCode: data['access_code'] as String,
        reference: data['reference'] as String,
        authorizationUrl: data['authorization_url'] as String,
      ));
    } on FirebaseFunctionsException catch (e) {
      return Right(Failure(
        message: e.message ?? 'Payment initialization failed',
      ));
    } catch (e) {
      return Right(Failure(message: 'Payment initialization failed: $e'));
    }
  }

  String _defaultDescription(PaystackPaymentType type) {
    switch (type) {
      case PaystackPaymentType.dues:
        return 'Estate Dues Payment';
      case PaystackPaymentType.rent:
        return 'Rent Payment';
      case PaystackPaymentType.bill:
        return 'Bill Payment';
    }
  }
}
