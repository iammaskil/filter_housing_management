import 'package:cloud_firestore/cloud_firestore.dart';

/// Status constants for access card requests.
class CardRequestStatus {
  static const String pendingPayment = 'pending_payment';
  static const String pendingApproval = 'pending_approval';
  static const String approved = 'approved';
  static const String rejected = 'rejected';
  static const String paid = 'paid';
  static const String issued = 'issued';
  static const String expired = 'expired';
}

/// Block reason priorities (higher number = higher priority).
/// Used to determine which reason to display when multiple blocks exist.
class BlockReasonPriority {
  static const int noLongerInUnit = 1000; // System-level (highest priority)
  static const int notInUnit = 900; // System-level
  static const int principalBlacklist = 500; // Principal action
  static const int memberRestriction = 400; // Principal restriction
  static const int other = 0; // Default/other
}

/// Model representing a request for a physical access card.
class AccessCardRequest {
  final String id;
  final String principalResidentId;
  final String estateId;
  final String targetId; // Dependent ID, Member ID, or Principal's own ID
  final String targetName;
  final String targetType; // 'principal', 'member', or 'dependent'
  final String status; // See [CardRequestStatus]
  final String requestedBy; // 'principal' or 'member'
  final DateTime createdAt;

  /// The bill ID linked to this card request (for payment tracking).
  final String? billId;

  /// Payment status: 'unpaid' or 'paid'.
  final String paymentStatus;

  /// The principal's resident ID — used as the main identifier on the card.
  /// For members and dependents, this is still the principal's ID.
  final String residentId;

  /// NFC UID written by estate management after issuance.
  final String? nfcUid;

  /// Date the card was physically issued.
  final DateTime? issueDate;

  /// When the pending-payment window expires (2 hours after request).
  /// Null if the estate inventory system is not active.
  final DateTime? expiresAt;

  /// Whether the card is currently active (issued, not blocked, not blacklisted).
  bool get isActive => status == CardRequestStatus.issued && !isBlocked && !isBlacklisted;

  /// Whether the card is permanently blacklisted (manually by principal).
  final bool isBlacklisted;

  /// Map of blocking reasons to their priorities.
  /// Keys: 'no_longer_in_unit', 'principal_blacklist', etc.
  /// Values: priority integers for sorting.
  /// Empty map means no active blocks (card is usable).
  final Map<String, int> blockReasons;

  AccessCardRequest({
    required this.id,
    required this.principalResidentId,
    required this.estateId,
    required this.targetId,
    required this.targetName,
    required this.targetType,
    required this.status,
    required this.requestedBy,
    required this.createdAt,
    this.billId,
    this.paymentStatus = 'unpaid',
    required this.residentId,
    this.nfcUid,
    this.issueDate,
    this.expiresAt,

    this.isBlacklisted = false,
    Map<String, int>? blockReasons,
  }) : blockReasons = blockReasons ?? {};

  /// Whether the card has any active blocks.
  bool get isBlocked => blockReasons.isNotEmpty;

  /// Get the primary (highest priority) block reason.
  String? get primaryBlockReason {
    if (blockReasons.isEmpty) return null;
    final entries = blockReasons.entries.toList();
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries.first.key;
  }

  /// Get the primary block reason in user-friendly format.
  String? get primaryBlockReasonDisplay {
    final reason = primaryBlockReason;
    if (reason == null) return null;

    switch (reason) {
      case 'no_longer_in_unit':
        return 'No longer in unit';
      case 'principal_blacklist':
        return 'Blacklisted by principal';
      case 'member_restriction':
        return 'Restricted by principal';
      default:
        return 'Blocked';
    }
  }

  AccessCardRequest copyWith({
    String? id,
    String? principalResidentId,
    String? estateId,
    String? targetId,
    String? targetName,
    String? targetType,
    String? status,
    String? requestedBy,
    DateTime? createdAt,
    String? billId,
    String? paymentStatus,
    String? residentId,
    String? nfcUid,
    DateTime? issueDate,
    DateTime? expiresAt,

    bool? isBlacklisted,
    Map<String, int>? blockReasons,
  }) {
    return AccessCardRequest(
      id: id ?? this.id,
      principalResidentId: principalResidentId ?? this.principalResidentId,
      estateId: estateId ?? this.estateId,
      targetId: targetId ?? this.targetId,
      targetName: targetName ?? this.targetName,
      targetType: targetType ?? this.targetType,
      status: status ?? this.status,
      requestedBy: requestedBy ?? this.requestedBy,
      createdAt: createdAt ?? this.createdAt,
      billId: billId ?? this.billId,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      residentId: residentId ?? this.residentId,
      nfcUid: nfcUid ?? this.nfcUid,
      issueDate: issueDate ?? this.issueDate,
      expiresAt: expiresAt ?? this.expiresAt,

      isBlacklisted: isBlacklisted ?? this.isBlacklisted,
      blockReasons: blockReasons ?? this.blockReasons,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'principal_resident_id': principalResidentId,
      'estate_id': estateId,
      'target_id': targetId,
      'target_name': targetName,
      'target_type': targetType,
      'status': status,
      'requested_by': requestedBy,
      'created_at': createdAt,
      'bill_id': billId,
      'payment_status': paymentStatus,
      'resident_id': residentId,
      'nfc_uid': nfcUid,
      'issue_date': issueDate,
      'expires_at': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
      'is_active': isActive,
      'is_blacklisted': isBlacklisted,
      'block_reasons': blockReasons,
    };
  }

  factory AccessCardRequest.fromMap(Map<String, dynamic> map) {
    // Parse block_reasons with type safety
    Map<String, int> parsedBlockReasons = {};
    if (map['block_reasons'] is Map) {
      map['block_reasons'].forEach((key, value) {
        parsedBlockReasons[key as String] = value as int;
      });
    }

    return AccessCardRequest(
      id: map['id'] as String,
      principalResidentId: map['principal_resident_id'] as String,
      estateId: map['estate_id'] as String,
      targetId: map['target_id'] as String,
      targetName: map['target_name'] as String,
      targetType: map['target_type'] as String,
      status: map['status'] as String,
      requestedBy: map['requested_by'] as String? ?? 'principal',
      createdAt: map['created_at'] != null
          ? (map['created_at'] as Timestamp).toDate()
          : DateTime.now(),
      billId: map['bill_id'] as String?,
      paymentStatus: map['payment_status'] as String? ?? 'unpaid',
      residentId: map['resident_id'] as String? ??
          map['principal_resident_id'] as String,
      nfcUid: map['nfc_uid'] as String?,
      issueDate: map['issue_date'] != null
          ? (map['issue_date'] as Timestamp).toDate()
          : null,
      expiresAt: map['expires_at'] != null
          ? (map['expires_at'] as Timestamp).toDate()
          : null,

      isBlacklisted: map['is_blacklisted'] as bool? ?? false,
      blockReasons: parsedBlockReasons,
    );
  }
}
