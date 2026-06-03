// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Payment status states for a resident
enum PaymentStatusType {
  /// Resident is up to date with payments
  active,

  /// Resident is past due date but within grace period
  grace,

  /// Resident is past grace period - features are restricted
  restricted,

  /// Resident has no housing plan assigned yet (pending migration after estate
  /// moved to automated payments). Full access is granted; manager must
  /// migrate them via the Batch Migration screen to resolve.
  suspended,
}

/// Resident payment state model.
///
/// Tracks the payment status of a resident including:
/// - Current status (active/grace/restricted)
/// - Billing cycle dates
/// - Last payment information
/// - Whether the one-time bill has been paid
class ResidentPaymentStatus {
  /// The resident's user ID
  final String residentId;

  /// The estate ID this resident belongs to
  final String estateId;

  /// Current payment status
  final PaymentStatusType status;

  /// Start date of the current billing cycle
  final DateTime currentCycleStartDate;

  /// When the next payment is due
  final DateTime nextDueDate;

  /// When the last payment was confirmed (null if never paid)
  final DateTime? lastPaymentDate;

  /// Amount of the last payment (null if never paid)
  final int? lastPaymentAmount;

  /// Transaction reference from the payment gateway (opaque string)
  final String? lastTransactionRef;

  /// When the grace period ends (null if not in grace period)
  final DateTime? graceEndDate;

  /// Whether the one-time bill included in the first payment has been paid
  final bool oneTimeBillPaid;

  /// When this status was created
  final DateTime createdAt;

  /// When this status was last updated
  final DateTime? updatedAt;

  /// Remaining credit amount from a pro-rata plan transition.
  final int prorataCreditRemaining;

  /// Detailed note about how the pro-rata credit was calculated.
  final String? prorataCreditNote;

  /// Whether the pro-rata credit has been applied to a payment cycle.
  final bool prorataCreditApplied;

  ResidentPaymentStatus({
    required this.residentId,
    required this.estateId,
    required this.status,
    required this.currentCycleStartDate,
    required this.nextDueDate,
    this.lastPaymentDate,
    this.lastPaymentAmount,
    this.lastTransactionRef,
    this.graceEndDate,
    this.oneTimeBillPaid = false,
    required this.createdAt,
    this.updatedAt,
    this.prorataCreditRemaining = 0,
    this.prorataCreditNote,
    this.prorataCreditApplied = false,
  });

  ResidentPaymentStatus copyWith({
    String? residentId,
    String? estateId,
    PaymentStatusType? status,
    DateTime? currentCycleStartDate,
    DateTime? nextDueDate,
    DateTime? lastPaymentDate,
    int? lastPaymentAmount,
    String? lastTransactionRef,
    DateTime? graceEndDate,
    bool? oneTimeBillPaid,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? prorataCreditRemaining,
    String? prorataCreditNote,
    bool? prorataCreditApplied,
  }) {
    return ResidentPaymentStatus(
      residentId: residentId ?? this.residentId,
      estateId: estateId ?? this.estateId,
      status: status ?? this.status,
      currentCycleStartDate:
          currentCycleStartDate ?? this.currentCycleStartDate,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      lastPaymentDate: lastPaymentDate ?? this.lastPaymentDate,
      lastPaymentAmount: lastPaymentAmount ?? this.lastPaymentAmount,
      lastTransactionRef: lastTransactionRef ?? this.lastTransactionRef,
      graceEndDate: graceEndDate ?? this.graceEndDate,
      oneTimeBillPaid: oneTimeBillPaid ?? this.oneTimeBillPaid,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      prorataCreditRemaining:
          prorataCreditRemaining ?? this.prorataCreditRemaining,
      prorataCreditNote: prorataCreditNote ?? this.prorataCreditNote,
      prorataCreditApplied: prorataCreditApplied ?? this.prorataCreditApplied,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'resident_id': residentId,
      'estate_id': estateId,
      'status': status.name,
      'current_cycle_start_date': currentCycleStartDate,
      'next_due_date': nextDueDate,
      'last_payment_date': lastPaymentDate,
      'last_payment_amount': lastPaymentAmount,
      'last_transaction_ref': lastTransactionRef,
      'grace_end_date': graceEndDate,
      'one_time_bill_paid': oneTimeBillPaid,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'prorata_credit_remaining': prorataCreditRemaining,
      'prorata_credit_note': prorataCreditNote,
      'prorata_credit_applied': prorataCreditApplied,
    };
  }

  factory ResidentPaymentStatus.fromMap(Map<String, dynamic> map) {
    // Parse status enum
    PaymentStatusType parsedStatus = PaymentStatusType.active;
    if (map['status'] != null) {
      final statusStr = map['status'] as String;
      parsedStatus = PaymentStatusType.values.firstWhere(
        (e) => e.name == statusStr,
        orElse: () => PaymentStatusType.active,
      );
    }

    // Helper function to parse DateTime from Firestore
    DateTime? parseDateTime(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is String) return DateTime.parse(value);
      return null;
    }

    DateTime parseDateTimeRequired(dynamic value, DateTime fallback) {
      return parseDateTime(value) ?? fallback;
    }

    final now = DateTime.now();

    return ResidentPaymentStatus(
      residentId: map['resident_id'] as String,
      estateId: map['estate_id'] as String,
      status: parsedStatus,
      currentCycleStartDate:
          parseDateTimeRequired(map['current_cycle_start_date'], now),
      nextDueDate: parseDateTimeRequired(map['next_due_date'], now),
      lastPaymentDate: parseDateTime(map['last_payment_date']),
      lastPaymentAmount: map['last_payment_amount'] as int?,
      lastTransactionRef: map['last_transaction_ref'] as String?,
      graceEndDate: parseDateTime(map['grace_end_date']),
      oneTimeBillPaid: map['one_time_bill_paid'] as bool? ?? false,
      // Fallback to year 2000 for existing users so they see old bills
      createdAt: parseDateTimeRequired(map['created_at'], DateTime(2000)),
      updatedAt: parseDateTime(map['updated_at']),
      prorataCreditRemaining: map['prorata_credit_remaining'] as int? ?? 0,
      prorataCreditNote: map['prorata_credit_note'] as String?,
      prorataCreditApplied: map['prorata_credit_applied'] as bool? ?? false,
    );
  }

  String toJson() => json.encode(toMap());

  factory ResidentPaymentStatus.fromJson(String source) =>
      ResidentPaymentStatus.fromMap(
          json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'ResidentPaymentStatus(residentId: $residentId, estateId: $estateId, status: $status, nextDueDate: $nextDueDate)';
  }

  @override
  bool operator ==(covariant ResidentPaymentStatus other) {
    if (identical(this, other)) return true;

    return other.residentId == residentId &&
        other.estateId == estateId &&
        other.status == status &&
        other.currentCycleStartDate == currentCycleStartDate &&
        other.nextDueDate == nextDueDate &&
        other.lastPaymentDate == lastPaymentDate &&
        other.lastPaymentAmount == lastPaymentAmount &&
        other.lastTransactionRef == lastTransactionRef &&
        other.graceEndDate == graceEndDate &&
        other.oneTimeBillPaid == oneTimeBillPaid &&
        other.prorataCreditRemaining == prorataCreditRemaining &&
        other.prorataCreditNote == prorataCreditNote &&
        other.prorataCreditApplied == prorataCreditApplied;
  }

  @override
  int get hashCode {
    return residentId.hashCode ^
        estateId.hashCode ^
        status.hashCode ^
        currentCycleStartDate.hashCode ^
        nextDueDate.hashCode ^
        lastPaymentDate.hashCode ^
        lastPaymentAmount.hashCode ^
        lastTransactionRef.hashCode ^
        graceEndDate.hashCode ^
        oneTimeBillPaid.hashCode ^
        prorataCreditRemaining.hashCode ^
        prorataCreditNote.hashCode ^
        prorataCreditApplied.hashCode;
  }
}
