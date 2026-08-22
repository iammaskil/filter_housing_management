// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Target type for bills
enum BillTargetType {
  /// Bill applies to all residents in the estate
  all,

  /// Bill applies to specific residents only
  specific,

  /// Bill applies to residents on specific streets
  street,
}

/// Bill type that determines behavior and restrictions
enum BillType {
  /// One-time bill — must be paid to unlock features, always restricts, no expiry
  oneTime,

  /// Optional bill — has expiry, restriction is toggled per bill
  optional,
}

/// Bill model for one-time and optional charges.
///
/// Represents a charge that can be:
/// - One-time (always restricts features until paid, no expiry)
/// - Optional (may or may not restrict, has expiry date)
///
/// Bills can target all residents or specific residents.
class OneTimeBill {
  /// Unique identifier for the bill
  final String billId;

  /// The estate ID this bill belongs to
  final String estateId;

  /// Title of the bill
  final String title;

  /// Description/notes explaining why residents should pay
  final String? description;

  /// Amount in currency units (stored as int for precision)
  final int amount;

  /// Type of bill (oneTime or optional)
  final BillType billType;

  /// Whether this bill can cause feature restriction.
  /// Always true for oneTime bills, toggled per bill for optional bills.
  final bool canCauseRestriction;

  /// Grace period in days before restriction takes effect.
  /// Only applicable for optional bills with canCauseRestriction = true.
  final int? gracePeriodDays;

  /// Whether this bill targets all residents or specific ones
  final BillTargetType targetType;

  /// List of specific resident IDs (only used when targetType is specific)
  final List<String> targetResidentIds;

  /// List of specific street names (only used when targetType is street)
  final List<String> targetStreets;

  /// List of resident IDs who have paid this bill
  final List<String> paidByResidentIds;

  /// When this bill was created
  final DateTime createdAt;

  /// Optional due date for the bill
  final DateTime? dueDate;

  /// Optional expiry date after which the bill is no longer active/visible.
  /// Only used for optional bills. One-time bills never expire.
  final DateTime? expiryDate;

  /// Optional ID of the facility maintenance ticket/complaint that triggered this bill
  final String? linkedComplaintId;

  OneTimeBill({
    required this.billId,
    required this.estateId,
    required this.title,
    this.description,
    required this.amount,
    required this.billType,
    bool? canCauseRestriction,
    this.gracePeriodDays,
    required this.targetType,
    List<String>? targetResidentIds,
    List<String>? targetStreets,
    List<String>? paidByResidentIds,
    required this.createdAt,
    this.dueDate,
    this.expiryDate,
    this.linkedComplaintId,
  })  : targetResidentIds = targetResidentIds ?? [],
        targetStreets = targetStreets ?? [],
        paidByResidentIds = paidByResidentIds ?? [],
        // One-time bills always cause restriction; optional bills use the provided value
        canCauseRestriction = billType == BillType.oneTime
            ? true
            : (canCauseRestriction ?? false);

  /// Whether this bill is a one-time bill (convenience getter)
  bool get isOneTime => billType == BillType.oneTime;

  /// Whether this bill is optional (convenience getter)
  bool get isOptional => billType == BillType.optional;

  /// Whether this bill is for an access card request
  bool get isAccessCard => title.toLowerCase().startsWith('access card');

  /// Whether this bill has expired (only optional bills can expire)
  bool get isExpired {
    if (expiryDate == null) return false;
    return DateTime.now().isAfter(expiryDate!);
  }

  /// Whether this bill is still active (not expired)
  bool get isActive => !isExpired;

  /// Checks if a specific resident has paid this bill
  bool isPaidByResident(String residentId) {
    return paidByResidentIds.contains(residentId);
  }

  /// Checks if this bill applies to a specific resident
  bool appliesToResident({required String residentId, String? streetName}) {
    if (targetType == BillTargetType.all) return true;

    if (targetType == BillTargetType.street) {
      if (streetName == null) return false;
      return targetStreets.contains(streetName);
    }

    return targetResidentIds.contains(residentId);
  }

  /// Checks if this bill is unpaid and restricting for a specific resident
  bool isUnpaidRestrictingForResident({
    required String residentId,
    String? streetName,
    DateTime? residentJoinDate,
  }) {
    if (!canCauseRestriction) return false;
    if (!appliesToResident(residentId: residentId, streetName: streetName)) {
      return false;
    }

    // Check if bill was created before resident joined (optional feature)
    // If residentJoinDate is provided, and bill created BEFORE join date,
    // we might want to skip it.
    // However, user requirement "Filter Optional Bills by Join Date"
    // was about VISIBILITY. Use your judgment if it applies to RESTRICTION too.
    // For now, let's strictly follow the visibility logic:
    // if it's not visible, it shouldn't restrict.
    if (residentJoinDate != null && createdAt.isBefore(residentJoinDate)) {
      return false;
    }

    if (isExpired) return false;
    return !isPaidByResident(residentId);
  }

  /// Backward-compat alias
  bool isUnpaidMandatoryForResident(String residentId) =>
      isUnpaidRestrictingForResident(residentId: residentId);

  /// Whether this bill is mandatory (backward-compat: maps to isOneTime)
  bool get isMandatory => isOneTime;

  OneTimeBill copyWith({
    String? billId,
    String? estateId,
    String? title,
    String? description,
    int? amount,
    BillType? billType,
    bool? canCauseRestriction,
    int? gracePeriodDays,
    BillTargetType? targetType,
    List<String>? targetResidentIds,
    List<String>? targetStreets,
    List<String>? paidByResidentIds,
    DateTime? createdAt,
    DateTime? dueDate,
    DateTime? expiryDate,
    String? linkedComplaintId,
  }) {
    return OneTimeBill(
      billId: billId ?? this.billId,
      estateId: estateId ?? this.estateId,
      title: title ?? this.title,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      billType: billType ?? this.billType,
      canCauseRestriction: canCauseRestriction ?? this.canCauseRestriction,
      gracePeriodDays: gracePeriodDays ?? this.gracePeriodDays,
      targetType: targetType ?? this.targetType,
      targetResidentIds: targetResidentIds ?? this.targetResidentIds,
      targetStreets: targetStreets ?? this.targetStreets,
      paidByResidentIds: paidByResidentIds ?? this.paidByResidentIds,
      createdAt: createdAt ?? this.createdAt,
      dueDate: dueDate ?? this.dueDate,
      expiryDate: expiryDate ?? this.expiryDate,
      linkedComplaintId: linkedComplaintId ?? this.linkedComplaintId,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'bill_id': billId,
      'estate_id': estateId,
      'title': title,
      'description': description,
      'amount': amount,
      'bill_type': billType.name,
      'can_cause_restriction': canCauseRestriction,
      'grace_period_days': gracePeriodDays,
      // Keep is_mandatory for backward compatibility
      'is_mandatory': isOneTime,
      'target_type': targetType.name,
      'target_resident_ids': targetResidentIds,
      'target_streets': targetStreets,
      'paid_by_resident_ids': paidByResidentIds,
      'created_at': createdAt,
      'due_date': dueDate,
      'expiry_date': expiryDate,
      'linked_complaint_id': linkedComplaintId,
    };
  }

  factory OneTimeBill.fromMap(Map<String, dynamic> map) {
    // Parse target type enum
    BillTargetType parsedTargetType = BillTargetType.all;
    if (map['target_type'] != null) {
      final targetTypeStr = map['target_type'] as String;
      parsedTargetType = BillTargetType.values.firstWhere(
        (e) => e.name == targetTypeStr,
        orElse: () => BillTargetType.all,
      );
    }

    // Parse bill type enum with backward compatibility
    BillType parsedBillType = BillType.optional;
    if (map['bill_type'] != null) {
      final billTypeStr = map['bill_type'] as String;
      // Handle old 'mandatory' → new 'oneTime'
      if (billTypeStr == 'mandatory') {
        parsedBillType = BillType.oneTime;
      } else {
        parsedBillType = BillType.values.firstWhere(
          (e) => e.name == billTypeStr,
          orElse: () => BillType.optional,
        );
      }
    } else if (map['is_mandatory'] != null) {
      // Backward compatibility: convert old is_mandatory boolean
      parsedBillType =
          (map['is_mandatory'] as bool) ? BillType.oneTime : BillType.optional;
    }

    // Helper function to parse DateTime from Firestore
    DateTime? parseDateTime(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is String) return DateTime.parse(value);
      return null;
    }

    // Parse target resident IDs
    List<String> targetIds = [];
    if (map['target_resident_ids'] != null) {
      targetIds =
          List<String>.from(map['target_resident_ids'] as List<dynamic>);
    }

    // Parse target streets
    List<String> targetStreetsList = [];
    if (map['target_streets'] != null) {
      targetStreetsList =
          List<String>.from(map['target_streets'] as List<dynamic>);
    }

    // Parse paid by resident IDs
    List<String> paidByIds = [];
    if (map['paid_by_resident_ids'] != null) {
      paidByIds =
          List<String>.from(map['paid_by_resident_ids'] as List<dynamic>);
    }

    return OneTimeBill(
      billId: map['bill_id'] as String,
      estateId: map['estate_id'] as String,
      title: map['title'] as String,
      description: map['description'] as String?,
      amount: map['amount'] as int? ?? 0,
      billType: parsedBillType,
      canCauseRestriction: map['can_cause_restriction'] as bool?,
      gracePeriodDays: map['grace_period_days'] as int?,
      targetType: parsedTargetType,
      targetResidentIds: targetIds,
      targetStreets: targetStreetsList,
      paidByResidentIds: paidByIds,
      createdAt: parseDateTime(map['created_at']) ?? DateTime.now(),
      dueDate: parseDateTime(map['due_date']),
      expiryDate: parseDateTime(map['expiry_date']),
      linkedComplaintId: map['linked_complaint_id'] as String?,
    );
  }

  String toJson() => json.encode(toMap());

  factory OneTimeBill.fromJson(String source) =>
      OneTimeBill.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'OneTimeBill(billId: $billId, title: $title, amount: $amount, billType: $billType, canCauseRestriction: $canCauseRestriction, linkedComplaintId: $linkedComplaintId)';
  }

  @override
  bool operator ==(covariant OneTimeBill other) {
    if (identical(this, other)) return true;

    return other.billId == billId &&
        other.estateId == estateId &&
        other.title == title &&
        other.description == description &&
        other.amount == amount &&
        other.billType == billType &&
        other.canCauseRestriction == canCauseRestriction &&
        other.targetType == targetType &&
        listEquals(other.targetResidentIds, targetResidentIds) &&
        listEquals(other.targetStreets, targetStreets) &&
        listEquals(other.paidByResidentIds, paidByResidentIds) &&
        other.linkedComplaintId == linkedComplaintId;
  }

  @override
  int get hashCode {
    return billId.hashCode ^
        estateId.hashCode ^
        title.hashCode ^
        description.hashCode ^
        amount.hashCode ^
        billType.hashCode ^
        canCauseRestriction.hashCode ^
        targetType.hashCode ^
        targetResidentIds.hashCode ^
        targetStreets.hashCode ^
        paidByResidentIds.hashCode ^
        linkedComplaintId.hashCode;
  }
}

