import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/common/model/resident_rent_config.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/repository/bill_repository.dart';
import 'package:filter_housing_management_app/src/modules/payments/repository/payment_status_repository.dart';
import 'package:filter_housing_management_app/src/modules/payments/repository/rent_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../common/providers.dart';

/// Provides the current resident's payment status.
final myPaymentStatusProvider = StreamProvider<ResidentPaymentStatus?>((ref) {
  final repo = ref.watch(paymentStatusRepositoryProvider);
  return repo.watchMyPaymentStatus();
});

/// Provides the current resident's rent config (null if not a tenant).
final myRentConfigProvider = StreamProvider<ResidentRentConfig?>((ref) {
  final repo = ref.watch(rentRepositoryProvider);
  return repo.watchMyRentConfig();
});

/// Provides the estate's payment configuration (read-only for residents).
final estatePaymentConfigProvider = StreamProvider<EstatePaymentConfig?>((ref) {
  final userState = ref.watch(userProvider);
  final estateId = userState.user.value?.estateId;

  if (estateId == null) {
    return Stream.value(null);
  }

  final db = ref.read(Dependency.database);
  return db
      .collection('payment_config')
      .doc(estateId)
      .snapshots()
      .map((snapshot) {
    if (!snapshot.exists || snapshot.data() == null) {
      return null;
    }
    return EstatePaymentConfig.fromMap(snapshot.data()!);
  });
});

/// Provides all bills (optional) for the current resident.
/// Note: One-time bills (mandatory) are now part of periodic dues, so this provider mostly serves optional bills.
final myBillsProvider = StreamProvider<List<OneTimeBill>>((ref) {
  final repo = ref.watch(billRepositoryProvider);
  return repo.watchMyBills();
});

/// Provides only optional bills for the current resident.
final myOptionalBillsProvider = Provider<AsyncValue<List<OneTimeBill>>>((ref) {
  final billsAsync = ref.watch(myBillsProvider);
  final userState = ref.watch(userProvider);
  final userId = userState.user.value?.uid;

  return billsAsync.whenData((bills) {
    // limit to optional only first
    final optionalBills = bills.where((b) => b.isOptional).toList();

    if (userId == null) return optionalBills;

    // Use Firebase Auth creation time as the most reliable join date
    final currentUser = FirebaseAuth.instance.currentUser;
    DateTime? joinDate;

    if (currentUser?.metadata.creationTime != null) {
      // Safety margin of 1 minute to avoid race conditions during signup
      joinDate = currentUser!.metadata.creationTime!
          .subtract(const Duration(minutes: 1));
    } else {
      // Fallback to ResidentPaymentStatus createdAt if auth time unavailable
      final statusAsync = ref.watch(myPaymentStatusProvider);
      final status = statusAsync.asData?.value;
      if (status != null) {
        joinDate = status.createdAt.subtract(const Duration(minutes: 1));
      }
    }

    return optionalBills.where((bill) {
      // 1. Hide if expired
      if (bill.isExpired) return false;

      // 2. Hide if paid
      if (bill.isPaidByResident(userId)) return false;

      // 3. Hide if created before user joined
      if (joinDate != null && bill.createdAt.isBefore(joinDate)) {
        return false;
      }

      return true;
    }).toList();
  });
});

/// Computes the individual status for a single bill, given the current user ID.
///
/// Returns:
/// - `active` if paid, expired, or no restriction applies
/// - `grace` if unpaid, can restrict, but still within grace period
/// - `restricted` if unpaid, can restrict, and grace period has passed
PaymentStatusType computeBillStatus(OneTimeBill bill, String userId) {
  if (bill.isPaidByResident(userId)) return PaymentStatusType.active;
  if (bill.isExpired) return PaymentStatusType.active;
  if (!bill.canCauseRestriction) return PaymentStatusType.active;

  final now = DateTime.now();
  final graceDays = bill.gracePeriodDays ?? 0;
  final restrictionDate = bill.createdAt.add(Duration(days: graceDays));

  if (now.isAfter(restrictionDate)) {
    return PaymentStatusType.restricted;
  }
  return PaymentStatusType.grace;
}

/// Provides the dues-only status (ignores optional bills).
///
/// The Periodic Dues card should use this so that optional bill grace periods
/// don't bleed into the dues status display.
final duesOnlyStatusProvider = Provider<PaymentStatusType?>((ref) {
  final statusAsync = ref.watch(myPaymentStatusProvider);
  final configAsync = ref.watch(estatePaymentConfigProvider);

  return statusAsync.when(
    data: (status) {
      if (status == null) return null;

      // Check explicit restriction (admin override)
      if (status.status == PaymentStatusType.restricted) {
        return PaymentStatusType.restricted;
      }

      final now = DateTime.now();

      // If past due date...
      if (now.isAfter(status.nextDueDate)) {
        final config = configAsync.asData?.value;

        if (config != null) {
          final graceEnds =
              status.nextDueDate.add(Duration(days: config.gracePeriodDays));
          if (now.isAfter(graceEnds)) {
            return PaymentStatusType.restricted;
          }
        } else {
          if (status.graceEndDate != null &&
              now.isAfter(status.graceEndDate!)) {
            return PaymentStatusType.restricted;
          }
        }

        return PaymentStatusType.grace;
      }

      return status.status;
    },
    loading: () => null,
    error: (_, __) => null,
  );
});

/// Provides whether the current resident is restricted.
final isPaymentRestrictedProvider = Provider<bool>((ref) {
  final statusType = ref.watch(paymentStatusTypeProvider);
  return statusType == PaymentStatusType.restricted;
});

/// Provides whether the current resident is in grace period.
final isInGracePeriodProvider = Provider<bool>((ref) {
  final statusType = ref.watch(paymentStatusTypeProvider);
  return statusType == PaymentStatusType.grace;
});

/// Provides the closest grace end date across both periodic dues and optional bills.
///
/// Used by status cards to show "X days remaining" accurately, regardless of
/// whether the grace period comes from dues or an optional bill.
final closestGraceEndDateProvider = Provider<DateTime?>((ref) {
  final statusAsync = ref.watch(myPaymentStatusProvider);
  final configAsync = ref.watch(estatePaymentConfigProvider);
  final billsAsync = ref.watch(myBillsProvider);
  final userState = ref.watch(userProvider);
  final userId = userState.user.value?.uid;

  if (userId == null) return null;

  final now = DateTime.now();
  DateTime? closest;

  // 1. Check dues grace end date
  final status = statusAsync.asData?.value;
  if (status != null && now.isAfter(status.nextDueDate)) {
    final config = configAsync.asData?.value;
    if (config != null) {
      final duesGraceEnd =
          status.nextDueDate.add(Duration(days: config.gracePeriodDays));
      if (now.isBefore(duesGraceEnd)) {
        closest = duesGraceEnd;
      }
    } else if (status.graceEndDate != null &&
        now.isBefore(status.graceEndDate!)) {
      closest = status.graceEndDate;
    }
  }

  // 2. Check optional bills grace end dates
  if (billsAsync.hasValue) {
    for (final bill in billsAsync.value!) {
      if (bill.isExpired) continue;
      if (!bill.canCauseRestriction) continue;
      if (bill.isPaidByResident(userId)) continue;

      final graceDays = bill.gracePeriodDays ?? 0;
      final billGraceEnd = bill.createdAt.add(Duration(days: graceDays));

      if (now.isBefore(billGraceEnd)) {
        // This bill is in grace — pick the closest (soonest) end date
        if (closest == null || billGraceEnd.isBefore(closest)) {
          closest = billGraceEnd;
        }
      }
    }
  }

  return closest;
});

/// Provides the payment status type for the current resident.
///
/// This computes the status dynamically based on current time and estate config,
/// ensuring that residents are treated as 'grace' or 'restricted' as soon as
/// dates pass, even if the backend record hasn't been updated yet.
///
/// Also checks rent status for tenants — overdue rent restricts just like
/// overdue dues.
final paymentStatusTypeProvider = Provider<PaymentStatusType?>((ref) {
  final statusAsync = ref.watch(myPaymentStatusProvider);
  final configAsync = ref.watch(estatePaymentConfigProvider);
  final billsAsync = ref.watch(myBillsProvider);
  final rentConfigAsync = ref.watch(myRentConfigProvider);
  final userState = ref.watch(userProvider);
  final userId = userState.user.value?.uid;

  if (userId == null) return null;

  return statusAsync.when(
    data: (status) {
      if (status == null) return null;

      // 0. Check explicit restriction (admin override or initial state)
      if (status.status == PaymentStatusType.restricted) {
        return PaymentStatusType.restricted;
      }

      final now = DateTime.now();

      // Priority: Restricted > Grace > Active
      bool hasGrace = false;

      // 1. Check Optional Bills Restriction
      if (billsAsync.hasValue) {
        final bills = billsAsync.value!;
        for (final bill in bills) {
          if (bill.isExpired) continue;

          if (bill.canCauseRestriction && !bill.isPaidByResident(userId)) {
            final graceDays = bill.gracePeriodDays ?? 0;
            final restrictionDate =
                bill.createdAt.add(Duration(days: graceDays));

            if (now.isAfter(restrictionDate)) {
              return PaymentStatusType.restricted;
            } else {
              hasGrace = true;
            }
          }
        }
      }

      // 2. Check rent status (tenants only)
      final rentConfig = rentConfigAsync.asData?.value;
      if (rentConfig != null) {
        if (rentConfig.status == PaymentStatusType.restricted) {
          return PaymentStatusType.restricted;
        }

        if (now.isAfter(rentConfig.nextRentDueDate)) {
          final rentGraceEnd = rentConfig.nextRentDueDate
              .add(Duration(days: rentConfig.gracePeriodDays));

          if (now.isAfter(rentGraceEnd)) {
            // Only enforce restriction if the status isn't explicitly active
            // (e.g. user just paid, but dates are still syncing or they're technically in the new cycle but haven't paid next yet)
            if (rentConfig.status != PaymentStatusType.active) {
              return PaymentStatusType.restricted;
            }
          } else {
            hasGrace = true;
          }
        }
      }

      // 3. Check time-based logic for Dues
      if (now.isAfter(status.nextDueDate)) {
        final config = configAsync.asData?.value;

        if (config != null) {
          final graceEnds =
              status.nextDueDate.add(Duration(days: config.gracePeriodDays));
          if (now.isAfter(graceEnds)) {
            return PaymentStatusType.restricted;
          }
        } else {
          if (status.graceEndDate != null &&
              now.isAfter(status.graceEndDate!)) {
            return PaymentStatusType.restricted;
          }
        }

        return PaymentStatusType.grace;
      }

      // 4. Fallback: check if we had any grace from bills or rent
      if (hasGrace) {
        return PaymentStatusType.grace;
      }

      return status.status;
    },
    loading: () => null,
    error: (_, __) => null,
  );
});
