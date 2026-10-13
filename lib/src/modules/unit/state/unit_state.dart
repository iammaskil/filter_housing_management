// ══════════════════════════════════════════════════════════════════════════════
// MY UNIT FEATURE — COMMENTED OUT
// To re-enable, uncomment everything below this banner.
// ══════════════════════════════════════════════════════════════════════════════

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/resident_billing_doc.dart';
import 'package:filter_housing_management_app/src/common/model/unit_invite.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/unit/repository/unit_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Streams the current user's document for real-time reactivity to unit changes.
final unitUserStreamProvider = StreamProvider<EstateUser?>((ref) {
  final user = ref.watch(userProvider).user.value;
  if (user == null) return Stream.value(null);

  return FirebaseFirestore.instance
      .collection(FP.users(user.estateId))
      .doc(user.uid)
      .snapshots()
      .map((snapshot) {
    if (!snapshot.exists || snapshot.data() == null) return null;
    return EstateUser.fromMap(snapshot.data()!);
  });
});

/// Whether the current user is a sub-tenant (member of someone else's unit).
final isMemberProvider = Provider<bool>((ref) {
  final userAsync = ref.watch(unitUserStreamProvider);
  return userAsync.value?.isInUnit ?? false;
});

/// Whether the current user is a principal (owns or rents a unit).
final isPrincipalProvider = Provider<bool>((ref) {
  final userAsync = ref.watch(unitUserStreamProvider);
  final user = userAsync.value;
  if (user == null) return false;
  return user.isOwner || user.isTenant || user.isPrincipal;
});

/// Whether the current user is a member-type resident (not owner/tenant).
final isMemberTypeProvider = Provider<bool>((ref) {
  final userAsync = ref.watch(unitUserStreamProvider);
  return userAsync.value?.isMember ?? false;
});

/// Streams the unit members for the current principal.
/// Returns empty list if the user is not a principal.
final unitMembersProvider = StreamProvider<List<EstateUser>>((ref) {
  final repo = ref.watch(unitRepositoryProvider);
  return repo.watchUnitMembers();
});

/// Streams residents linked to the current principal who haven't joined yet.
final suggestedMembersProvider = StreamProvider<List<EstateUser>>((ref) {
  final repo = ref.watch(unitRepositoryProvider);
  return repo.watchSuggestedMembers();
});

/// Streams pending invites received by the current user.
final pendingInvitesProvider = StreamProvider<List<UnitInvite>>((ref) {
  final repo = ref.watch(unitRepositoryProvider);
  return repo.watchMyPendingInvites();
});

/// Streams pending invites sent by the current user (as principal).
final sentInvitesProvider = StreamProvider<List<UnitInvite>>((ref) {
  final repo = ref.watch(unitRepositoryProvider);
  return repo.watchMySentInvites();
});

/// Streams the principal's payment status (for sub-tenants to cascade status).
///
/// If the current user is not a sub-tenant, this returns null.
final principalPaymentStatusProvider =
    StreamProvider<ResidentBillingDoc?>((ref) {
  final user =
      ref.watch(unitUserStreamProvider).value ?? ref.watch(userProvider).user.value;
  if (user == null || user.principalResidentId == null) {
    return Stream.value(null);
  }

  return FirebaseFirestore.instance
      .collection(FP.residentBilling(user.estateId))
      .doc('${user.principalResidentId}_dues')
      .snapshots()
      .map((snapshot) {
    if (!snapshot.exists || snapshot.data() == null) return null;
    return ResidentBillingDoc.fromMap(snapshot.data()!);
  });
});

/// Provides the principal's EstateUser record (for sub-tenants).
final principalUserProvider = StreamProvider<EstateUser?>((ref) {
  final user =
      ref.watch(unitUserStreamProvider).value ?? ref.watch(userProvider).user.value;
  if (user == null || user.principalResidentId == null) {
    return Stream.value(null);
  }

  return FirebaseFirestore.instance
      .collection(FP.users(user.estateId))
      .doc(user.principalResidentId)
      .snapshots()
      .map((snapshot) {
    if (!snapshot.exists || snapshot.data() == null) return null;
    return EstateUser.fromMap(snapshot.data()!);
  });
});
