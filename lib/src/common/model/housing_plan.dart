// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';

/// Estate-level rent template for a house type.
///
/// Instead of configuring rent per-resident, admins create plans
/// (e.g., "2-Bedroom Standard") and assign tenants to a plan.
/// Updates to a plan can propagate to all linked tenants.
///
/// Stored in Firestore at: `housing_plans/{planId}`
class HousingPlan {
  /// Auto-generated plan ID
  final String planId;

  /// The estate this plan belongs to
  final String estateId;

  /// Human-readable plan name, e.g., "2-Bedroom Standard"
  final String planName;

  /// Rent amount per billing cycle
  final int rentAmount;

  /// Billing frequency for this plan (default: annually)
  final BillingFrequency billingFrequency;

  /// Days after due date before restriction kicks in
  final int gracePeriodDays;

  /// When this plan was created
  final DateTime createdAt;

  /// When this plan was last updated
  final DateTime? updatedAt;

  HousingPlan({
    required this.planId,
    required this.estateId,
    required this.planName,
    required this.rentAmount,
    this.billingFrequency = BillingFrequency.annually,
    this.gracePeriodDays = 30,
    required this.createdAt,
    this.updatedAt,
  });

  HousingPlan copyWith({
    String? planId,
    String? estateId,
    String? planName,
    int? rentAmount,
    BillingFrequency? billingFrequency,
    int? gracePeriodDays,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HousingPlan(
      planId: planId ?? this.planId,
      estateId: estateId ?? this.estateId,
      planName: planName ?? this.planName,
      rentAmount: rentAmount ?? this.rentAmount,
      billingFrequency: billingFrequency ?? this.billingFrequency,
      gracePeriodDays: gracePeriodDays ?? this.gracePeriodDays,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'plan_id': planId,
      'estate_id': estateId,
      'plan_name': planName,
      'rent_amount': rentAmount,
      'billing_frequency': billingFrequency.name,
      'grace_period_days': gracePeriodDays,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory HousingPlan.fromMap(Map<String, dynamic> map) {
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

    final now = DateTime.now();

    return HousingPlan(
      planId: map['plan_id'] as String,
      estateId: map['estate_id'] as String,
      planName: map['plan_name'] as String? ?? 'Unnamed Plan',
      rentAmount: map['rent_amount'] as int? ?? 0,
      billingFrequency: parsedFrequency,
      gracePeriodDays: map['grace_period_days'] as int? ?? 30,
      createdAt: parseDateTimeRequired(map['created_at'], now),
      updatedAt: parseDateTime(map['updated_at']),
    );
  }

  String toJson() => json.encode(toMap());

  factory HousingPlan.fromJson(String source) =>
      HousingPlan.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'HousingPlan(planId: $planId, estateId: $estateId, planName: $planName, rentAmount: $rentAmount, billingFrequency: $billingFrequency, gracePeriodDays: $gracePeriodDays)';
  }

  @override
  bool operator ==(covariant HousingPlan other) {
    if (identical(this, other)) return true;

    return other.planId == planId &&
        other.estateId == estateId &&
        other.planName == planName &&
        other.rentAmount == rentAmount &&
        other.billingFrequency == billingFrequency &&
        other.gracePeriodDays == gracePeriodDays;
  }

  @override
  int get hashCode {
    return planId.hashCode ^
        estateId.hashCode ^
        planName.hashCode ^
        rentAmount.hashCode ^
        billingFrequency.hashCode ^
        gracePeriodDays.hashCode;
  }
}
