import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/providers.dart';
import '../../../utils/utils.dart' as reader;

final paymentStatusRepositoryProvider = Provider<PaymentStatusRepository>(
    (ref) => PaymentStatusRepository(ref.read));

/// Repository for residents to check their own payment status.
///
/// This is a read-only view of the resident's payment status for the
/// housing management app (resident side).
class PaymentStatusRepository {
  PaymentStatusRepository(this._reader);

  final reader.Reader _reader;

  FirebaseFirestore get _db => _reader(Dependency.database);

  String get _eId => _reader(userProvider).user.value!.estateId;

  /// Gets the current user's ID from the user provider
  String? get _currentUserId {
    final userState = _reader(userProvider);
    return userState.user.value?.uid;
  }

  /// Collection reference for resident payment statuses
  CollectionReference<Map<String, dynamic>> get _paymentCollection =>
      _db.collection(FP.residentPayments(_eId));

  /// Fetches the current resident's payment status.
  Future<ResidentPaymentStatus?> getMyPaymentStatus() async {
    try {
      final userId = _currentUserId;
      if (userId == null) return null;

      final doc = await _paymentCollection.doc(userId).get();
      if (!doc.exists || doc.data() == null) {
        return null;
      }
      return ResidentPaymentStatus.fromMap(doc.data()!);
    } catch (e) {
      print('Error fetching payment status: $e');
      return null;
    }
  }

  /// Streams the current resident's payment status for real-time updates.
  Stream<ResidentPaymentStatus?> watchMyPaymentStatus() {
    final userId = _currentUserId;
    if (userId == null) {
      return Stream.value(null);
    }

    return _paymentCollection.doc(userId).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }
      return ResidentPaymentStatus.fromMap(snapshot.data()!);
    });
  }

  /// Checks if the current resident has any payment restrictions.
  Future<bool> hasPaymentRestriction() async {
    final status = await getMyPaymentStatus();
    if (status == null) return false;
    return status.status == PaymentStatusType.restricted;
  }

  /// Checks if the current resident is in grace period.
  Future<bool> isInGracePeriod() async {
    final status = await getMyPaymentStatus();
    if (status == null) return false;
    return status.status == PaymentStatusType.grace;
  }

  /// Gets the number of days until the grace period enAppColors.
  /// Returns null if not in grace period.
  Future<int?> getDaysUntilRestriction() async {
    final status = await getMyPaymentStatus();
    if (status == null || status.graceEndDate == null) return null;
    if (status.status != PaymentStatusType.grace) return null;

    final now = DateTime.now();
    final difference = status.graceEndDate!.difference(now).inDays;
    return difference > 0 ? difference : 0;
  }
}

