import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:filter_housing_management_app/src/common/model/payment_transaction.dart';
import 'package:fpdart/fpdart.dart';

import '../../../common/model/failure.dart';
import '../../../common/providers.dart';
import '../../../utils/utils.dart' as reader;

final paymentRepositoryProvider =
    Provider<PaymentRepository>((ref) => PaymentRepository(ref.read));

/// Repository for resident-side payment operations (placeholder system).
///
/// Handles confirming dues payments. Currently a placeholder
/// that directly writes to Firestore — will be replaced with Paystack
/// integration later.
class PaymentRepository {
  PaymentRepository(this._reader);

  final reader.Reader _reader;

  FirebaseFirestore get _db => _reader(Dependency.database);

  String get _eId => _reader(userProvider).user.value!.estateId;

  String? get _currentUserId {
    final userState = _reader(userProvider);
    return userState.user.value?.uid;
  }

  // CollectionReference<Map<String, dynamic>> get _paymentCollection =>
  //     _db.collection(FP.residentPayments(_eId));

  CollectionReference<Map<String, dynamic>> get _transactionCollection =>
      _db.collection(FP.paymentTransactions(_eId));

//   /// Confirms periodic dues payment (placeholder).
//   ///
//   /// Advances the billing cycle and marks the resident as active.
//   /// When [includesOneTimeBill] is true, also sets `one_time_bill_paid: true`.
//   Future<Either<void, Failure>> confirmDuesPayment({
//     required int amount,
//     required int frequencyMonths,
//     bool includesOneTimeBill = false,
//   }) async {
//     try {
//       final userId = _currentUserId;
//       if (userId == null) {
//         return Right(Failure(message: 'User not logged in'));
//       }

//       final doc = await _paymentCollection.doc(userId).get();
//       if (!doc.exists || doc.data() == null) {
//         return Right(Failure(message: 'Payment status not found'));
//       }

//       final status = ResidentPaymentStatus.fromMap(doc.data()!);
//       final now = DateTime.now();

//       // Calculate new cycle dates
//       final newCycleStart = status.nextDueDate;
//       final newNextDue = DateTime(
//         newCycleStart.year,
//         newCycleStart.month + frequencyMonths,
//         newCycleStart.day,
//       );

//       final updateData = <String, dynamic>{
//         'status': PaymentStatusType.active.name,
//         'current_cycle_start_date': newCycleStart,
//         'next_due_date': newNextDue,
//         'last_payment_date': now,
//         'last_payment_amount': amount,
//         'last_transaction_ref': 'PLACEHOLDER_${now.millisecondsSinceEpoch}',
//         'grace_end_date': null,
//         'prorata_credit_remaining': 0,
//         'prorata_credit_applied': true,
//       };

//       // Mark one-time bill as paid if applicable
//       if (includesOneTimeBill) {
//         updateData['one_time_bill_paid'] = true;
//       }

//       await _paymentCollection.doc(userId).update(updateData);

//       // Create transaction record
//       final transactionRef = _transactionCollection.doc();
//       final transaction = PaymentTransaction(
//         id: transactionRef.id,
//         residentId: userId,
//         residentName: 'Resident', // In a real app, fetch name or pass it in
//         estateId: status.estateId,
//         amount: amount,
//         type: PaymentTransactionType.dues,
//         description: includesOneTimeBill
//             ? 'Payment for $frequencyMonths months + One-Time Bill'
//             : 'Payment for $frequencyMonths months',
//         periodDescription: '$frequencyMonths Months',
//         paymentDate: now,
//         paymentMethod: 'Manual/Cash', // Placeholder
//         reference: 'REF_${now.millisecondsSinceEpoch}',
//         status: PaymentTransactionStatus.success,
//       );

//       await transactionRef.set(transaction.toMap());

//       return const Left(null);
//     } on FirebaseException catch (e) {
//       return Right(
//           Failure(message: e.message ?? 'Failed to confirm dues payment'));
//     } catch (e) {
//       return Right(Failure(message: 'Failed to confirm dues payment: $e'));
//     }
//   }

//   /// Confirms payment for a specific bill (optional or one-time).
//   ///
//   /// Updates the bill document to mark the current user as having paid.
//   Future<Either<void, Failure>> confirmBillPayment(String billId,
//       {required int amount}) async {
//     try {
//       final userId = _currentUserId;
//       if (userId == null) {
//         return Right(Failure(message: 'User not logged in'));
//       }

//       // Fetch bill document first
//       final billDoc = await _db.collection(FP.oneTimeBills(_eId)).doc(billId).get();
//       final billData = billDoc.data();

//       if (billData == null) {
//         return Right(Failure(message: 'Bill not found'));
//       }

//       // Build the updated paid list from the existing one
//       final existingPaidBy = List<String>.from(
//         (billData['paid_by_resident_ids'] as List<dynamic>?) ?? [],
//       );

//       if (existingPaidBy.contains(userId)) {
//         return const Left(null); // Already paid
//       }

//       existingPaidBy.add(userId);

//       // Update using the correct field name (list, not nested map)
//       await _db.collection(FP.oneTimeBills(_eId)).doc(billId).update({
//         'paid_by_resident_ids': existingPaidBy,
//       });

//       // Create transaction record
//       final transactionRef = _transactionCollection.doc();
//       final transaction = PaymentTransaction(
//         id: transactionRef.id,
//         residentId: userId,
//         residentName: 'Resident',
//         estateId: billData['estate_id'] ?? '',
//         amount: amount,
//         type: PaymentTransactionType.oneTimeBill,
//         description: billData['title'] ?? 'One-Time Bill',
//         periodDescription: 'One-Time',
//         paymentDate: DateTime.now(),
//         paymentMethod: 'Manual/Cash',
//         reference: 'BIL_${DateTime.now().millisecondsSinceEpoch}',
//         status: PaymentTransactionStatus.success,
//       );
//       await transactionRef.set(transaction.toMap());

//       return const Left(null);
//     } catch (e) {
//       return Right(Failure(message: 'Failed to confirm bill payment: $e'));
//     }
//   }

  /// Fetches payment history for the current resident.
  Future<Either<List<PaymentTransaction>, Failure>> fetchPaymentHistory({
    int limit = 20,
    DocumentSnapshot? lastDoc,
  }) async {
    try {
      final userId = _currentUserId;
      if (userId == null) {
        return Right(Failure(message: 'User not logged in'));
      }

      var query = _transactionCollection
          .where('resident_id', isEqualTo: userId)
          .orderBy('payment_date', descending: true)
          .limit(limit);

      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc);
      } else {
        // PROBE QUERY:
        try {
          final probeQuery = _transactionCollection
              .where('resident_id', isEqualTo: userId)
              .limit(1);
          final probeSnapshot = await probeQuery.get();
          if (probeSnapshot.docs.isEmpty) {
            return const Left([]);
          }
        } catch (_) {}
      }

      final snapshot = await query.get();
      final transactions = snapshot.docs.map((doc) {
        return PaymentTransaction.fromMap(doc.data(), doc.id);
      }).toList();

      return Left(transactions);
    } catch (e) {
      return Right(Failure(message: 'Failed to fetch payment history: $e'));
    }
  }
}
