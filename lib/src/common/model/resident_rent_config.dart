// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';

/// Per-resident rent configuration and status (read-only for residents).
///
/// Unlike periodic dues (one amount for the whole estate), rent varies
/// per house/unit. Each tenant gets their own rent config document.
///
/// Stored in Firestore at: `resident_rent/{residentId}`
class ResidentRentConfig {
  /// The tenant's user ID
  final String residentId;

  /// The estate ID this tenant belongs to
  final String estateId;

  /// The housing plan this tenant is assigned to
  final String housingPlanId;

  /// Rent amount per billing cycle in currency units
  final int rentAmount;

  /// How often rent is billed (reuses the same enum as periodic dues)
  final BillingFrequency billingFrequency;

  /// Number of days grace period after due date before restriction
  final int gracePeriodDays;

  /// When the lease/rent period started
  final DateTime rentStartDate;

  /// When the next rent payment is due
  final DateTime nextRentDueDate;

  /// Current rent payment status
  final PaymentStatusType status;

  /// When the last rent payment was confirmed (null if never paid)
  final DateTime? lastPaymentDate;

  /// Amount of the last rent payment (null if never paid)
  final int? lastPaymentAmount;

  /// Transaction reference for the last rent payment
  final String? lastTransactionRef;

  /// When this config was created
  final DateTime createdAt;

  /// When this config was last updated
  final DateTime? updatedAt;

  /// Remaining credit amount from a pro-rata plan transition.
  final int prorataCreditRemaining;

  /// Detailed note about how the pro-rata credit was calculated.
  final String? prorataCreditNote;

  /// Whether the pro-rata credit has been applied to a payment cycle.
  final bool prorataCreditApplied;

  ResidentRentConfig({
    required this.residentId,
    required this.estateId,
    required this.housingPlanId,
    required this.rentAmount,
    this.billingFrequency = BillingFrequency.annually,
    required this.gracePeriodDays,
    required this.rentStartDate,
    required this.nextRentDueDate,
    this.status = PaymentStatusType.active,
    this.lastPaymentDate,
    this.lastPaymentAmount,
    this.lastTransactionRef,
    required this.createdAt,
    this.updatedAt,
    this.prorataCreditRemaining = 0,
    this.prorataCreditNote,
    this.prorataCreditApplied = false,
  });

  /// Whether this tenant is currently restricted due to unpaid rent
  bool get isRestricted => status == PaymentStatusType.restricted;

  /// Whether this tenant is in the rent grace period
  bool get isInGracePeriod => status == PaymentStatusType.grace;

  ResidentRentConfig copyWith({
    String? residentId,
    String? estateId,
    String? housingPlanId,
    int? rentAmount,
    BillingFrequency? billingFrequency,
    int? gracePeriodDays,
    DateTime? rentStartDate,
    DateTime? nextRentDueDate,
    PaymentStatusType? status,
    DateTime? lastPaymentDate,
    int? lastPaymentAmount,
    String? lastTransactionRef,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? prorataCreditRemaining,
    String? prorataCreditNote,
    bool? prorataCreditApplied,
  }) {
    return ResidentRentConfig(
      residentId: residentId ?? this.residentId,
      estateId: estateId ?? this.estateId,
      housingPlanId: housingPlanId ?? this.housingPlanId,
      rentAmount: rentAmount ?? this.rentAmount,
      billingFrequency: billingFrequency ?? this.billingFrequency,
      gracePeriodDays: gracePeriodDays ?? this.gracePeriodDays,
      rentStartDate: rentStartDate ?? this.rentStartDate,
      nextRentDueDate: nextRentDueDate ?? this.nextRentDueDate,
      status: status ?? this.status,
      lastPaymentDate: lastPaymentDate ?? this.lastPaymentDate,
      lastPaymentAmount: lastPaymentAmount ?? this.lastPaymentAmount,
      lastTransactionRef: lastTransactionRef ?? this.lastTransactionRef,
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
      'housing_plan_id': housingPlanId,
      'rent_amount': rentAmount,
      'billing_frequency': billingFrequency.name,
      'grace_period_days': gracePeriodDays,
      'rent_start_date': rentStartDate,
      'next_rent_due_date': nextRentDueDate,
      'status': status.name,
      'last_payment_date': lastPaymentDate,
      'last_payment_amount': lastPaymentAmount,
      'last_transaction_ref': lastTransactionRef,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'prorata_credit_remaining': prorataCreditRemaining,
      'prorata_credit_note': prorataCreditNote,
      'prorata_credit_applied': prorataCreditApplied,
    };
  }

  factory ResidentRentConfig.fromMap(Map<String, dynamic> map) {
    // Helper to parse DateTime from Firestore
    DateTime? parseDateTime(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is String) return DateTime.parse(value);
      return null;
    }

    DateTime parseDateTimeRequired(dynamic value, DateTime fallback) {
      return parseDateTime(value) ?? fallback;
    }

    // Parse billing frequency
    BillingFrequency parsedFrequency = BillingFrequency.annually;
    if (map['billing_frequency'] != null) {
      final frequencyStr = map['billing_frequency'] as String;
      parsedFrequency = BillingFrequency.values.firstWhere(
        (e) => e.name == frequencyStr,
        orElse: () => BillingFrequency.annually,
      );
    }

    // Parse status
    PaymentStatusType parsedStatus = PaymentStatusType.active;
    if (map['status'] != null) {
      final statusStr = map['status'] as String;
      parsedStatus = PaymentStatusType.values.firstWhere(
        (e) => e.name == statusStr,
        orElse: () => PaymentStatusType.active,
      );
    }

    final now = DateTime.now();

    return ResidentRentConfig(
      residentId: map['resident_id'] as String,
      estateId: map['estate_id'] as String,
      housingPlanId: map['housing_plan_id'] as String? ?? '',
      rentAmount: map['rent_amount'] as int? ?? 0,
      billingFrequency: parsedFrequency,
      gracePeriodDays: map['grace_period_days'] as int? ?? 30,
      rentStartDate: parseDateTimeRequired(map['rent_start_date'], now),
      nextRentDueDate: parseDateTimeRequired(map['next_rent_due_date'], now),
      status: parsedStatus,
      lastPaymentDate: parseDateTime(map['last_payment_date']),
      lastPaymentAmount: map['last_payment_amount'] as int?,
      lastTransactionRef: map['last_transaction_ref'] as String?,
      createdAt: parseDateTimeRequired(map['created_at'], now),
      updatedAt: parseDateTime(map['updated_at']),
      prorataCreditRemaining: map['prorata_credit_remaining'] as int? ?? 0,
      prorataCreditNote: map['prorata_credit_note'] as String?,
      prorataCreditApplied: map['prorata_credit_applied'] as bool? ?? false,
    );
  }

  String toJson() => json.encode(toMap());

  factory ResidentRentConfig.fromJson(String source) =>
      ResidentRentConfig.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'ResidentRentConfig(residentId: $residentId, estateId: $estateId, rentAmount: $rentAmount, billingFrequency: $billingFrequency, status: $status, nextRentDueDate: $nextRentDueDate)';
  }

  @override
  bool operator ==(covariant ResidentRentConfig other) {
    if (identical(this, other)) return true;

    return other.residentId == residentId &&
        other.estateId == estateId &&
        other.rentAmount == rentAmount &&
        other.billingFrequency == billingFrequency &&
        other.gracePeriodDays == gracePeriodDays &&
        other.rentStartDate == rentStartDate &&
        other.nextRentDueDate == nextRentDueDate &&
        other.status == status &&
        other.lastPaymentDate == lastPaymentDate &&
        other.lastPaymentAmount == lastPaymentAmount &&
        other.prorataCreditRemaining == prorataCreditRemaining &&
        other.prorataCreditNote == prorataCreditNote &&
        other.prorataCreditApplied == prorataCreditApplied;
  }

  @override
  int get hashCode {
    return residentId.hashCode ^
        estateId.hashCode ^
        rentAmount.hashCode ^
        billingFrequency.hashCode ^
        gracePeriodDays.hashCode ^
        rentStartDate.hashCode ^
        nextRentDueDate.hashCode ^
        status.hashCode ^
        lastPaymentDate.hashCode ^
        lastPaymentAmount.hashCode ^
        prorataCreditRemaining.hashCode ^
        prorataCreditNote.hashCode ^
        prorataCreditApplied.hashCode;
  }
}
