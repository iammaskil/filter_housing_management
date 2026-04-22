import 'package:filter_housing_management_app/src/common/model/access_card_request.dart';
import 'package:filter_housing_management_app/src/common/model/card_inventory.dart';
import 'package:filter_housing_management_app/src/common/model/dependent.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/repository/access_cards_repository.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final dependentsProvider = StreamProvider<List<Dependent>>((ref) {
  final user = ref.watch(userProvider).user.value;
  if (user == null) return Stream.value([]);
  final repo = ref.watch(accessCardsRepositoryProvider);
  return repo.watchMyDependents();
});

final cardRequestsProvider = StreamProvider<List<AccessCardRequest>>((ref) {
  final user = ref.watch(userProvider).user.value;
  if (user == null) return Stream.value([]);
  final repo = ref.watch(accessCardsRepositoryProvider);
  return repo.watchMyCardRequests();
});

/// Streams member-initiated card requests pending approval (for principal's view).
final memberPendingRequestsProvider =
    StreamProvider<List<AccessCardRequest>>((ref) {
  final user = ref.watch(userProvider).user.value;
  if (user == null) return Stream.value([]);
  final repo = ref.watch(accessCardsRepositoryProvider);
  return repo.watchMemberPendingRequests();
});

/// Streams all card requests for the current member (member-initiated and principal-created).
/// Includes blacklisted and blocked cards so members can see all their carAppColors.
final myCardRequestStatusProvider =
    StreamProvider<List<AccessCardRequest>>((ref) {
  final user = ref.watch(userProvider).user.value;
  if (user == null) return Stream.value([]);
  final repo = ref.watch(accessCardsRepositoryProvider);
  return repo.watchMyCardRequestStatus().map((requests) {
    // Filter to show only non-rejected requests (include blacklisted and blocked ones)
    return requests
        .where((r) =>
            r.status != CardRequestStatus.rejected &&
            r.status != CardRequestStatus.expired)
        .toList();
  });
});

/// Filters card requests that are awaiting payment (for the principal's pay-now UI).
final pendingPaymentRequestsProvider =
    Provider<AsyncValue<List<AccessCardRequest>>>((ref) {
  final allRequests = ref.watch(cardRequestsProvider);
  return allRequests.whenData((requests) => requests
      .where((r) =>
          r.status == CardRequestStatus.pendingPayment && !r.isBlacklisted)
      .toList());
});

/// Filters card requests that have been paid but not yet issued.
final paidRequestsProvider =
    Provider<AsyncValue<List<AccessCardRequest>>>((ref) {
  final allRequests = ref.watch(cardRequestsProvider);
  return allRequests.whenData((requests) => requests
      .where((r) => r.status == CardRequestStatus.paid && !r.isBlacklisted)
      .toList());
});

/// Filters card requests that have been issued.
final issuedRequestsProvider =
    Provider<AsyncValue<List<AccessCardRequest>>>((ref) {
  final allRequests = ref.watch(cardRequestsProvider);
  return allRequests.whenData((requests) => requests
      .where((r) => r.status == CardRequestStatus.issued && !r.isBlacklisted)
      .toList());
});

/// Provides the card request for a specific target (dependent or member).
/// Returns the most relevant active request (not rejected).
final cardRequestForTargetProvider =
    Provider.family<AccessCardRequest?, String>((ref, targetId) {
  final allRequests = ref.watch(cardRequestsProvider);
  return allRequests.whenOrNull(
    data: (requests) {
      final matching = requests
          .where((r) =>
              r.targetId == targetId &&
              r.status != CardRequestStatus.rejected &&
              r.status != CardRequestStatus.expired &&
              !r.isBlacklisted)
          .toList();
      if (matching.isEmpty) return null;
      // Prefer issued > paid > pendingPayment > pendingApproval
      const priority = {
        CardRequestStatus.issued: 4,
        CardRequestStatus.paid: 3,
        CardRequestStatus.pendingPayment: 2,
        CardRequestStatus.pendingApproval: 1,
      };
      matching.sort((a, b) =>
          (priority[b.status] ?? 0).compareTo(priority[a.status] ?? 0));
      return matching.first;
    },
  );
});

/// Provides all card requests for a specific target (dependent or member).
/// Returns active requests, sorted by creation date (newest first).
final allCardRequestsForTargetProvider =
    Provider.family<List<AccessCardRequest>, String>((ref, targetId) {
  final allRequests = ref.watch(cardRequestsProvider);
  return allRequests.when(
    data: (requests) {
      final matching = requests
          .where((r) =>
              r.targetId == targetId &&
              r.status != CardRequestStatus.rejected &&
              r.status != CardRequestStatus.expired &&
              !r.isBlacklisted)
          .toList();
      matching.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return matching;
    },
    loading: () => [],
    error: (_, __) => [],
  );
});

// ── Card Inventory ──────────────────────────────────────────────────────────

/// Streams the card inventory for the current user's estate.
/// Provides null when the estate has no inventory system configured.
final cardInventoryProvider = StreamProvider<CardInventory?>((ref) {
  final user = ref.watch(userProvider).user.value;
  if (user == null) return Stream.value(null);
  final repo = ref.watch(accessCardsRepositoryProvider);
  return repo.watchCardInventory(user.estateId);
});

/// Streams the current resident's waitlist entry (null if not on the list).
final myWaitlistEntryProvider = StreamProvider<CardWaitlistEntry?>((ref) {
  final repo = ref.watch(accessCardsRepositoryProvider);
  return repo.watchMyWaitlistEntry();
});

/// Streams all of the principal's own card requests (for the carousel).
final principalCardsProvider =
    Provider<AsyncValue<List<AccessCardRequest>>>((ref) {
  final allRequests = ref.watch(cardRequestsProvider);
  return allRequests.whenData((requests) {
    final matching = requests
        .where((r) =>
            r.targetType == 'principal' &&
            r.status != CardRequestStatus.rejected &&
            r.status != CardRequestStatus.expired &&
            !r.isBlacklisted)
        .toList();
    matching.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return matching;
  });
});

/// Filters card requests that have been blacklisted.
final blacklistedCardsProvider =
    Provider<AsyncValue<List<AccessCardRequest>>>((ref) {
  final allRequests = ref.watch(cardRequestsProvider);
  return allRequests
      .whenData((requests) => requests.where((r) => r.isBlacklisted).toList());
});

/// Streams the current resident's 1-based position in the waitlist.
/// Returns null when the resident is not on the waitlist.
final waitlistPositionProvider = StreamProvider<int?>((ref) {
  final repo = ref.watch(accessCardsRepositoryProvider);
  return repo.watchWaitlistPosition();
});

