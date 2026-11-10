// ignore_for_file: avoid_print
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/payment_transaction.dart';
import 'package:filter_housing_management_app/src/common/model/resident_billing_doc.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/safe_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../common/model/failure.dart';
import '../../../common/providers.dart';
import '../../../utils/utils.dart' as reader;

final rentRepositoryProvider =
    Provider<RentRepository>((ref) => RentRepository(ref.read));

/// Repository for residents to check their own rent status and pay rent.
///
/// Rent configs live at: `resident_rent/{residentId}`
class RentRepository {
  RentRepository(this._reader);

  final reader.Reader _reader;

  FirebaseFirestore get _db => _reader(Dependency.database);

  String get _eId => _reader(userProvider).user.value!.estateId;

  /// Gets the current user's ID from the user provider
  String? get _currentUserId {
    final userState = _reader(userProvider);
    return userState.user.value?.uid;
  }

  /// Collection reference for rent configs
  CollectionReference<Map<String, dynamic>> get _rentCollection =>
      _db.collection(FP.residentBilling(_eId));

  CollectionReference<Map<String, dynamic>> get _transactionCollection =>
      _db.collection(FP.paymentTransactions(_eId));

  /// Streams the current resident's rent config (null if not a tenant).
  Stream<ResidentBillingDoc?> watchMyRentConfig() {
    final userId = _currentUserId;
    if (userId == null) {
      return Stream.value(null);
    }

    return _rentCollection.doc('${userId}_rent').snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) return null;
      return ResidentBillingDoc.fromMap(snapshot.data()!);
    });
  }

  /// Gets the current resident's rent config.
  Future<ResidentBillingDoc?> getMyRentConfig() async {
    try {
      final userId = _currentUserId;
      if (userId == null) return null;

      final doc = await _rentCollection.doc('${userId}_rent').get();
      if (!doc.exists || doc.data() == null) return null;
      return ResidentBillingDoc.fromMap(doc.data()!);
    } catch (e) {
      print('Error fetching rent config: $e');
      return null;
    }
  }

  /// Confirms rent payment (placeholder).
  ///
  /// Advances `next_rent_due_date` by the billing frequency, sets status
  /// to active, records last payment info, and creates a transaction record.
  Future<Either<void, Failure>> confirmRentPayment({
    required int amount,
    required int frequencyMonths,
  }) async {
    try {
      final userId = _currentUserId;
      if (userId == null) {
        return Right(Failure(message: 'User not logged in'));
      }

      final doc = await _rentCollection.doc('${userId}_rent').get();
      if (!doc.exists || doc.data() == null) {
        return Right(Failure(message: 'Rent config not found'));
      }

      final config = ResidentBillingDoc.fromMap(doc.data()!);
      final now = DateTime.now();

      // Calculate next due date by advancing from current due date
      final currentDue = config.nextRentDueDate!;
      final newNextDue = DateTime(
        currentDue.year,
        currentDue.month + frequencyMonths,
        currentDue.day,
      );

      // Create transaction record
      final transactionRef = _transactionCollection.doc();
      final transaction = PaymentTransaction(
        id: transactionRef.id,
        residentId: userId,
        residentName: 'Resident',
        estateId: config.estateId,
        amount: amount,
        type: PaymentTransactionType.rent,
        description: 'Rent payment',
        periodDescription: '${config.billingFrequency.name} rent',
        paymentDate: now,
        paymentMethod: 'Manual/Cash',
        reference: 'RENT_${now.millisecondsSinceEpoch}',
        status: PaymentTransactionStatus.success,
      );

      await SafeFirestore.write(_db, (tx) async {
        tx.update(_rentCollection.doc('${userId}_rent'), {
          'status': 'active',
          'next_rent_due_date': newNextDue,
          'last_payment_date': now,
          'last_payment_amount': amount,
          'last_paid_rate': config.rentAmount,
          'last_transaction_ref': 'RENT_${now.millisecondsSinceEpoch}',
          'updated_at': now,
          'prorata_credit_remaining': 0,
          'prorata_credit_applied': true,
        });

        tx.set(transactionRef, transaction.toMap());
      });

      return const Left(null);
    } on NetworkException catch (e) {
      return Right(Failure(message: e.message));
    } on FirebaseException catch (e) {
      return Right(
          Failure(message: e.message ?? 'Failed to confirm rent payment'));
    } catch (e) {
      return Right(Failure(message: 'Failed to confirm rent payment: $e'));
    }
  }
}
