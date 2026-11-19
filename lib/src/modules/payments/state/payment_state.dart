import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/housing_plan.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/common/model/resident_billing_doc.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/repository/bill_repository.dart';
import 'package:filter_housing_management_app/src/modules/payments/repository/payment_status_repository.dart';
import 'package:filter_housing_management_app/src/modules/payments/repository/rent_repository.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/providers.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';

/// Streams the current resident's assigned [HousingPlan] (if any).
///
/// Used by dues/rent detail screens to display billing amounts, frequency,
/// and grace period from the plan instead of the legacy EstatePaymentConfig.
final myHousingPlanProvider = StreamProvider<HousingPlan?>((ref) {
  final user = ref.watch(userProvider).user.value;
  final planOwner = user?.principalResidentId == null
      ? user
      : ref.watch(principalUserProvider).valueOrNull;
  final planId = planOwner?.housingPlanId;
  final estateId = user?.estateId;

  if (planId == null || estateId == null) return Stream.value(null);

  final db = ref.read(Dependency.database);
  return db
      .collection(FP.housingPlans(estateId))
      .doc(planId)
      .snapshots()
      .map((snapshot) {
    if (!snapshot.exists || snapshot.data() == null) return null;
    try {
      return HousingPlan.fromMap(snapshot.data()!);
    } catch (_) {
      return null;
    }
  });
});


/// Provides the current resident's payment status.
final myPaymentStatusProvider = StreamProvider<ResidentBillingDoc?>((ref) {
  final user = ref.watch(userProvider).user.value;
  if (user == null) return Stream.value(null);
  final repo = ref.watch(paymentStatusRepositoryProvider);
  return repo.watchMyPaymentStatus();
});

/// Provides the effective payment status (my own, or principal's if I am a member).
final effectivePaymentStatusProvider =
    StreamProvider<ResidentBillingDoc?>((ref) {
  final user = ref.watch(userProvider).user.value;
  if (user == null) return Stream.value(null);

  if (user.isMember && user.principalResidentId != null) {
    // ignore: deprecated_member_use
    return ref.watch(principalPaymentStatusProvider.stream);
  }

  // ignore: deprecated_member_use
  return ref.watch(myPaymentStatusProvider.stream);
});

/// Provides the current resident's rent config (null if not a tenant).
final myRentConfigProvider = StreamProvider<ResidentBillingDoc?>((ref) {
  final user = ref.watch(userProvider).user.value;
  if (user == null) return Stream.value(null);
  final repo = ref.watch(rentRepositoryProvider);
  return repo.watchMyRentConfig();
});

/// Provides the principal's rent config (for sub-tenants/members inheriting rent status).
final principalRentConfigProvider = StreamProvider<ResidentBillingDoc?>((ref) {
  final userState = ref.watch(userProvider);
  final user = userState.user.value;
  final principalId = user?.principalResidentId;

  if (principalId == null) return Stream.value(null);

  final db = ref.read(Dependency.database);
  return db
      .collection(FP.residentBilling(user!.estateId))
      .doc('${principalId}_rent')
      .snapshots()
      .map((snapshot) {
    if (!snapshot.exists || snapshot.data() == null) return null;
    return ResidentBillingDoc.fromMap(snapshot.data()!);
  });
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
      .collection(FP.paymentConfig(estateId))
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
final myBillsProvider = StreamProvider<List<OneTimeBill>>((ref) async* {
  final repo = ref.watch(billRepositoryProvider);
  final userState = ref.watch(userProvider);
  final user = userState.user.value;
  final isMember = user?.occupancyType == OccupancyType.member;

  DateTime? principalCreationTime;
  if (isMember) {
    final principalJoinDate =
        await ref.watch(userProvider.notifier).getPrincipalCreationTime();
    principalCreationTime = principalJoinDate;
  }

  yield* repo.watchMyBills(
    isMember: isMember,
    principalCreationTime: principalCreationTime,
  );
});

/// Provides only optional bills for the current resident.
final myOptionalBillsProvider = Provider<AsyncValue<List<OneTimeBill>>>((ref) {
  final billsAsync = ref.watch(myBillsProvider);
  // [MY UNIT FEATURE COMMENTED OUT] — was: ref.watch(unitUserStreamProvider)
  final userState = ref.watch(userProvider);
  final user = userState.user.value;
  final userId = user?.uid;

  return billsAsync.whenData((bills) {
    // limit to optional only first
    final optionalBills = bills.where((b) => b.isOptional).toList();

    if (userId == null) return optionalBills;

    // Members never see bills — they inherit the principal's restriction status
    if (user?.isMember == true) return <OneTimeBill>[];

    // Use Firebase Auth creation time as the most reliable join date
    final currentUser = FirebaseAuth.instance.currentUser;
    DateTime? joinDate;

    // [MY UNIT FEATURE COMMENTED OUT] — sub-tenant branch removed
    // if (user != null && user.principalResidentId != null) {
    //   joinDate = user.unitJoinDate;
    // } else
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

      // 3. Hide if created before user joined (except if specifically targeted at this resident)
      if (joinDate != null && bill.createdAt.isBefore(joinDate)) {
        if (!(bill.targetType == BillTargetType.specific &&
            bill.targetResidentIds.contains(userId))) {
          return false;
        }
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
  // Use dueDate if set, otherwise createdAt — matches backend (eligibility.js) logic
  final baseDate = bill.dueDate ?? bill.createdAt;
  final restrictionDate = baseDate.add(Duration(days: graceDays));

  // Use !isBefore (>=) so 0-grace-day bills restrict immediately
  if (!now.isBefore(restrictionDate)) {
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

  return statusAsync.when(
    data: (status) {
      if (status == null) return null;

      // Check explicit restriction (admin override)
      if (status.status == PaymentStatusType.restricted) {
        return PaymentStatusType.restricted;
      }

      final now = DateTime.now();

      // If past due date, compute grace window from plan (now reliable since
      // userProvider reads estate-scoped users with housing_plan_id).
      if (status.nextDueDate != null && now.isAfter(status.nextDueDate!)) {
        final plan = ref.watch(myHousingPlanProvider).asData?.value;
        final graceDays = status.gracePeriodDays > 0
            ? status.gracePeriodDays
            : (plan?.hasDues == true ? plan!.duesGracePeriodDays : 7);

        final graceEnds = status.nextDueDate!.add(Duration(days: graceDays));
        if (now.isAfter(graceEnds)) {
          return PaymentStatusType.restricted;
        }

        return PaymentStatusType.grace;
      }

      return status.status;
    },
    loading: () => null,
    error: (_, __) => null,
  );
});

/// Provides the rent-only status (ignores optional bills and dues).
///
/// The Rent card should use this so that other grace periods don't bleed into
/// the rent status display.
final rentOnlyStatusProvider = Provider<PaymentStatusType?>((ref) {
  final rentConfigAsync = ref.watch(myRentConfigProvider);

  return rentConfigAsync.when(
    data: (config) {
      if (config == null) return null;

      // Check explicit restriction
      if (config.status == PaymentStatusType.restricted) {
        return PaymentStatusType.restricted;
      }

      final now = DateTime.now();

      // If past due date, compute grace window
      if (config.nextRentDueDate != null && now.isAfter(config.nextRentDueDate!)) {
        final graceEnds =
            config.nextRentDueDate!.add(Duration(days: config.gracePeriodDays));
        if (now.isAfter(graceEnds)) {
          return PaymentStatusType.restricted;
        }

        return PaymentStatusType.grace;
      }

      return config.status;
    },
    loading: () => null,
    error: (_, __) => null,
  );
});

/// Provides whether the current resident is restricted.
final isPaymentRestrictedProvider = Provider<bool>((ref) {
  final statusType = ref.watch(paymentStatusTypeProvider);
  return statusType == PaymentStatusType.restricted ||
      statusType == PaymentStatusType.suspended;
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
  final billsAsync = ref.watch(myBillsProvider);
  final userState = ref.watch(userProvider);
  final userId = userState.user.value?.uid;

  if (userId == null) return null;

  final now = DateTime.now();
  DateTime? closest;

  // 1. Check dues grace end date
  final status = statusAsync.asData?.value;
  if (status != null && status.nextDueDate != null && now.isAfter(status.nextDueDate!)) {
    final plan = ref.watch(myHousingPlanProvider).asData?.value;
    final graceDays = status.gracePeriodDays > 0
        ? status.gracePeriodDays
        : (plan?.hasDues == true ? plan!.duesGracePeriodDays : 7);
    final duesGraceEnd = status.nextDueDate!.add(Duration(days: graceDays));
    if (now.isBefore(duesGraceEnd)) {
      closest = duesGraceEnd;
    }
  }

  // 2. Check optional bills grace end dates
  if (billsAsync.hasValue) {
    final user = userState.user.value;
    final isMember = user?.principalResidentId != null;
    final principalId = user?.principalResidentId;

    for (final bill in billsAsync.value!) {
      if (bill.isExpired) continue;
      if (!bill.canCauseRestriction) continue;

      // For members, check if the principal has paid; for others, check the user
      final checkId = isMember ? (principalId ?? userId) : userId;
      if (bill.isPaidByResident(checkId)) continue;

      final graceDays = bill.gracePeriodDays ?? 0;
      // Use dueDate if set, otherwise createdAt — matches backend (eligibility.js) logic
      final baseDate = bill.dueDate ?? bill.createdAt;
      final billGraceEnd = baseDate.add(Duration(days: graceDays));

      if (now.isBefore(billGraceEnd)) {
        // This bill is in grace — pick the closest (soonest) end date
        if (closest == null || billGraceEnd.isBefore(closest)) {
          closest = billGraceEnd;
        }
      }
    }
  }

  // 3. Check rent grace end date
  final rentConfigAsync = ref.watch(myRentConfigProvider);
  final rentConfig = rentConfigAsync.asData?.value;
  if (rentConfig != null && rentConfig.nextRentDueDate != null && now.isAfter(rentConfig.nextRentDueDate!)) {
    final rentGraceEnd = rentConfig.nextRentDueDate!
        .add(Duration(days: rentConfig.gracePeriodDays));
    if (now.isBefore(rentGraceEnd)) {
      if (closest == null || rentGraceEnd.isBefore(closest)) {
        closest = rentGraceEnd;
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
/// **Unit status cascade**: If the current resident is a sub-tenant (has a
/// `principalResidentId`), their status is inherited from the principal.
/// This ensures all unit members share the principal's payment standing.
///
/// Also checks rent status for tenants — overdue rent restricts just like
/// overdue dues.
final paymentStatusTypeProvider = Provider<PaymentStatusType?>((ref) {
  // Check for Pilot Mode first (always active, no billing)
  final estateValue = ref.watch(estateProvider).estate.valueOrNull;
  if (estateValue?.pilotSettings?.isEnabled == true) {
    return PaymentStatusType.active;
  }

  // Determine if this estate uses automated payments.
  final isAutomatedPayments = estateValue?.isAutomatedPayments ?? true;

  final userAsync = ref.watch(unitUserStreamProvider);
  final user = userAsync.value ?? ref.watch(userProvider).user.value;
  if (user != null && user.principalResidentId != null) {
    if (user.isRestrictedByPrincipal) {
      return PaymentStatusType.restricted;
    }
    final principalStatus = ref.watch(principalPaymentStatusProvider);

    // Manual estate: bypass all time-based logic. Read the raw status from
    // the principal's ResidentPaymentStatus doc. If the doc is missing, the
    // principal is restricted by default (default-deny policy).
    if (!isAutomatedPayments) {
      return principalStatus.when(
        data: (status) {
          final s = status?.status ?? PaymentStatusType.restricted;
          // In manual mode, "suspended" (Pending Plan) is invalid.
          // Fallback to restricted until a manager explicitly activates them.
          if (s == PaymentStatusType.suspended) return PaymentStatusType.restricted;
          return s;
        },
        loading: () => null,
        error: (_, __) => null,
      );
    }

    final principalUserAsync = ref.watch(principalUserProvider);
    if (principalUserAsync.isLoading) return null;
    if (principalUserAsync.hasError) return null;
    final principalUser = principalUserAsync.valueOrNull;
    if (principalUser == null) return PaymentStatusType.restricted;

    final rentConfigAsync = ref.watch(principalRentConfigProvider);
    final billsAsync = ref.watch(myBillsProvider);
    final duesStatus = principalStatus.when(
      data: (status) {
        final hasNoPlan = principalUser.housingPlanId == null ||
            principalUser.housingPlanId!.trim().isEmpty;
        if (hasNoPlan || status?.status == PaymentStatusType.suspended) {
          return PaymentStatusType.suspended;
        }

        if (status == null) return PaymentStatusType.restricted;

        // Dynamically compute principal dues status (same as principal path).
        // The raw status.status is only updated when dues are paid, not when
        // optional bills are paid, so we must recheck time-based logic.
        if (status.status == PaymentStatusType.restricted) {
          return PaymentStatusType.restricted;
        }

        final now = DateTime.now();
        if (status.nextDueDate != null && now.isAfter(status.nextDueDate!)) {
          final plan = ref.watch(myHousingPlanProvider).asData?.value;
          final graceDays = status.gracePeriodDays > 0
              ? status.gracePeriodDays
              : (plan?.hasDues == true ? plan!.duesGracePeriodDays : 7);

          final graceEnds = status.nextDueDate!.add(Duration(days: graceDays));
          if (now.isAfter(graceEnds)) {
            return PaymentStatusType.restricted;
          }
          return PaymentStatusType.grace;
        }

        return status.status;
      },
      loading: () => null,
      error: (_, __) => null,
    );
    if (duesStatus == null) return null;

    // Hierarchy: Restricted > Grace > Active
    // Collect worst status across all sources — no early returns
    bool hasRestricted = duesStatus == PaymentStatusType.restricted;
    bool hasGrace = duesStatus == PaymentStatusType.grace;
    final now = DateTime.now();

    // 1. Check principal's rent status
    final rentConfig = rentConfigAsync.asData?.value;
    if (rentConfig != null) {
      if (rentConfig.status == PaymentStatusType.restricted) {
        hasRestricted = true;
      } else if (rentConfig.nextRentDueDate != null && now.isAfter(rentConfig.nextRentDueDate!)) {
        final rentGraceEnd = rentConfig.nextRentDueDate!
            .add(Duration(days: rentConfig.gracePeriodDays));
        if (now.isAfter(rentGraceEnd)) {
          // Grace ended — restrict immediately (no status-field guard)
          hasRestricted = true;
        } else {
          hasGrace = true;
        }
      }
    }

    // 2. Check bills — members inherit principal's bill restrictions.
    //    myBillsProvider for members includes both member-targeted AND
    //    principal-targeted bills, so we check all of them here.
    if (billsAsync.hasValue) {
      final bills = billsAsync.value!;
      final principalId = user.principalResidentId!;
      for (final bill in bills) {
        if (bill.isExpired) continue;
        if (!bill.canCauseRestriction) continue;

        // Check if the principal has paid (members inherit principal's status)
        if (bill.isPaidByResident(principalId)) continue;

        final graceDays = bill.gracePeriodDays ?? 0;
        // Use dueDate if set, otherwise createdAt — matches backend (eligibility.js) logic
        final baseDate = bill.dueDate ?? bill.createdAt;
        final restrictionDate = baseDate.add(Duration(days: graceDays));
        // Use !isBefore (>=) so 0-grace-day bills restrict immediately
        if (!now.isBefore(restrictionDate)) {
          hasRestricted = true;
        } else {
          hasGrace = true;
        }
      }
    }

    // 3. Return worst status: Restricted > Suspended > Grace > Active
    if (hasRestricted) return PaymentStatusType.restricted;
    if (duesStatus == PaymentStatusType.suspended) {
      return PaymentStatusType.suspended;
    }
    if (hasGrace) return PaymentStatusType.grace;
    return PaymentStatusType.active;
  }

  final statusAsync = ref.watch(myPaymentStatusProvider);
  final userState = ref.watch(userProvider);
  final userId = userState.user.value?.uid;

  if (userId == null) return null;

  // Manual estate: bypass all time-based logic. Read the raw status from the
  // resident's ResidentPaymentStatus doc. If the doc is missing, the resident
  // is restricted by default until a manager explicitly enables access.
  if (!isAutomatedPayments) {
    return statusAsync.when(
      data: (status) {
        final s = status?.status ?? PaymentStatusType.restricted;
        // In manual mode, "suspended" (Pending Plan) is invalid.
        // Fallback to restricted until a manager explicitly activates them.
        if (s == PaymentStatusType.suspended) return PaymentStatusType.restricted;
        return s;
      },
      loading: () => null,
      error: (_, __) => null,
    );
  }

  final billsAsync = ref.watch(myBillsProvider);
  final rentConfigAsync = ref.watch(myRentConfigProvider);

  return statusAsync.when(
    data: (status) {
      final user = userState.user.value;
      final hasNoPlan = user != null &&
          (user.housingPlanId == null || user.housingPlanId!.trim().isEmpty);
      if (hasNoPlan || status?.status == PaymentStatusType.suspended) {
        return PaymentStatusType.suspended;
      }

      // Fix: a missing payment-status doc (e.g. newly-created resident or the
      // original infinite-spinner bug) now defaults to restricted rather than
      // returning null and showing a perpetual loading indicator.
      if (status == null) return PaymentStatusType.restricted;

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
            // Use dueDate if set, otherwise createdAt — matches backend (eligibility.js) logic
            final baseDate = bill.dueDate ?? bill.createdAt;
            final restrictionDate = baseDate.add(Duration(days: graceDays));

            // Use !isBefore (>=) so 0-grace-day bills restrict immediately
            if (!now.isBefore(restrictionDate)) {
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

        if (rentConfig.nextRentDueDate != null && now.isAfter(rentConfig.nextRentDueDate!)) {
          final rentGraceEnd = rentConfig.nextRentDueDate!
              .add(Duration(days: rentConfig.gracePeriodDays));

          if (now.isAfter(rentGraceEnd)) {
            // Grace ended — restrict immediately (same as dues, no status-field guard)
            return PaymentStatusType.restricted;
          } else {
            hasGrace = true;
          }
        }
      }

      // 3. Check time-based logic for Dues
      if (status.nextDueDate != null && now.isAfter(status.nextDueDate!)) {
        final plan = ref.watch(myHousingPlanProvider).asData?.value;
        final graceDays = status.gracePeriodDays > 0
            ? status.gracePeriodDays
            : (plan?.hasDues == true ? plan!.duesGracePeriodDays : 7);

        final graceEnds = status.nextDueDate!.add(Duration(days: graceDays));
        if (now.isAfter(graceEnds)) {
          return PaymentStatusType.restricted;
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
