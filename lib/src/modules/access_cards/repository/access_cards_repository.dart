import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart' as str;
import 'package:filter_housing_management_app/src/common/model/access_card_request.dart';
import 'package:filter_housing_management_app/src/common/model/dependent.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/push_notifications/repository/push_notification_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/providers.dart';
import '../../../utils/utils.dart' as reader;

final accessCardsRepositoryProvider =
    Provider<AccessCardsRepository>((ref) => AccessCardsRepository(ref.read));

class AccessCardsRepository {
  AccessCardsRepository(this._reader);

  final reader.Reader _reader;
  FirebaseFirestore get _db => _reader(Dependency.database);
  str.FirebaseStorage get _storage => _reader(Dependency.storage);

  String? get _currentUserId {
    final userState = _reader(userProvider);
    return userState.user.value?.uid;
  }

  EstateUser? get _currentUser {
    final userState = _reader(userProvider);
    return userState.user.value;
  }

  CollectionReference<Map<String, dynamic>> get _dependentsCollection =>
      _db.collection('dependents');

  CollectionReference<Map<String, dynamic>> get _cardRequestsCollection =>
      _db.collection('card_requests');

  /// Streams dependents belonging to the current principal.
  Stream<List<Dependent>> watchMyDependents() {
    final userId = _currentUserId;
    if (userId == null) return Stream.value([]);

    return _dependentsCollection
        .where('principal_resident_id', isEqualTo: userId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Dependent.fromMap(doc.data())).toList());
  }

  /// Streams card requests for the current principal's household.
  Stream<List<AccessCardRequest>> watchMyCardRequests() {
    final userId = _currentUserId;
    if (userId == null) return Stream.value([]);

    return _cardRequestsCollection
        .where('principal_resident_id', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AccessCardRequest.fromMap(doc.data()))
            .toList());
  }

  /// Adds a new dependent to the principal's household.
  Future<void> addDependent({
    required String name,
    required String role,
    required File imageFile,
  }) async {
    final userId = _currentUserId;
    final userState = _reader(userProvider);
    final user = userState.user.value;
    if (userId == null || user == null) throw Exception('User not logged in');

    final docRef = _dependentsCollection.doc();

    final snapshot = await _storage
        .ref()
        .child('dependents/${docRef.id}')
        .putFile(imageFile);
    final imageUrl = await snapshot.ref.getDownloadURL();

    final dependent = Dependent(
      id: docRef.id,
      principalResidentId: userId,
      estateId: user.estateId,
      name: name,
      role: role,
      imageUrl: imageUrl,
      isRestricted: false,
      createdAt: DateTime.now(),
    );

    await docRef.set(dependent.toMap());
  }

  /// Toggles the restriction (card blocked/unblocked) status for a dependent.
  Future<void> toggleDependentRestriction({
    required String dependentId,
    required bool restricted,
  }) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not logged in');

    final doc = await _dependentsCollection.doc(dependentId).get();
    if (!doc.exists) throw Exception('Dependent not found');
    final data = doc.data()!;
    if (data['principal_resident_id'] != userId) {
      throw Exception('Dependent does not belong to your household');
    }

    await _dependentsCollection.doc(dependentId).update({
      'is_restricted': restricted,
    });
  }

  // ── Principal Self-Request Flow ──

  /// Principal requests an access card for themselves.
  Future<void> requestMyCard() async {
    final userId = _currentUserId;
    final userState = _reader(userProvider);
    final user = userState.user.value;
    if (userId == null || user == null) throw Exception('User not logged in');

    final batch = _db.batch();

    // Generate bill first
    final billRef = _db.collection('bills').doc();
    final cardFee = 5000;

    final bill = OneTimeBill(
      billId: billRef.id,
      estateId: user.estateId,
      title: 'Access Card: ${user.name}',
      description: 'Fee for personal access card issuance.',
      amount: cardFee,
      billType: BillType.optional,
      canCauseRestriction: false,
      gracePeriodDays: 0,
      targetType: BillTargetType.specific,
      targetResidentIds: [userId],
      createdAt: DateTime.now(),
    );
    batch.set(billRef, bill.toMap());

    // Create card request linked to bill
    final reqRef = _cardRequestsCollection.doc();
    final request = AccessCardRequest(
      id: reqRef.id,
      principalResidentId: userId,
      estateId: user.estateId,
      targetId: userId,
      targetName: user.name,
      targetType: 'principal',
      status: CardRequestStatus.pendingPayment,
      requestedBy: 'principal',
      createdAt: DateTime.now(),
      billId: billRef.id,
      paymentStatus: 'unpaid',
      residentId: userId,
    );
    batch.set(reqRef, request.toMap());

    await batch.commit();
  }

  /// Requests a card for a dependent or member (principal-initiated).
  /// Generates a bill for the card fee.
  Future<void> requestAccessCard({
    required String targetId,
    required String targetName,
    required String targetType,
  }) async {
    final userId = _currentUserId;
    final userState = _reader(userProvider);
    final user = userState.user.value;
    if (userId == null || user == null) throw Exception('User not logged in');

    final batch = _db.batch();

    // Generate bill first
    final billRef = _db.collection('bills').doc();
    final cardFee = 5000;

    final bill = OneTimeBill(
      billId: billRef.id,
      estateId: user.estateId,
      title: 'Access Card: $targetName',
      description: 'Fee for access card issuance.',
      amount: cardFee,
      billType: BillType.optional,
      canCauseRestriction: false,
      gracePeriodDays: 0,
      targetType: BillTargetType.specific,
      targetResidentIds: [userId],
      createdAt: DateTime.now(),
    );
    batch.set(billRef, bill.toMap());

    // Create card request linked to bill
    final reqRef = _cardRequestsCollection.doc();
    final request = AccessCardRequest(
      id: reqRef.id,
      principalResidentId: userId,
      estateId: user.estateId,
      targetId: targetId,
      targetName: targetName,
      targetType: targetType,
      status: CardRequestStatus.pendingPayment,
      requestedBy: 'principal',
      createdAt: DateTime.now(),
      billId: billRef.id,
      paymentStatus: 'unpaid',
      residentId: userId,
    );
    batch.set(reqRef, request.toMap());

    await batch.commit();
  }

  // ── Member Self-Request Flow ──

  /// Member requests an access card for themselves.
  /// Creates a request with status 'pending_approval' — no bill yet.
  Future<void> memberRequestCard() async {
    final userId = _currentUserId;
    final userState = _reader(userProvider);
    final user = userState.user.value;
    if (userId == null || user == null) throw Exception('User not logged in');

    final principalId = user.principalResidentId;
    if (principalId == null) {
      throw Exception('You must be in a unit to request an access card');
    }

    final reqRef = _cardRequestsCollection.doc();
    final request = AccessCardRequest(
      id: reqRef.id,
      principalResidentId: principalId,
      estateId: user.estateId,
      targetId: userId,
      targetName: user.name,
      targetType: 'member',
      status: CardRequestStatus.pendingApproval,
      requestedBy: 'member',
      createdAt: DateTime.now(),
      paymentStatus: 'unpaid',
      residentId: principalId,
    );

    await reqRef.set(request.toMap());
  }

  /// Principal approves a member's card request.
  /// Updates status to 'pending_payment' and generates a bill for the card fee.
  Future<void> approveCardRequest(String requestId) async {
    final userId = _currentUserId;
    final userState = _reader(userProvider);
    final user = userState.user.value;
    if (userId == null || user == null) throw Exception('User not logged in');

    final doc = await _cardRequestsCollection.doc(requestId).get();
    if (!doc.exists) throw Exception('Card request not found');
    final data = doc.data()!;
    if (data['principal_resident_id'] != userId) {
      throw Exception('This request does not belong to your household');
    }

    final batch = _db.batch();

    // Generate bill for the card fee
    final targetName = data['target_name'] as String;
    final billRef = _db.collection('bills').doc();
    final cardFee = 5000;

    final bill = OneTimeBill(
      billId: billRef.id,
      estateId: user.estateId,
      title: 'Access Card: $targetName',
      description: 'Fee for approved access card issuance.',
      amount: cardFee,
      billType: BillType.optional,
      canCauseRestriction: false,
      gracePeriodDays: 0,
      targetType: BillTargetType.specific,
      targetResidentIds: [userId],
      createdAt: DateTime.now(),
    );
    batch.set(billRef, bill.toMap());

    // Update status to pending_payment and link bill
    batch.update(_cardRequestsCollection.doc(requestId), {
      'status': CardRequestStatus.pendingPayment,
      'bill_id': billRef.id,
    });

    await batch.commit();
  }

  /// Principal rejects a member's card request.
  Future<void> rejectCardRequest(String requestId) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not logged in');

    final doc = await _cardRequestsCollection.doc(requestId).get();
    if (!doc.exists) throw Exception('Card request not found');
    final data = doc.data()!;
    if (data['principal_resident_id'] != userId) {
      throw Exception('This request does not belong to your household');
    }

    await _cardRequestsCollection.doc(requestId).update({
      'status': CardRequestStatus.rejected,
    });
  }

  // ── Dummy Payment ──

  /// Simulates paying the bill linked to a card request.
  /// Adds the principal's ID to the bill's paid_by_resident_ids
  /// and updates the card request status to 'paid'.
  Future<void> payForCard(String requestId) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not logged in');

    final doc = await _cardRequestsCollection.doc(requestId).get();
    if (!doc.exists) throw Exception('Card request not found');
    final data = doc.data()!;
    final billId = data['bill_id'] as String?;
    if (billId == null) throw Exception('No bill linked to this request');

    final batch = _db.batch();

    // Mark bill as paid
    batch.update(_db.collection('bills').doc(billId), {
      'paid_by_resident_ids': FieldValue.arrayUnion([userId]),
    });

    // Update card request status to paid
    batch.update(_cardRequestsCollection.doc(requestId), {
      'status': CardRequestStatus.paid,
      'payment_status': 'paid',
    });

    await batch.commit();
  }

  /// Streams member-initiated card requests pending approval (for principal's view).
  Stream<List<AccessCardRequest>> watchMemberPendingRequests() {
    final userId = _currentUserId;
    if (userId == null) return Stream.value([]);

    return _cardRequestsCollection
        .where('principal_resident_id', isEqualTo: userId)
        .where('requested_by', isEqualTo: 'member')
        .where('status', isEqualTo: CardRequestStatus.pendingApproval)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AccessCardRequest.fromMap(doc.data()))
            .toList());
  }

  /// Streams the current member's own card request status.
  Stream<List<AccessCardRequest>> watchMyCardRequestStatus() {
    final userId = _currentUserId;
    if (userId == null) return Stream.value([]);

    return _cardRequestsCollection
        .where('target_id', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AccessCardRequest.fromMap(doc.data()))
            .toList());
  }

  /// Deletes a card request document.
  Future<void> deleteCardRequest(String requestId) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not logged in');

    final doc = await _cardRequestsCollection.doc(requestId).get();
    if (!doc.exists) throw Exception('Card request not found');
    final data = doc.data()!;
    if (data['principal_resident_id'] != userId) {
      throw Exception('This request does not belong to your household');
    }

    await _cardRequestsCollection.doc(requestId).delete();
  }

  /// Deletes a dependent and any associated card requests.
  Future<void> deleteDependent(String dependentId) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not logged in');

    final depDoc = await _dependentsCollection.doc(dependentId).get();
    if (!depDoc.exists) throw Exception('Dependent not found');
    final depData = depDoc.data()!;
    if (depData['principal_resident_id'] != userId) {
      throw Exception('Dependent does not belong to your household');
    }

    final batch = _db.batch();

    // Delete any card requests for this dependent that are not blacklisted
    final cardRequests = await _cardRequestsCollection
        .where('target_id', isEqualTo: dependentId)
        .where('principal_resident_id', isEqualTo: userId)
        .get();
    for (final doc in cardRequests.docs) {
      if (doc.data()['is_blacklisted'] != true) {
        batch.delete(doc.reference);
      }
    }

    // Delete the dependent document
    batch.delete(_dependentsCollection.doc(dependentId));

    await batch.commit();
  }

  // Send push notification helper
  void sendPushNotification(
    String targetUserId,
    EstateUser senderUser,
    String notificationId,
    String title,
    String body,
  ) async {
    try {
      final pushRepo = _reader(pushNotificationRepositoryProvider);
      final allTokens = await pushRepo.getAllTokens();
      final targetTokens = allTokens
          .where((token) => token.uid == targetUserId)
          .map((token) => token.token)
          .toList();

      if (targetTokens.isNotEmpty) {
        await pushRepo.sendOneSignalNotification(
          targetUids: targetTokens,
          title: title,
          body: body,
          notificationId: notificationId,
          route: '/access-cards',
        );
      }
    } catch (e) {
      print('Error sending push notification: $e');
    }
  }

  /// Toggles the block status of a specific access card request.
  /// Uses blockReasons Map to track what caused the block.
  Future<void> toggleCardBlock({
    required String requestId,
    required bool block,
    required String role,
  }) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not logged in');

    final doc = await _cardRequestsCollection.doc(requestId).get();
    if (!doc.exists) throw Exception('Card request not found');

    final data = doc.data()!;
    final isBlacklisted = data['is_blacklisted'] as bool? ?? false;
    final targetId = data['target_id'] as String?;

    if (isBlacklisted) {
      throw Exception('Cannot modify a blacklisted card.');
    }

    // Parse existing block reasons
    Map<String, int> blockReasons = {};
    if (data['block_reasons'] is Map) {
      data['block_reasons'].forEach((key, value) {
        blockReasons[key as String] = value as int;
      });
    }

    if (block) {
      // Blocking the card - add member_restriction reason
      blockReasons['member_restriction'] = BlockReasonPriority.memberRestriction;
      await _cardRequestsCollection.doc(requestId).update({
        'is_active': false,
        'block_reasons': blockReasons,
      });
      
      // Send push notification to member when principal blocks their card
      if (role == 'principal' && targetId != null && _currentUser != null) {
        sendPushNotification(
          targetId,
          _currentUser!,
          'card_blocked_$requestId',
          'Card Blocked',
          'Your access card has been blocked by the principal.',
        );
      }
    } else {
      // Unblocking the card
      // Members cannot remove blocks applied by principal or system blocks
      if (role == 'member') {
        // Members can only unblock if they applied the block themselves
        if (blockReasons.containsKey('no_longer_in_unit')) {
          throw Exception('Cannot unblock - not in unit. Contact your principal.');
        }
        if (blockReasons.containsKey('principal_blacklist')) {
          throw Exception('Cannot unblock - card is blacklisted by principal.');
        }
        if (blockReasons.containsKey('member_restriction')) {
          throw Exception('Cannot unblock - restricted by principal.');
        }
      }

      blockReasons.remove('member_restriction');
      
      bool newIsActive = (data['status'] == CardRequestStatus.issued) && blockReasons.isEmpty && !isBlacklisted;
      
      await _cardRequestsCollection.doc(requestId).update({
        'is_active': newIsActive,
        'block_reasons': blockReasons,
      });
      
      // Send push notification to member when principal unblocks their card
      if (role == 'principal' && targetId != null && _currentUser != null) {
        sendPushNotification(
          targetId,
          _currentUser!,
          'card_unblocked_$requestId',
          'Card Unblocked',
          'Your access card has been unblocked.',
        );
      }
    }
  }

  /// Blacklists a card permanently.
  Future<void> blacklistCard(String requestId) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not logged in');

    final doc = await _cardRequestsCollection.doc(requestId).get();
    if (!doc.exists) throw Exception('Card request not found');
    final data = doc.data()!;
    if (data['principal_resident_id'] != userId) {
      throw Exception('This request does not belong to your household');
    }

    final targetId = data['target_id'] as String?;

    // Parse existing block reasons
    Map<String, int> blockReasons = {};
    if (data['block_reasons'] is Map) {
      data['block_reasons'].forEach((key, value) {
        blockReasons[key as String] = value as int;
      });
    }

    // Add principal_blacklist reason (highest priority after system blocks)
    blockReasons['principal_blacklist'] = BlockReasonPriority.principalBlacklist;

    await _cardRequestsCollection.doc(requestId).update({
      'is_active': false,
      'is_blacklisted': true,
      'block_reasons': blockReasons,
    });

    // Send push notification to member when card is blacklisted
    if (targetId != null && _currentUser != null) {
      sendPushNotification(
        targetId,
        _currentUser!,
        'card_blacklisted_$requestId',
        'Card Blacklisted',
        'Your access card has been permanently blacklisted.',
      );
    }
  }
}
