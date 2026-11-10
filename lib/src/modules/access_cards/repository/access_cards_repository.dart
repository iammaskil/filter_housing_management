// ignore_for_file: avoid_print
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:firebase_storage/firebase_storage.dart' as str;
import 'package:filter_housing_management_app/src/common/model/access_card_request.dart';
import 'package:filter_housing_management_app/src/common/model/card_inventory.dart';
import 'package:filter_housing_management_app/src/common/model/dependent.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/common/model/payment_transaction.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/push_notifications/repository/push_notification_repository.dart';
import 'package:filter_housing_management_app/src/utils/safe_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/providers.dart';
import '../../../utils/utils.dart' as reader;

final accessCardsRepositoryProvider =
    Provider<AccessCardsRepository>((ref) => AccessCardsRepository(ref.read));

class AccessCardsRepository {
  AccessCardsRepository(this._reader);

  final reader.Reader _reader;
  FirebaseFirestore get _db => _reader(Dependency.database);

  String get _eId => _reader(userProvider).user.value!.estateId;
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
      _db.collection(FP.dependents(_eId));

  CollectionReference<Map<String, dynamic>> get _cardRequestsCollection =>
      _db.collection(FP.cardRequests(_eId));

  DocumentReference<Map<String, dynamic>> _inventoryRef(String estateId) =>
      _db.collection(FP.cardInventory(_eId)).doc(_eId);

  // ── Inventory helpers ────────────────────────────────────────────────────

  /// Live stream of the estate's card inventory (or null when none set up).
  Stream<CardInventory?> watchCardInventory(String estateId) {
    return _inventoryRef(estateId).snapshots().map((snap) {
      if (!snap.exists) return null;
      return CardInventory.fromMap(snap.data()!);
    });
  }

  /// Returns the current inventory snapshot (for one-shot reads in request flows).
  Future<CardInventory?> _getInventory(String estateId) async {
    final snap = await _inventoryRef(estateId).get();
    if (!snap.exists) return null;
    return CardInventory.fromMap(snap.data()!);
  }

  /// Checks inventory availability and throws a descriptive exception if blocked.
  /// Returns the expiresAt to set on the request (null when no inventory system).
  /// MUST be called inside a Firestore transaction that also updates the inventory.
  Future<DateTime?> _reserveSlotInTransaction(
    Transaction tx,
    DocumentReference<Map<String, dynamic>> invRef,
    DocumentSnapshot<Map<String, dynamic>> invSnap,
  ) async {
    if (!invSnap.exists) return null;
    final inv = CardInventory.fromMap(invSnap.data()!);
    if (!inv.isActive) {
      throw 'Card requests are currently closed by the estate.';
    }
    if (inv.availableCards <= 0) {
      throw 'Access cards are currently out of stock. Please check back later.';
    }
    tx.update(invRef, {'available_cards': FieldValue.increment(-1)});
    final isAutomated =
        _reader(estateProvider).estate.value?.isAutomatedPayments ?? true;
    final holdDuration =
        isAutomated ? const Duration(hours: 2) : const Duration(hours: 48);
    return DateTime.now().add(holdDuration);
  }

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

    await SafeFirestore.setDoc(_db, docRef, dependent.toMap());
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

    await SafeFirestore.updateDoc(
      _db,
      _dependentsCollection.doc(dependentId),
      {'is_restricted': restricted},
    );
  }

  /// Updates or clears the access schedule for a dependent card.
  /// Pass [scheduleEnabled] = false with empty [allowedDays] to remove the schedule.
  Future<void> updateDependentSchedule({
    required String dependentId,
    required bool scheduleEnabled,
    required List<int> allowedDays,
    required String startTime,
    required String endTime,
  }) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('User not logged in');

    await SafeFirestore.updateDoc(
      _db,
      _dependentsCollection.doc(dependentId),
      {
        'schedule_enabled': scheduleEnabled,
        'allowed_days': allowedDays,
        'start_time': startTime,
        'end_time': endTime,
      },
    );
  }

  /// Asserts that a target resident does not exceed the 3-card limit.
  /// Blacklisted and expired cards do not count toward this limit.
  Future<void> _assertCardLimitNotExceeded(
      String estateId, String targetId) async {
    final snap = await _db
        .collection(FP.cardRequests(estateId))
        .where('target_id', isEqualTo: targetId)
        .get();

    final nonBlacklisted = snap.docs.where((doc) {
      final data = doc.data();
      final isBlacklisted = data['is_blacklisted'] as bool? ?? false;
      final status = data['status'] as String?;
      return !isBlacklisted &&
          status != CardRequestStatus.expired &&
          status != CardRequestStatus.rejected;
    }).length;

    if (nonBlacklisted >= 3) {
      throw Exception(
          'Maximum limit of 3 cards reached for this resident. Blacklist or delete an existing card to open a slot.');
    }
  }

  // ── Principal Self-Request Flow ──

  /// Principal requests an access card for themselves.
  /// Checks card inventory (if active) atomically via a Firestore transaction.
  Future<void> requestMyCard() async {
    final userId = _currentUserId;
    final userState = _reader(userProvider);
    final user = userState.user.value;
    if (userId == null || user == null) throw Exception('User not logged in');

    await _assertCardLimitNotExceeded(user.estateId, userId);

    final billRef = _db.collection(FP.oneTimeBills(user.estateId)).doc();
    final reqRef = _cardRequestsCollection.doc();
    final invRef = _inventoryRef(user.estateId);
    final cardFee = 5000;

    DateTime? expiresAt;

    await SafeFirestore.write(_db, (tx) async {
      // ── Inventory check ──────────────────────────────────────────────────
      final invSnap = await tx.get(invRef);
      expiresAt = await _reserveSlotInTransaction(tx, invRef, invSnap);

      // ── Bill ─────────────────────────────────────────────────────────────
      final bill = OneTimeBill(
        billId: billRef.id,
        estateId: user.estateId,
        title: 'Access Card: ${user.name}',
        description: 'Fee for personal access card issuance.',
        amount: invSnap.exists
            ? CardInventory.fromMap(invSnap.data()!).cardPrice
            : cardFee,
        billType: BillType.optional,
        canCauseRestriction: false,
        gracePeriodDays: 0,
        targetType: BillTargetType.specific,
        targetResidentIds: [userId],
        createdAt: DateTime.now(),
        expiryDate: expiresAt,
      );
      tx.set(billRef, bill.toMap());

      // ── Card request ──────────────────────────────────────────────────────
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
        expiresAt: expiresAt,
      );
      tx.set(reqRef, request.toMap());
    });
  }

  /// Requests a card for a dependent or member (principal-initiated).
  /// Checks card inventory (if active) atomically via a Firestore transaction.
  Future<void> requestAccessCard({
    required String targetId,
    required String targetName,
    required String targetType,
  }) async {
    final userId = _currentUserId;
    final userState = _reader(userProvider);
    final user = userState.user.value;
    if (userId == null || user == null) throw Exception('User not logged in');

    await _assertCardLimitNotExceeded(user.estateId, targetId);

    final billRef = _db.collection(FP.oneTimeBills(user.estateId)).doc();
    final reqRef = _cardRequestsCollection.doc();
    final invRef = _inventoryRef(user.estateId);
    final cardFee = 5000;

    DateTime? expiresAt;

    await SafeFirestore.write(_db, (tx) async {
      // ── Inventory check ──────────────────────────────────────────────────
      final invSnap = await tx.get(invRef);
      expiresAt = await _reserveSlotInTransaction(tx, invRef, invSnap);

      // ── Bill ─────────────────────────────────────────────────────────────
      final bill = OneTimeBill(
        billId: billRef.id,
        estateId: user.estateId,
        title: 'Access Card: $targetName',
        description: 'Fee for access card issuance.',
        amount: invSnap.exists
            ? CardInventory.fromMap(invSnap.data()!).cardPrice
            : cardFee,
        billType: BillType.optional,
        canCauseRestriction: false,
        gracePeriodDays: 0,
        targetType: BillTargetType.specific,
        targetResidentIds: [userId],
        createdAt: DateTime.now(),
        expiryDate: expiresAt,
      );
      tx.set(billRef, bill.toMap());

      // ── Card request ──────────────────────────────────────────────────────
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
        expiresAt: expiresAt,
      );
      tx.set(reqRef, request.toMap());
    });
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

    await _assertCardLimitNotExceeded(user.estateId, userId);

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

    await SafeFirestore.setDoc(_db, reqRef, request.toMap());
  }

  /// Principal approves a member's card request.
  /// Checks card inventory (if active) atomically, then generates a bill.
  Future<void> approveCardRequest(String requestId) async {
    final userId = _currentUserId;
    final userState = _reader(userProvider);
    final user = userState.user.value;
    if (userId == null || user == null) throw Exception('User not logged in');

    final reqRef = _cardRequestsCollection.doc(requestId);
    final billRef = _db.collection(FP.oneTimeBills(user.estateId)).doc();
    final invRef = _inventoryRef(user.estateId);
    final cardFee = 5000;

    DateTime? expiresAt;

    // Fetch current request data first (outside transaction for validation).
    final doc = await reqRef.get();
    if (!doc.exists) throw Exception('Card request not found');
    final data = doc.data()!;
    if (data['principal_resident_id'] != userId) {
      throw Exception('This request does not belong to your household');
    }
    final targetName = data['target_name'] as String;

    await SafeFirestore.write(_db, (tx) async {
      // ── Inventory check ──────────────────────────────────────────────────
      final invSnap = await tx.get(invRef);
      expiresAt = await _reserveSlotInTransaction(tx, invRef, invSnap);

      // ── Bill ─────────────────────────────────────────────────────────────
      final bill = OneTimeBill(
        billId: billRef.id,
        estateId: user.estateId,
        title: 'Access Card: $targetName',
        description: 'Fee for approved access card issuance.',
        amount: invSnap.exists
            ? CardInventory.fromMap(invSnap.data()!).cardPrice
            : cardFee,
        billType: BillType.optional,
        canCauseRestriction: false,
        gracePeriodDays: 0,
        targetType: BillTargetType.specific,
        targetResidentIds: [userId],
        createdAt: DateTime.now(),
        expiryDate: expiresAt,
      );
      tx.set(billRef, bill.toMap());

      // ── Update card request ───────────────────────────────────────────────
      final updates = <String, dynamic>{
        'status': CardRequestStatus.pendingPayment,
        'bill_id': billRef.id,
        'expires_at': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
      };
      tx.update(reqRef, updates);
    });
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

    await SafeFirestore.updateDoc(
      _db,
      _cardRequestsCollection.doc(requestId),
      {'status': CardRequestStatus.rejected},
    );
  }

  // ── Cancel Request ──

  /// Cancels a pending-payment card request and returns the reserved slot
  /// to the inventory pool.
  Future<void> cancelCardRequest(String requestId) async {
    final userId = _currentUserId;
    final user = _currentUser;
    if (userId == null || user == null) throw Exception('User not logged in');

    final reqRef = _cardRequestsCollection.doc(requestId);
    final invRef = _inventoryRef(user.estateId);

    await SafeFirestore.write(_db, (tx) async {
      // Read everything inside the transaction for consistency
      final reqSnap = await tx.get(reqRef);
      final invSnap = await tx.get(invRef);

      if (!reqSnap.exists) throw Exception('Card request not found');
      final data = reqSnap.data()!;

      if (data['principal_resident_id'] != userId) {
        throw Exception('This request does not belong to your household');
      }

      final status = data['status'] as String?;

      // If the cron already expired it between screen-load and tap, succeed
      // silently — the desired outcome (request gone, slot freed) is done.
      if (status == CardRequestStatus.expired) return;

      if (status != CardRequestStatus.pendingPayment) {
        throw Exception('Only pending-payment requests can be cancelled');
      }

      // Cancel the request
      tx.update(reqRef, {
        'status': CardRequestStatus.expired,
        'expires_at': null,
      });

      // Delete the unpaid bill
      final billId = data['bill_id'] as String?;
      if (billId != null) {
        tx.delete(_db.collection(FP.oneTimeBills(user.estateId)).doc(billId));
      }

      // Return the slot — always increment. The announce flow already
      // subtracted outstanding holds from availableCards, so this will
      // never push above totalCards under normal operation.
      if (invSnap.exists) {
        tx.update(invRef, {'available_cards': FieldValue.increment(1)});
      }
    });
  }

  // ── Dummy Payment ──

  /// Pays the bill linked to a card request and logs the transaction to Payment History.
  /// Uses a transaction to guard against the expiry cron racing ahead —
  /// if the request was already expired, the payment is rejected.
  Future<void> payForCard(String requestId,
      {String? reference, int? amount}) async {
    final userId = _currentUserId;
    final user = _currentUser;
    if (userId == null || user == null) throw Exception('User not logged in');

    final reqRef = _cardRequestsCollection.doc(requestId);

    await SafeFirestore.write(_db, (tx) async {
      final reqSnap = await tx.get(reqRef);
      if (!reqSnap.exists) throw Exception('Card request not found');
      final data = reqSnap.data()!;

      final status = data['status'] as String?;
      if (status == CardRequestStatus.expired) {
        throw Exception(
            'This reservation has expired. Please request a new card.');
      }
      if (status != CardRequestStatus.pendingPayment) {
        throw Exception('This request is not awaiting payment.');
      }

      final billId = data['bill_id'] as String?;
      if (billId == null) throw Exception('No bill linked to this request');

      final targetName = data['target_name'] as String? ?? user.name;
      final payAmount = amount ?? 5000;
      final txRef =
          reference ?? 'CARD_${DateTime.now().millisecondsSinceEpoch}';

      // Mark bill as paid
      tx.update(_db.collection(FP.oneTimeBills(_eId)).doc(billId), {
        'paid_by_resident_ids': FieldValue.arrayUnion([userId]),
      });

      // Update card request status to paid, clear expiry
      tx.update(reqRef, {
        'status': CardRequestStatus.paid,
        'payment_status': 'paid',
        'expires_at': null,
      });

      // Log transaction to Payment History
      final transactionRef = _db.collection(FP.paymentTransactions(_eId)).doc();
      final transaction = PaymentTransaction(
        id: transactionRef.id,
        residentId: userId,
        residentName: user.name,
        estateId: _eId,
        amount: payAmount,
        type: PaymentTransactionType.oneTimeBill,
        description: 'Access Card Processing Fee: $targetName',
        periodDescription: 'Access Card',
        paymentDate: DateTime.now(),
        paymentMethod: 'Paystack',
        reference: txRef,
        status: PaymentTransactionStatus.success,
        billId: billId,
      );
      tx.set(transactionRef, transaction.toMap());
    });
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
  /// If the request was pending-payment, the reserved slot is returned.
  Future<void> deleteCardRequest(String requestId) async {
    final userId = _currentUserId;
    final user = _currentUser;
    if (userId == null || user == null) throw Exception('User not logged in');

    final reqRef = _cardRequestsCollection.doc(requestId);
    final invRef = _inventoryRef(user.estateId);

    await SafeFirestore.write(_db, (tx) async {
      final reqSnap = await tx.get(reqRef);
      if (!reqSnap.exists) throw Exception('Card request not found');
      final data = reqSnap.data()!;
      if (data['principal_resident_id'] != userId) {
        throw Exception('This request does not belong to your household');
      }

      final wasPendingPayment =
          data['status'] == CardRequestStatus.pendingPayment;

      // Write audit log for admin app
      final logRef = _db.collection(FP.cardDeletionLogs(user.estateId)).doc();
      tx.set(logRef, {
        'id': logRef.id,
        'card_request_id': requestId,
        'estate_id': user.estateId,
        'principal_resident_id': userId,
        'deleted_by_uid': userId,
        'deleted_by_name': user.name,
        'deleted_at': FieldValue.serverTimestamp(),
        'target_id': data['target_id'] ?? '',
        'target_name': data['target_name'] ?? '',
        'target_type': data['target_type'] ?? '',
        'card_details': data,
        'reason':
            'Deleted by resident from Housing App (Card status: ${data['status']})',
      });

      tx.delete(reqRef);

      // Return the slot if it was still held
      if (wasPendingPayment) {
        final invSnap = await tx.get(invRef);
        if (invSnap.exists) {
          tx.update(invRef, {'available_cards': FieldValue.increment(1)});
        }
        // Also clean up the unpaid bill
        final billId = data['bill_id'] as String?;
        if (billId != null) {
          tx.delete(_db.collection(FP.oneTimeBills(user.estateId)).doc(billId));
        }
      }
    });
  }

  /// Deletes a dependent and any associated card requests.
  /// Returns slots for any pending-payment requests being deleted.
  Future<void> deleteDependent(String dependentId) async {
    final userId = _currentUserId;
    final user = _currentUser;
    if (userId == null || user == null) throw Exception('User not logged in');

    final depDoc = await _dependentsCollection.doc(dependentId).get();
    if (!depDoc.exists) throw Exception('Dependent not found');
    final depData = depDoc.data()!;
    if (depData['principal_resident_id'] != userId) {
      throw Exception('Dependent does not belong to your household');
    }

    final cardRequests = await _cardRequestsCollection
        .where('target_id', isEqualTo: dependentId)
        .where('principal_resident_id', isEqualTo: userId)
        .get();

    // Count pending-payment slots that need returning
    int slotsToReturn = 0;
    final billIdsToDelete = <String>[];
    final refsToDelete = <DocumentReference>[];

    for (final doc in cardRequests.docs) {
      final data = doc.data();
      if (data['is_blacklisted'] == true) continue;
      refsToDelete.add(doc.reference);
      if (data['status'] == CardRequestStatus.pendingPayment) {
        slotsToReturn++;
        final billId = data['bill_id'] as String?;
        if (billId != null) billIdsToDelete.add(billId);
      }
    }

    await SafeFirestore.write(_db, (tx) async {
      for (final ref in refsToDelete) {
        tx.delete(ref);
      }
      for (final billId in billIdsToDelete) {
        tx.delete(_db.collection(FP.oneTimeBills(user.estateId)).doc(billId));
      }
      tx.delete(_dependentsCollection.doc(dependentId));

      if (slotsToReturn > 0) {
        tx.update(
          _inventoryRef(user.estateId),
          {'available_cards': FieldValue.increment(slotsToReturn)},
        );
      }
    });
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
      // Filter to UIDs with registered devices, pass UID (not FCM token)
      // OneSignal.login(uid) is called on-device so external_id == UID
      final targetUids = allTokens
          .where((token) => token.uid == targetUserId)
          .map((token) => token.uid)
          .toSet()
          .toList();

      if (targetUids.isNotEmpty) {
        await pushRepo.sendOneSignalNotification(
          targetUids: targetUids,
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
      blockReasons['member_restriction'] =
          BlockReasonPriority.memberRestriction;
      await SafeFirestore.updateDoc(
        _db,
        _cardRequestsCollection.doc(requestId),
        {
          'is_active': false,
          'block_reasons': blockReasons,
        },
      );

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
          throw Exception(
              'Cannot unblock - not in unit. Contact your principal.');
        }
        if (blockReasons.containsKey('principal_blacklist')) {
          throw Exception('Cannot unblock - card is blacklisted by principal.');
        }
        if (blockReasons.containsKey('member_restriction')) {
          throw Exception('Cannot unblock - restricted by principal.');
        }
      }

      blockReasons.remove('member_restriction');

      bool newIsActive = (data['status'] == CardRequestStatus.issued) &&
          blockReasons.isEmpty &&
          !isBlacklisted;

      await SafeFirestore.updateDoc(
        _db,
        _cardRequestsCollection.doc(requestId),
        {
          'is_active': newIsActive,
          'block_reasons': blockReasons,
        },
      );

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
    blockReasons['principal_blacklist'] =
        BlockReasonPriority.principalBlacklist;

    await SafeFirestore.updateDoc(
      _db,
      _cardRequestsCollection.doc(requestId),
      {
        'is_active': false,
        'is_blacklisted': true,
        'block_reasons': blockReasons,
      },
    );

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

  // ── Card Waitlist ─────────────────────────────────────────────────────────

  /// Streams the current resident's waitlist entry for their estate.
  /// Returns null when no entry exists.
  Stream<CardWaitlistEntry?> watchMyWaitlistEntry() {
    final user = _currentUser;
    if (user == null) return Stream.value(null);
    final docId = '${user.estateId}_${user.uid}';
    return _db.collection(FP.cardWaitlist(_eId)).doc(docId).snapshots().map(
        (snap) => snap.exists ? CardWaitlistEntry.fromMap(snap.data()!) : null);
  }

  /// Registers (or updates) the current resident's interest in cards when sold out.
  /// IMPORTANT: preserves the original queue position when editing an existing entry.
  Future<void> submitWaitlistRequest({required int cardsNeeded}) async {
    final user = _currentUser;
    if (user == null) throw Exception('User not logged in');

    final docId = '${user.estateId}_${user.uid}';
    final ref = _db.collection(FP.cardWaitlist(_eId)).doc(docId);

    final existing = await ref.get();
    DateTime createdAt = DateTime.now();

    if (existing.exists && existing.data() != null) {
      final raw = existing.data()!['created_at'];
      if (raw is Timestamp) {
        createdAt = raw.toDate();
      }
    }

    final entry = CardWaitlistEntry(
      id: docId,
      estateId: user.estateId,
      residentId: user.uid,
      residentName: user.name,
      cardsNeeded: cardsNeeded,
      createdAt: createdAt,
    );

    await SafeFirestore.setDoc(_db, ref, entry.toMap());
  }

  /// Removes the current resident's waitlist entry.
  Future<void> removeWaitlistRequest() async {
    final user = _currentUser;
    if (user == null) throw Exception('User not logged in');
    final docId = '${user.estateId}_${user.uid}';
    await SafeFirestore.deleteDoc(
      _db,
      _db.collection(FP.cardWaitlist(_eId)).doc(docId),
    );
  }

  /// Streams the current resident's position in the waitlist (1-based).
  /// Returns null when the resident is not on the waitlist.
  Stream<int?> watchWaitlistPosition() {
    final user = _currentUser;
    if (user == null) return Stream.value(null);
    return _db
        .collection(FP.cardWaitlist(_eId))
        .where('estate_id', isEqualTo: user.estateId)
        .snapshots()
        .map((snap) {
      final entries = snap.docs
          .map((d) => CardWaitlistEntry.fromMap(d.data()))
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      final idx = entries.indexWhere((e) => e.residentId == user.uid);
      return idx < 0 ? null : idx + 1;
    });
  }
}
