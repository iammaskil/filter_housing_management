// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';

class PropertyFeature {
  final String name;
  final int count;

  PropertyFeature({required this.name, required this.count});

  Map<String, dynamic> toMap() => {'name': name, 'count': count};

  factory PropertyFeature.fromMap(Map<String, dynamic> map) {
    return PropertyFeature(
      name: map['name'] as String? ?? '',
      count: map['count'] as int? ?? 1,
    );
  }

  @override
  bool operator ==(covariant PropertyFeature other) {
    if (identical(this, other)) return true;
    return other.name == name && other.count == count;
  }

  @override
  int get hashCode => name.hashCode ^ count.hashCode;
}

/// Estate-level billing plan that can carry dues, rent, or both.
///
/// Admins create plans (e.g., "2-Bedroom Standard") and assign residents.
/// Owners can be assigned plans that have dues only.
/// Tenants can be assigned plans that have rent (and optionally dues too).
///
/// Stored in Firestore at: `housing_plans/{planId}`
class HousingPlan {
  /// Auto-generated plan ID
  final String planId;

  /// The estate this plan belongs to
  final String estateId;

  /// Human-readable plan name, e.g., "2-Bedroom Standard"
  final String planName;

  // ── Property Details ─────────────────────────────────────────────────────

  /// Type of property, e.g., "Bungalow", "Duplex", "Penthouse"
  final String propertyType;

  /// Number of bedrooms
  final int bedroomCount;

  /// Number of bathrooms
  final int bathroomCount;

  /// Extra features like ACs, Guest Toilets
  final List<PropertyFeature> extraFeatures;

  // ── Dues Fields ──────────────────────────────────────────────────────────

  /// Periodic dues amount per billing cycle (0 = no dues on this plan)
  final int duesAmount;

  /// Billing frequency for dues
  final BillingFrequency duesFrequency;

  /// Grace period days after dues due-date before restriction kicks in
  final int duesGracePeriodDays;

  // ── Rent Fields ──────────────────────────────────────────────────────────

  /// Rent amount per billing cycle (null = no rent on this plan)
  final int? rentAmount;

  /// Billing frequency for rent (null = no rent)
  final BillingFrequency? rentFrequency;

  /// Grace period days after rent due-date before restriction kicks in
  final int? rentGracePeriodDays;

  // ── Shared Config ────────────────────────────────────────────────────────

  /// When true, dues and rent share the same frequency/cycle as [duesFrequency].
  /// The [rentFrequency] field is ignored when this is true.
  final bool mergeFrequencies;

  /// When this plan was created
  final DateTime createdAt;

  /// When this plan was last updated
  final DateTime? updatedAt;

  HousingPlan({
    required this.planId,
    required this.estateId,
    required this.planName,
    this.propertyType = 'Standard',
    this.bedroomCount = 0,
    this.bathroomCount = 0,
    this.extraFeatures = const [],
    this.duesAmount = 0,
    this.duesFrequency = BillingFrequency.monthly,
    this.duesGracePeriodDays = 7,
    this.rentAmount,
    this.rentFrequency,
    this.rentGracePeriodDays,
    this.mergeFrequencies = false,
    required this.createdAt,
    this.updatedAt,
  });

  // ── Computed Helpers ─────────────────────────────────────────────────────

  /// Whether this plan has rent configured
  bool get hasRent => rentAmount != null && rentAmount! > 0;

  /// Whether this plan has dues configured
  bool get hasDues => duesAmount > 0;

  /// The effective rent frequency: uses duesFrequency when [mergeFrequencies] is true
  BillingFrequency get effectiveRentFrequency =>
      mergeFrequencies ? duesFrequency : (rentFrequency ?? BillingFrequency.annually);

  /// The effective rent grace period
  int get effectiveRentGracePeriodDays =>
      mergeFrequencies ? duesGracePeriodDays : (rentGracePeriodDays ?? 30);

  HousingPlan copyWith({
    String? planId,
    String? estateId,
    String? planName,
    String? propertyType,
    int? bedroomCount,
    int? bathroomCount,
    List<PropertyFeature>? extraFeatures,
    int? duesAmount,
    BillingFrequency? duesFrequency,
    int? duesGracePeriodDays,
    int? rentAmount,
    BillingFrequency? rentFrequency,
    int? rentGracePeriodDays,
    bool? mergeFrequencies,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HousingPlan(
      planId: planId ?? this.planId,
      estateId: estateId ?? this.estateId,
      planName: planName ?? this.planName,
      propertyType: propertyType ?? this.propertyType,
      bedroomCount: bedroomCount ?? this.bedroomCount,
      bathroomCount: bathroomCount ?? this.bathroomCount,
      extraFeatures: extraFeatures ?? this.extraFeatures,
      duesAmount: duesAmount ?? this.duesAmount,
      duesFrequency: duesFrequency ?? this.duesFrequency,
      duesGracePeriodDays: duesGracePeriodDays ?? this.duesGracePeriodDays,
      rentAmount: rentAmount ?? this.rentAmount,
      rentFrequency: rentFrequency ?? this.rentFrequency,
      rentGracePeriodDays: rentGracePeriodDays ?? this.rentGracePeriodDays,
      mergeFrequencies: mergeFrequencies ?? this.mergeFrequencies,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'plan_id': planId,
      'estate_id': estateId,
      'plan_name': planName,
      'property_type': propertyType,
      'bedroom_count': bedroomCount,
      'bathroom_count': bathroomCount,
      'extra_features': extraFeatures.map((x) => x.toMap()).toList(),
      'dues_amount': duesAmount,
      'dues_frequency': duesFrequency.name,
      'dues_grace_period_days': duesGracePeriodDays,
      'rent_amount': rentAmount,
      'rent_frequency': rentFrequency?.name,
      'rent_grace_period_days': rentGracePeriodDays,
      'merge_frequencies': mergeFrequencies,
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

    BillingFrequency parseFrequency(dynamic raw, BillingFrequency fallback) {
      if (raw == null) return fallback;
      return BillingFrequency.values.firstWhere(
        (e) => e.name == raw,
        orElse: () => fallback,
      );
    }

    // ── Dues ─────────────────────────────────────────────────────────────
    final duesAmount = (map['dues_amount'] as num?)?.toInt() ?? 0;
    final duesFrequency = parseFrequency(map['dues_frequency'], BillingFrequency.monthly);
    final duesGracePeriodDays = (map['dues_grace_period_days'] as num?)?.toInt() ?? 7;

    // ── Rent ──────────────────────────────────────────────────────────────
    // Backward-compatible: old plans stored rent under 'rent_amount' / 'billing_frequency'
    final rawRentAmount = map['rent_amount'] as num?;
    final int? rentAmount = rawRentAmount?.toInt();

    // Old field was 'billing_frequency' → now 'rent_frequency'
    final rentFrequencyRaw = map['rent_frequency'] ?? map['billing_frequency'];
    final BillingFrequency? rentFrequency =
        rentAmount != null && rentAmount > 0
            ? parseFrequency(rentFrequencyRaw, BillingFrequency.annually)
            : null;

    // Old field was 'grace_period_days' → now 'rent_grace_period_days'
    final rentGracePeriodRaw = map['rent_grace_period_days'] ?? map['grace_period_days'];
    final int? rentGracePeriodDays =
        rentAmount != null && rentAmount > 0
            ? ((rentGracePeriodRaw as num?)?.toInt() ?? 30)
            : null;

    final now = DateTime.now();

    return HousingPlan(
      planId: map['plan_id'] as String,
      estateId: map['estate_id'] as String,
      planName: map['plan_name'] as String? ?? 'Unnamed Plan',
      propertyType: map['property_type'] as String? ?? 'Standard',
      bedroomCount: (map['bedroom_count'] as num?)?.toInt() ?? 0,
      bathroomCount: (map['bathroom_count'] as num?)?.toInt() ?? 0,
      extraFeatures: map['extra_features'] != null
          ? List<PropertyFeature>.from((map['extra_features'] as List).map(
              (x) => PropertyFeature.fromMap(x as Map<String, dynamic>)))
          : [],
      duesAmount: duesAmount,
      duesFrequency: duesFrequency,
      duesGracePeriodDays: duesGracePeriodDays,
      rentAmount: rentAmount,
      rentFrequency: rentFrequency,
      rentGracePeriodDays: rentGracePeriodDays,
      mergeFrequencies: map['merge_frequencies'] as bool? ?? false,
      createdAt: parseDateTimeRequired(map['created_at'], now),
      updatedAt: parseDateTime(map['updated_at']),
    );
  }

  String toJson() => json.encode(toMap());

  factory HousingPlan.fromJson(String source) =>
      HousingPlan.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'HousingPlan(planId: $planId, planName: $planName, duesAmount: $duesAmount, '
        'rentAmount: $rentAmount, hasDues: $hasDues, hasRent: $hasRent)';
  }

  @override
  bool operator ==(covariant HousingPlan other) {
    if (identical(this, other)) return true;
    return other.planId == planId &&
        other.estateId == estateId &&
        other.planName == planName &&
        other.duesAmount == duesAmount &&
        other.duesFrequency == duesFrequency &&
        other.rentAmount == rentAmount &&
        other.rentFrequency == rentFrequency &&
        other.mergeFrequencies == mergeFrequencies;
  }

  @override
  int get hashCode {
    return planId.hashCode ^
        estateId.hashCode ^
        planName.hashCode ^
        duesAmount.hashCode ^
        duesFrequency.hashCode ^
        rentAmount.hashCode ^
        rentFrequency.hashCode ^
        mergeFrequencies.hashCode;
  }
}
