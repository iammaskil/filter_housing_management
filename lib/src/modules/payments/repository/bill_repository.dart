import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/providers.dart';
import '../../../utils/utils.dart' as reader;

final billRepositoryProvider =
    Provider<BillRepository>((ref) => BillRepository(ref.read));

/// Repository for residents to view bills applicable to them.
class BillRepository {
  BillRepository(this._reader);

  final reader.Reader _reader;

  FirebaseFirestore get _db => _reader(Dependency.database);

  String get _eId => _reader(userProvider).user.value!.estateId;

  String? get _currentEstateId {
    final userState = _reader(userProvider);
    return userState.user.value?.estateId;
  }

  String? get _currentUserId {
    final userState = _reader(userProvider);
    return userState.user.value?.uid;
  }

  CollectionReference<Map<String, dynamic>> get _billsCollection =>
      _db.collection(FP.oneTimeBills(_eId));

  /// Streams all bills applicable to the current resident, use principal creation time for members
  Stream<List<OneTimeBill>> watchMyBills(
      {bool isMember = false, DateTime? principalCreationTime}) {
    final estateId = _currentEstateId;
    final userId = _currentUserId;

    if (isMember) {
      if (estateId == null || userId == null) {
        return Stream.value([]);
      }

      final userState = _reader(userProvider);
      final user = userState.user.value;
      final principalId = user?.principalResidentId;
      final street = user?.blockOrStreetName;

      return _billsCollection
          .where('estate_id', isEqualTo: estateId)
          .where('created_at',
              isGreaterThan:
                  principalCreationTime?.subtract(const Duration(minutes: 1)))
          .snapshots()
          .map((snapshot) {
        final allBills = snapshot.docs
            .map((doc) => OneTimeBill.fromMap(doc.data()))
            .toList();

        // Include bills that apply to the member OR the principal.
        // Members inherit the principal's restriction status, so we need
        // the principal's bills to be available for status computation.
        return allBills
            .where((bill) =>
                bill.isActive &&
                (bill.appliesToResident(
                        residentId: userId, streetName: street) ||
                    (principalId != null &&
                        bill.appliesToResident(
                            residentId: principalId, streetName: street))))
            .toList();
      });
    }

    if (estateId == null || userId == null) {
      return Stream.value([]);
    }
    final currentUserCreationTime =
        FirebaseAuth.instance.currentUser!.metadata.creationTime;
    return _billsCollection
        .where('estate_id', isEqualTo: estateId)
        .where('created_at',
            isGreaterThan:
                currentUserCreationTime?.subtract(const Duration(minutes: 1)))
        .snapshots()
        .map((snapshot) {
      final allBills =
          snapshot.docs.map((doc) => OneTimeBill.fromMap(doc.data())).toList();

      final userState = _reader(userProvider);
      final user = userState.user.value;
      final street = user?.blockOrStreetName;

      return allBills
          .where((bill) =>
              bill.appliesToResident(residentId: userId, streetName: street) &&
              bill.isActive)
          .toList();
    });
  }

  /// Streams only optional bills for the current resident.
  // Stream<List<OneTimeBill>> watchMyOptionalBills() {
  //   return watchMyBills()
  //       .map((bills) => bills.where((bill) => bill.isOptional).toList());
  // }

  /// Streams unpaid restricting bills for the current resident.
  // Stream<List<OneTimeBill>> watchMyUnpaidRestrictingBills() {
  //   final userId = _currentUserId;
  //   if (userId == null) {
  //     return Stream.value([]);
  //   }

  //   return watchMyBills().map((bills) => bills
  //       .where((bill) =>
  //           bill.canCauseRestriction && !bill.isPaidByResident(userId))
  //       .toList());
  // }

  /// Backward-compat alias
  // Stream<List<OneTimeBill>> watchMyMandatoryBills() => watchMyOneTimeBills();
  // Stream<List<OneTimeBill>> watchMyUnpaidMandatoryBills() =>
  //     watchMyUnpaidRestrictingBills();

  /// Gets simple list of bills for the current resident.
  // Future<List<OneTimeBill>> getMyBills() async {
  //   final estateId = _currentEstateId;
  //   final userId = _currentUserId;

  //   if (estateId == null || userId == null) {
  //     return [];
  //   }

  //   try {
  //     final snapshot =
  //         await _billsCollection.where('estate_id', isEqualTo: estateId).get();

  //     final allBills =
  //         snapshot.docs.map((doc) => OneTimeBill.fromMap(doc.data())).toList();

  //     final userState = _reader(userProvider);
  //     final user = userState.user.value;
  //     final street = user?.blockOrStreetName;

  //     return allBills
  //         .where((bill) =>
  //             bill.appliesToResident(residentId: userId, streetName: street) &&
  //             bill.isActive)
  //         .toList();
  //   } catch (e) {
  //     print('Error fetching bills: $e');
  //     return [];
  //   }
  // }
}
