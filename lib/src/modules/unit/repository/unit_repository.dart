
// ignore_for_file: avoid_print
// ══════════════════════════════════════════════════════════════════════════════
// MY UNIT FEATURE — COMMENTED OUT
// To re-enable, uncomment everything below this banner.
// ══════════════════════════════════════════════════════════════════════════════

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/access_card_request.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/model/unit_invite.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/push_notifications/repository/push_notification_repository.dart';
import 'package:filter_housing_management_app/src/utils/safe_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rxdart/rxdart.dart';

import '../../../common/providers.dart';
import '../../../utils/utils.dart' as reader;

final unitRepositoryProvider =
    Provider<UnitRepository>((ref) => UnitRepository(ref.read));

/// Repository for unit/community operations on the resident side.
///
/// Handles sending/accepting/declining invites, joining/leaving units,
/// and querying unit membership data from Firestore.
class UnitRepository {
  UnitRepository(this._reader);

  final reader.Reader _reader;

  FirebaseFirestore get _db => _reader(Dependency.database);

  String get _eId => _reader(userProvider).user.value!.estateId;

  String? get _currentUserId {
    final userState = _reader(userProvider);
    return userState.user.value?.uid;
  }

  EstateUser? get _currentUser {
    final userState = _reader(userProvider);
    return userState.user.value;
  }

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _db.collection(FP.users(_eId));

  CollectionReference<Map<String, dynamic>> get _invitesCollection =>
      _db.collection(FP.unitInvites(_eId));

  CollectionReference<Map<String, dynamic>> get _billingCollection =>
      _db.collection(FP.residentBilling(_eId));

  CollectionReference<Map<String, dynamic>> get _notificationsCollection =>
      _db.collection(FP.notifications(_eId));

  // notification helper
  void createNotification({
    required String title,
    required String details,
    required String notificationId,
    required String targetUid,
    required NotificationType notificationType,
    required String estateId,
    WriteBatch? batch,
    Transaction? tx,
  }) {
    final notification = NotificationModel(
      id: 'unit_$notificationId',
      estateId: estateId,
      createdDate: DateTime.now(),
      usersViewed: [],
      notificationType: notificationType.name,
      title: title,
      details: details,
      targetUid: [targetUid],
      source: 'estate',
    );
    if (tx != null) {
      tx.set(
          _notificationsCollection.doc(notificationId), notification.toMap());
    } else if (batch != null) {
      batch.set(
          _notificationsCollection.doc(notificationId), notification.toMap());
    } else {
      _notificationsCollection.doc(notificationId).set(notification.toMap());
    }
  }

  // Send Onesignal push notification helper
  void sendPushNotification(
    String targetResidentId,
    EstateUser triggerUser,
    String notificationId,
    String title,
    String body,
  ) async {
    try {
      final pushRepo = _reader(pushNotificationRepositoryProvider);
      final allTokens = await pushRepo.getAllTokens();
      // Filter to UIDs with registered devices, pass UID (not FCM token)
      // OneSignal.login(uid) is called on-device so external_id == UID
      final targetUids = allTokens
          .where((token) => token.uid == targetResidentId)
          .map((token) => token.uid)
          .toSet()
          .toList();

      if (targetUids.isNotEmpty) {
        await pushRepo.sendOneSignalNotification(
          targetUids: targetUids,
          title: title,
          body: body,
          notificationId: notificationId,
          route: '/myUnit',
        );
      }
    } catch (e) {
      print('Error sending push notification for unit action: $e');
    }
  }

  // ── Invite Operations ──

  /// Accepts an admin-assigned member directly into the principal's unit.
  /// (Replaces the old 2-step invite flow)
  Future<void> acceptAssignedMember(String memberId) async {
    final principalId = _currentUserId;
    final principal = _currentUser;
    if (principalId == null || principal == null) {
      throw Exception('User not logged in');
    }

    // Guard: cannot accept yourself
    if (memberId == principalId) {
      throw Exception('You cannot add yourself to your unit');
    }

    // Guard: fetch the assigned member
    final memberDoc = await _usersCollection.doc(memberId).get();
    if (!memberDoc.exists) {
      throw Exception('Resident not found');
    }
    final memberData = memberDoc.data()!;

    // Guard: member must be assigned to this principal or be a member at the same address
    final isLinked = memberData['linked_principal_id'] == principalId;
    final isSameAddressMember = memberData['occupancy_type'] == 'member' &&
        memberData['address'] == principal.address &&
        principal.address.isNotEmpty;

    if (!isLinked && !isSameAddressMember) {
      throw Exception('This resident is not assigned to your unit');
    }

    if (memberData['principal_resident_id'] != null) {
      throw Exception('This resident is already fully in a unit');
    }

    final now = DateTime.now();

    // Fetch principal's payment status for due date migration
    final principalPaymentDoc =
        await _billingCollection.doc('${principalId}_dues').get();

    // 1. Prepare member's user record update
    final memberUpdate = <String, dynamic>{
      'principal_resident_id': principalId,
      'linked_principal_id': principalId,
      'unit_join_date': now,
      'unit_invite_status':
          'accepted', // legacy field for backward compatibility
    };

    // Store original due date before migration — only on FIRST join.
    final currentPaymentDoc =
        await _billingCollection.doc('${memberId}_dues').get();
    final existingOriginalDueDate = memberData['original_due_date'];

    if (currentPaymentDoc.exists) {
      final currentPaymentData = currentPaymentDoc.data()!;
      if (existingOriginalDueDate == null) {
        memberUpdate['original_due_date'] = currentPaymentData['next_due_date'];
      }
    }

    // Query member's cards before transaction
    final memberCardsQuery = await _db
        .collection(FP.cardRequests(_eId))
        .where('principal_resident_id', isEqualTo: principalId)
        .where('target_id', isEqualTo: memberId)
        .get();

    final notifId = 'unit_accepted_$memberId';

    await SafeFirestore.write(_db, (tx) async {
      // 1. Update billing if dues exist
      if (currentPaymentDoc.exists && principalPaymentDoc.exists) {
        final principalPaymentData = principalPaymentDoc.data()!;
        tx.update(_billingCollection.doc('${memberId}_dues'), {
          'next_due_date': principalPaymentData['next_due_date'],
          'current_cycle_start_date':
              principalPaymentData['current_cycle_start_date'],
        });
      }

      // 2. Update member user doc
      tx.update(_usersCollection.doc(memberId), memberUpdate);

      // 3. Add member to principal's unitMembers array
      tx.update(_usersCollection.doc(principalId), {
        'unit_members': FieldValue.arrayUnion([memberId]),
        'unit_size': FieldValue.increment(1),
      });

      // 4. Unblock any 'no_longer_in_unit' blocks on member's cards
      for (final cardDoc in memberCardsQuery.docs) {
        final cardData = cardDoc.data();
        final cardRequest = AccessCardRequest.fromMap(cardData);
        final updatedBlockReasons =
            Map<String, int>.from(cardRequest.blockReasons);
        updatedBlockReasons.remove('no_longer_in_unit');

        final shouldReactivate = updatedBlockReasons.isEmpty &&
            cardRequest.status == CardRequestStatus.issued &&
            !cardRequest.isBlacklisted;

        tx.update(cardDoc.reference, {
          'block_reasons': updatedBlockReasons,
          if (shouldReactivate) 'is_active': true,
        });
      }

      // 5. Create Notification for Member
      createNotification(
        notificationId: notifId,
        title: 'Unit Accepted',
        details: '${principal.name} has accepted you into their unit.',
        notificationType: NotificationType.resident,
        targetUid: memberId,
        estateId: principal.estateId,
        tx: tx,
      );
    });

    // 4. Send push notification to the member
    sendPushNotification(
      memberId,
      principal,
      notifId,
      'Unit Assignment Accepted',
      '${principal.name} has accepted you into their unit.',
    );
  }

  /// Accepts a unit invite. The current user becomes a sub-tenant in the
  /// principal's unit.
  ///
  /// This method:
  /// 1. Updates the invite status to 'accepted'
  /// 2. Sets principalResidentId and unitJoinDate on the sub-tenant
  /// 3. Adds the sub-tenant to the principal's unitMembers array
  /// 4. Migrates the sub-tenant's due date to the principal's due date
  Future<void> acceptInvite(String inviteId) async {
    final userId = _currentUserId;
    final user = _currentUser;
    if (userId == null || user == null) throw Exception('User not logged in');

    // Guard: cannot accept if already in a unit (race condition protection)
    if (user.isInUnit) {
      throw Exception('You are already a member of a unit');
    }

    // Guard: cannot accept if you are a principal with members
    if (user.isPrincipal) {
      throw Exception(
          'You are a unit principal. Remove all members before joining another unit.');
    }

    final inviteDoc = await _invitesCollection.doc(inviteId).get();
    if (!inviteDoc.exists) throw Exception('Invite not found');

    final invite = UnitInvite.fromMap(inviteDoc.data()!);
    if (invite.invitedResidentId != userId) {
      throw Exception('This invite is not for you');
    }
    if (!invite.isPending) {
      throw Exception('This invite has already been resolved');
    }

    final now = DateTime.now();
    final principalId = invite.principalResidentId;

    // Fetch principal's payment status for due date migration
    final principalPaymentDoc =
        await _billingCollection.doc('${principalId}_dues').get();

    // Prepare sub-tenant's user record
    final subTenantUpdate = <String, dynamic>{
      'principal_resident_id': principalId,
      'unit_join_date': now,
      'unit_invite_status': 'accepted',
    };

    final currentPaymentDoc =
        await _billingCollection.doc('${userId}_dues').get();
    final userDoc = await _usersCollection.doc(userId).get();
    final existingOriginalDueDate = userDoc.data()?['original_due_date'];

    if (currentPaymentDoc.exists) {
      final currentPaymentData = currentPaymentDoc.data()!;
      if (existingOriginalDueDate == null) {
        subTenantUpdate['original_due_date'] =
            currentPaymentData['next_due_date'];
      }
    }

    final notifId = 'unit_invite_accepted_$inviteId';

    await SafeFirestore.write(_db, (tx) async {
      // 1. Update invite status
      tx.update(_invitesCollection.doc(inviteId), {
        'status': 'accepted',
        'resolved_at': now,
      });

      // 2. Update sub-tenant dues if principal has payment data
      if (currentPaymentDoc.exists && principalPaymentDoc.exists) {
        final principalPaymentData = principalPaymentDoc.data()!;
        tx.update(_billingCollection.doc('${userId}_dues'), {
          'next_due_date': principalPaymentData['next_due_date'],
          'current_cycle_start_date':
              principalPaymentData['current_cycle_start_date'],
        });
      }

      // 3. Update sub-tenant user record
      tx.update(_usersCollection.doc(userId), subTenantUpdate);

      // 4. Add sub-tenant to principal's unitMembers array
      tx.update(_usersCollection.doc(principalId), {
        'unit_members': FieldValue.arrayUnion([userId]),
        'unit_size': FieldValue.increment(1),
      });

      // 5. Create Notification for Principal
      createNotification(
        notificationId: notifId,
        title: 'Unit Invite Accepted',
        details: '${user.name} has accepted your invite to join your unit.',
        notificationType: NotificationType.resident,
        targetUid: principalId,
        estateId: user.estateId,
        tx: tx,
      );
    });

    // Send push notification to invited resident
    sendPushNotification(
      principalId,
      user,
      notifId,
      'Unit Invite Accepted',
      '${user.name} has accepted your invite to join your unit.',
    );
  }

  /// Legacy method: Declines an old unit invite.
  Future<void> declineInvite(String inviteId) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not logged in');

    final inviteDoc = await _invitesCollection.doc(inviteId).get();
    if (!inviteDoc.exists) throw Exception('Invite not found');

    final invite = UnitInvite.fromMap(inviteDoc.data()!);
    if (invite.invitedResidentId != userId) {
      throw Exception('This invite is not for you');
    }

    final user = _currentUser;
    final notifId = 'unit_invite_declined_$inviteId';

    await SafeFirestore.write(_db, (tx) async {
      tx.update(_invitesCollection.doc(inviteId), {
        'status': 'declined',
        'resolved_at': DateTime.now(),
      });

      tx.update(_usersCollection.doc(userId), {
        'unit_invite_status': 'none',
      });

      // Create Notification for Principal
      if (user != null) {
        createNotification(
          notificationId: notifId,
          title: 'Unit Invite Declined',
          details: '${user.name} has declined your invite to join your unit.',
          notificationType: NotificationType.resident,
          targetUid: invite.principalResidentId,
          estateId: user.estateId,
          tx: tx,
        );
      }
    });

    if (user != null) {
      sendPushNotification(
        invite.principalResidentId,
        user,
        notifId,
        'Unit Invite Declined',
        '${user.name} has declined your invite to join your unit.',
      );
    }
  }

  /// Cancels a pending invite (called by the principal).
  Future<void> cancelInvite(String inviteId) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not logged in');

    final inviteDoc = await _invitesCollection.doc(inviteId).get();
    if (!inviteDoc.exists) throw Exception('Invite not found');

    final invite = UnitInvite.fromMap(inviteDoc.data()!);
    if (invite.principalResidentId != userId) {
      throw Exception('Only the principal can cancel this invite');
    }

    await SafeFirestore.write(_db, (tx) async {
      tx.update(_invitesCollection.doc(inviteId), {
        'status': 'cancelled',
        'resolved_at': DateTime.now(),
      });

      tx.update(_usersCollection.doc(invite.invitedResidentId), {
        'unit_invite_status': 'none',
      });
    });
  }

  // ── Unit Membership Operations ──

  /// Removes a sub-tenant from the current principal's unit.
  ///
  /// The sub-tenant becomes standalone again. Their due date stays as
  /// the principal's due date (intentional — no refund math).
  /// Their access cards are automatically blocked with 'no_longer_in_unit' reason.
  Future<void> removeMember(String residentId) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not logged in');

    // Guard: verify the member actually belongs to this principal's unit
    final memberDoc = await _usersCollection.doc(residentId).get();
    if (!memberDoc.exists) throw Exception('Resident not found');
    final memberData = memberDoc.data()!;
    if (memberData['principal_resident_id'] != userId) {
      throw Exception('This resident is not in your unit');
    }

    // Notify the removed resident
    final principalName = _currentUser?.name ?? 'Your Principal';
    final notifId = 'removed_from_unit_$residentId';

    // Block member's active cards query
    final memberCardsQuery = await _db
        .collection(FP.cardRequests(_eId))
        .where('principal_resident_id', isEqualTo: userId)
        .where('target_id', isEqualTo: residentId)
        .where('status', isEqualTo: CardRequestStatus.issued)
        .where('is_active', isEqualTo: true)
        .get();

    await SafeFirestore.write(_db, (tx) async {
      // Remove from principal's unitMembers
      tx.update(_usersCollection.doc(userId), {
        'unit_members': FieldValue.arrayRemove([residentId]),
        'unit_size': FieldValue.increment(-1),
      });

      // Clear sub-tenant's unit fields but keep linked_principal_id so principal can re-accept
      tx.update(_usersCollection.doc(residentId), {
        'principal_resident_id': null,
        'linked_principal_id': userId,
        'unit_join_date': null,
        'unit_invite_status': 'pending',
        'restricted_by_principal': false,
      });

      for (final cardDoc in memberCardsQuery.docs) {
        final cardData = cardDoc.data();
        final cardRequest = AccessCardRequest.fromMap(cardData);
        final updatedBlockReasons =
            Map<String, int>.from(cardRequest.blockReasons);
        updatedBlockReasons['no_longer_in_unit'] =
            BlockReasonPriority.noLongerInUnit;

        tx.update(cardDoc.reference, {
          'block_reasons': updatedBlockReasons,
          'is_active': false,
        });
      }

      // Create notification
      createNotification(
        notificationId: notifId,
        title: 'Removed from Unit',
        details:
            'You have been removed from $principalName\'s billing unit. Your access cards have been deactivated.',
        notificationType: NotificationType.resident,
        targetUid: residentId,
        estateId: memberData['estate_id'],
        tx: tx,
      );
    });

    // Send Push Notification
    if (_currentUser != null) {
      sendPushNotification(
        residentId,
        _currentUser!,
        notifId,
        'Removed from Unit',
        'You have been removed from $principalName\'s billing unit. Your access cards have been deactivated.',
      );
    }
  }

  /// Toggles restriction on a sub-tenant within the principal's unit.
  ///
  /// Restricted sub-tenants lose access to estate features (same effect
  /// as being payment-restricted). Principals use this to enforce
  /// accountability when sub-tenants don't pay their share.
  Future<void> toggleMemberRestriction({
    required String residentId,
    required bool restricted,
  }) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not logged in');

    // Guard: verify the member belongs to this principal's unit
    final memberDoc = await _usersCollection.doc(residentId).get();
    if (!memberDoc.exists) throw Exception('Resident not found');
    final memberData = memberDoc.data()!;
    if (memberData['principal_resident_id'] != userId) {
      throw Exception('This resident is not in your unit');
    }

    await SafeFirestore.updateDoc(
      _db,
      _usersCollection.doc(residentId),
      {'restricted_by_principal': restricted},
    );
  }

  /// Current sub-tenant leaves their unit voluntarily.
  ///
  /// The due date stays as the principal's due date (intentional).
  Future<void> leaveUnit() async {
    final userId = _currentUserId;
    final user = _currentUser;
    if (userId == null || user == null) throw Exception('User not logged in');
    if (user.principalResidentId == null) {
      throw Exception('You are not in a unit');
    }

    final principalId = user.principalResidentId!;

    // Query active cards before transaction
    final userCardsQuery = await _db
        .collection(FP.cardRequests(_eId))
        .where('principal_resident_id', isEqualTo: principalId)
        .where('target_id', isEqualTo: userId)
        .where('status', isEqualTo: CardRequestStatus.issued)
        .where('is_active', isEqualTo: true)
        .get();

    final notifId = 'unit_member_left_${user.uid}_${DateTime.now().millisecondsSinceEpoch}';

    await SafeFirestore.write(_db, (tx) async {
      // Remove from principal's unitMembers
      tx.update(_usersCollection.doc(principalId), {
        'unit_members': FieldValue.arrayRemove([userId]),
        'unit_size': FieldValue.increment(-1),
      });

      // Clear own unit fields but keep linked_principal_id so principal can re-accept
      tx.update(_usersCollection.doc(userId), {
        'principal_resident_id': null,
        'linked_principal_id': principalId,
        'unit_join_date': null,
        'unit_invite_status': 'pending',
        'restricted_by_principal': false,
      });

      for (final cardDoc in userCardsQuery.docs) {
        final cardData = cardDoc.data();
        final cardRequest = AccessCardRequest.fromMap(cardData);
        final updatedBlockReasons =
            Map<String, int>.from(cardRequest.blockReasons);
        updatedBlockReasons['no_longer_in_unit'] =
            BlockReasonPriority.noLongerInUnit;

        tx.update(cardDoc.reference, {
          'block_reasons': updatedBlockReasons,
          'is_active': false,
        });
      }

      // Create Notification
      createNotification(
        notificationId: notifId,
        title: 'Unit Member Left',
        details: '${user.name} has left your unit.',
        notificationType: NotificationType.resident,
        targetUid: principalId,
        estateId: user.estateId,
        tx: tx,
      );
    });

    // Send Push Notification
    sendPushNotification(
      principalId,
      user,
      'unit_member_left_${user.uid}',
      'Unit Member Left',
      '${user.name} has left your unit.',
    );
  }

  // ── Query Operations ──

  /// Streams pending invites for the current user (as the invited resident).
  Stream<List<UnitInvite>> watchMyPendingInvites() {
    final userId = _currentUserId;
    if (userId == null) return Stream.value([]);

    return _invitesCollection
        .where('invited_resident_id', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => UnitInvite.fromMap(doc.data()))
          .toList();
    });
  }

  /// Streams sent invites by the current user (as the principal).
  Stream<List<UnitInvite>> watchMySentInvites() {
    final userId = _currentUserId;
    if (userId == null) return Stream.value([]);

    return _invitesCollection
        .where('principal_resident_id', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => UnitInvite.fromMap(doc.data()))
          .toList();
    });
  }

  /// Streams the unit members for the current principal.
  /// Returns a list of EstateUser records for each sub-tenant.
  Stream<List<EstateUser>> watchUnitMembers() {
    final user = _currentUser;
    if (user == null) return Stream.value([]);

    // Logic:
    // If I am a member, my principal is user.principalResidentId.
    // If I am a principal (owner/tenant), my principal is my own uid.
    final effectivePrincipalId = user.principalResidentId ?? user.uid;

    return _usersCollection
        .where('principal_resident_id', isEqualTo: effectivePrincipalId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => EstateUser.fromMap(doc.data()))
          .toList();
    });
  }

  /// Streams residents linked to the principal who haven't officially joined yet.
  Stream<List<EstateUser>> watchSuggestedMembers() {
    final userId = _currentUserId;
    final user = _currentUser;
    if (userId == null) return Stream.value([]);

    final linkedStream = _usersCollection
        .where('linked_principal_id', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => EstateUser.fromMap(doc.data()))
          .where((u) => u.principalResidentId == null && u.uid != userId)
          .toList();
    });

    if (user == null || user.address.isEmpty) {
      return linkedStream;
    }

    final addressStream = _usersCollection
        .where('estate_id', isEqualTo: user.estateId)
        .where('address', isEqualTo: user.address)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => EstateUser.fromMap(doc.data()))
          .where((u) =>
              u.principalResidentId == null &&
              u.uid != userId &&
              u.occupancyType == OccupancyType.member)
          .toList();
    });

    return Rx.combineLatest2<List<EstateUser>, List<EstateUser>,
        List<EstateUser>>(
      linkedStream,
      addressStream,
      (linkedList, addressList) {
        final Map<String, EstateUser> merged = {};
        for (final u in linkedList) {
          merged[u.uid] = u;
        }
        for (final u in addressList) {
          merged[u.uid] = u;
        }
        return merged.values.toList();
      },
    );
  }

  /// Searches for residents in the same estate who can be invited to a unit.
  ///
  /// Returns residents who:
  /// - Are in the same estate
  /// - Are not the current user
  /// - Are not already in a unit (principalResidentId is null)
  /// - Don't have a pending invite
  ///
  /// If [sameAddressOnly] is true, only returns residents at the same address.
  Future<List<EstateUser>> searchResidents({
    String? query,
    bool sameAddressOnly = false,
  }) async {
    final user = _currentUser;
    if (user == null) return [];

    Query<Map<String, dynamic>> firestoreQuery = _usersCollection
        .where('estate_id', isEqualTo: user.estateId)
        .where('user_type', isEqualTo: 'user');

    if (sameAddressOnly) {
      firestoreQuery = firestoreQuery.where('address', isEqualTo: user.address);
    }

    final snapshot = await firestoreQuery.get();

    final results = snapshot.docs
        .map((doc) => EstateUser.fromMap(doc.data()))
        .where((resident) {
      // Exclude self
      if (resident.uid == user.uid) return false;

      // ONLY allow users with 'Member' occupancy type to be invited
      if (!resident.isMember) return false;

      // Exclude members already in a unit (sub-tenants)
      if (resident.principalResidentId != null) return false;

      // Note: we removed the check for unit_invite_status == 'pending'
      // because we no longer use invites.
      // Filter by name query if provided
      if (query != null && query.isNotEmpty) {
        return resident.name.toLowerCase().contains(query.toLowerCase()) ||
            resident.phoneNumber.contains(query);
      }
      return true;
    }).toList();

    return results;
  }

  /// Fetches the principal's user record (for sub-tenants).
  Future<EstateUser?> getPrincipal() async {
    final user = _currentUser;
    if (user == null || user.principalResidentId == null) return null;

    final doc = await _usersCollection.doc(user.principalResidentId).get();
    if (!doc.exists) return null;
    return EstateUser.fromMap(doc.data()!);
  }

  /// Streams the principal's user record (for status cascade).
  Stream<EstateUser?> watchPrincipal() {
    final user = _currentUser;
    if (user == null || user.principalResidentId == null) {
      return Stream.value(null);
    }

    return _usersCollection
        .doc(user.principalResidentId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) return null;
      return EstateUser.fromMap(snapshot.data()!);
    });
  }
}
