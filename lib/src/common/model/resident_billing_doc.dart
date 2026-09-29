import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';

/// Payment status states for a resident — mirrors the estate app enum.
enum PaymentStatusType {
  /// Resident is up to date with payments
  active,

  /// Resident is past due date but within grace period
  grace,

  /// Resident is past grace period — features are restricted
  restricted,

  /// Resident is suspended (e.g. unassigned plan after moving to automated payments)
  suspended,
}

class ResidentBillingDoc {
  final String billingType; // 'dues' or 'rent'
  final String residentId;
  final String estateId;
  final String? housingPlanId;
  final PaymentStatusType status;
  final BillingFrequency billingFrequency;
  final int gracePeriodDays;

  // Dues specific
  final int? duesAmount;
  final DateTime? nextDueDate;
  final bool oneTimeBillPaid;
  final List<String> unitMembers;

  // Rent specific
  final int? rentAmount;
  final DateTime? nextRentDueDate;

  // Pro-rata
  final int prorataCreditRemaining;
  final String? prorataCreditNote;
  final bool prorataCreditApplied;

  // Shared
  final DateTime? lastPaymentDate;
  final int? lastPaymentAmount;
  final String? lastTransactionRef;
  final DateTime createdAt;
  final DateTime? updatedAt;

  ResidentBillingDoc({
    required this.billingType,
    required this.residentId,
    required this.estateId,
    this.housingPlanId,
    this.status = PaymentStatusType.active,
    this.billingFrequency = BillingFrequency.monthly,
    required this.gracePeriodDays,
    this.duesAmount,
    this.nextDueDate,
    this.oneTimeBillPaid = false,
    this.unitMembers = const [],
    this.rentAmount,
    this.nextRentDueDate,
    this.prorataCreditRemaining = 0,
    this.prorataCreditNote,
    this.prorataCreditApplied = false,
    this.lastPaymentDate,
    this.lastPaymentAmount,
    this.lastTransactionRef,
    required this.createdAt,
    this.updatedAt,
  });

  bool get isDues => billingType == 'dues';
  bool get isRent => billingType == 'rent';
  DateTime? get effectiveNextDueDate => isDues ? nextDueDate : nextRentDueDate;

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'billing_type': billingType,
      'resident_id': residentId,
      'estate_id': estateId,
      'housing_plan_id': housingPlanId,
      'status': status.name,
      'billing_frequency': billingFrequency.name,
      'grace_period_days': gracePeriodDays,
      'prorata_credit_remaining': prorataCreditRemaining,
      'prorata_credit_note': prorataCreditNote,
      'prorata_credit_applied': prorataCreditApplied,
      'last_payment_date': lastPaymentDate,
      'last_payment_amount': lastPaymentAmount,
      'last_transaction_ref': lastTransactionRef,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };

    if (isDues) {
      map['dues_amount'] = duesAmount;
      map['next_due_date'] = nextDueDate;
      map['one_time_bill_paid'] = oneTimeBillPaid;
      map['unit_members'] = unitMembers;
    }

    if (isRent) {
      map['rent_amount'] = rentAmount;
      map['next_rent_due_date'] = nextRentDueDate;
    }

    return map;
  }

  factory ResidentBillingDoc.fromMap(Map<String, dynamic> map) {
    DateTime? parseDateTime(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    DateTime parseDateTimeRequired(dynamic value, DateTime fallback) {
      return parseDateTime(value) ?? fallback;
    }

    final now = DateTime.now();

    final statusStr = map['status'] as String? ?? 'active';
    final parsedStatus = PaymentStatusType.values.firstWhere(
      (e) => e.name == statusStr,
      orElse: () => PaymentStatusType.active,
    );

    final frequencyStr = map['billing_frequency'] as String? ?? 'monthly';
    final parsedFrequency = BillingFrequency.values.firstWhere(
      (e) => e.name == frequencyStr,
      orElse: () => BillingFrequency.monthly,
    );

    return ResidentBillingDoc(
      billingType: map['billing_type'] as String? ?? 'dues',
      residentId: map['resident_id'] as String,
      estateId: map['estate_id'] as String,
      housingPlanId: map['housing_plan_id'] as String?,
      status: parsedStatus,
      billingFrequency: parsedFrequency,
      gracePeriodDays: map['grace_period_days'] as int? ?? 0,
      duesAmount: (map['dues_amount'] as num?)?.toInt(),
      nextDueDate: parseDateTime(map['next_due_date']),
      oneTimeBillPaid: map['one_time_bill_paid'] as bool? ?? false,
      unitMembers: (map['unit_members'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      rentAmount: (map['rent_amount'] as num?)?.toInt(),
      nextRentDueDate: parseDateTime(map['next_rent_due_date']),
      prorataCreditRemaining: (map['prorata_credit_remaining'] as num?)?.toInt() ?? 0,
      prorataCreditNote: map['prorata_credit_note'] as String?,
      prorataCreditApplied: map['prorata_credit_applied'] as bool? ?? false,
      lastPaymentDate: parseDateTime(map['last_payment_date']),
      lastPaymentAmount: (map['last_payment_amount'] as num?)?.toInt(),
      lastTransactionRef: map['last_transaction_ref'] as String?,
      createdAt: parseDateTimeRequired(map['created_at'], now),
      updatedAt: parseDateTime(map['updated_at']),
    );
  }

  String toJson() => json.encode(toMap());

  factory ResidentBillingDoc.fromJson(String source) =>
      ResidentBillingDoc.fromMap(json.decode(source) as Map<String, dynamic>);
}
