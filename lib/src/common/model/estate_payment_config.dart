// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Billing frequency options for estate dues
enum BillingFrequency {
  /// Monthly billing (every month)
  monthly,

  /// Bi-monthly billing (every 2 months)
  biMonthly,

  /// Quarterly billing (every 3 months)
  quarterly,

  /// Semi-annual billing (every 6 months)
  semiAnnually,

  /// Annual billing (once per year)
  annually,
}

/// Extension to get the number of months for each billing frequency
extension BillingFrequencyExtension on BillingFrequency {
  /// Returns the number of months between billing cycles
  int get months {
    switch (this) {
      case BillingFrequency.monthly:
        return 1;
      case BillingFrequency.biMonthly:
        return 2;
      case BillingFrequency.quarterly:
        return 3;
      case BillingFrequency.semiAnnually:
        return 6;
      case BillingFrequency.annually:
        return 12;
    }
  }

  /// Returns a user-friendly display name
  String get displayName {
    switch (this) {
      case BillingFrequency.monthly:
        return 'Monthly';
      case BillingFrequency.biMonthly:
        return 'Bi-Monthly';
      case BillingFrequency.quarterly:
        return 'Quarterly';
      case BillingFrequency.semiAnnually:
        return 'Semi-Annually';
      case BillingFrequency.annually:
        return 'Annually';
    }
  }

  /// Returns a short display name for the frequency
  String get shortName {
    switch (this) {
      case BillingFrequency.monthly:
        return 'Monthly';
      case BillingFrequency.biMonthly:
        return 'Bi-Monthly';
      case BillingFrequency.quarterly:
        return 'Quarterly';
      case BillingFrequency.semiAnnually:
        return 'Semi-Annually';
      case BillingFrequency.annually:
        return 'Annually';
    }
  }

  /// The warning window for upcoming bills
  int get warnDays {
    switch (this) {
      case BillingFrequency.monthly:
        return 5;
      case BillingFrequency.biMonthly:
        return 10;
      case BillingFrequency.quarterly:
        return 14;
      case BillingFrequency.semiAnnually:
        return 21;
      case BillingFrequency.annually:
        return 30;
    }
  }

  /// True if the next due date falls within the upcoming warning window
  bool isDueSoon(DateTime due, DateTime now) =>
      due.isAfter(now) && due.isBefore(now.add(Duration(days: warnDays)));
}

/// Estate-level payment configuration model (read-only for residents).
///
/// This model stores the payment rules for an estate, including:
/// - Dues amount per billing cycle
/// - Billing frequency (monthly, quarterly, annually, etc.)
/// - Grace period duration
/// - Payment destination reference
/// - Billing cycle day
/// - Optional one-time bill (added to first payment only)
class EstatePaymentConfig {
  /// The estate ID this configuration belongs to
  final String estateId;

  /// Dues amount per billing cycle in currency units (stored as int for precision)
  /// Note: This is the amount due per cycle, not necessarily monthly
  final int duesAmount;

  /// How often dues are billed
  final BillingFrequency billingFrequency;

  /// Number of days grace period after due date before restriction
  final int gracePeriodDays;

  /// Opaque reference string for payment destination (e.g., bank name, account hint)
  /// This is NOT a bank account number - it's a reference for display purposes
  final String paymentDestinationRef;

  /// Day of month when dues are due (1-28 to avoid month-end issues)
  final int billingCycleDay;

  /// Whether this configuration has been completed
  final bool isConfigured;

  /// Whether a one-time bill is included with the first dues payment
  final bool oneTimeBillEnabled;

  /// Amount of the one-time bill (only relevant when oneTimeBillEnabled is true)
  final int oneTimeBillAmount;

  /// When this configuration was created
  final DateTime createdAt;

  /// When this configuration was last updated
  final DateTime? updatedAt;

  EstatePaymentConfig({
    required this.estateId,
    required this.duesAmount,
    this.billingFrequency = BillingFrequency.monthly,
    required this.gracePeriodDays,
    required this.paymentDestinationRef,
    required this.billingCycleDay,
    required this.isConfigured,
    this.oneTimeBillEnabled = false,
    this.oneTimeBillAmount = 0,
    required this.createdAt,
    this.updatedAt,
  });

  /// Calculates the equivalent monthly amount for display purposes
  double get monthlyEquivalent {
    return duesAmount / billingFrequency.months;
  }

  /// Gets the billing frequency display name
  String get billingFrequencyDisplayName => billingFrequency.displayName;

  /// Total first payment (dues + one-time bill if enabled)
  int get firstPaymentTotal =>
      oneTimeBillEnabled ? duesAmount + oneTimeBillAmount : duesAmount;

  EstatePaymentConfig copyWith({
    String? estateId,
    int? duesAmount,
    BillingFrequency? billingFrequency,
    int? gracePeriodDays,
    String? paymentDestinationRef,
    int? billingCycleDay,
    bool? isConfigured,
    bool? oneTimeBillEnabled,
    int? oneTimeBillAmount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return EstatePaymentConfig(
      estateId: estateId ?? this.estateId,
      duesAmount: duesAmount ?? this.duesAmount,
      billingFrequency: billingFrequency ?? this.billingFrequency,
      gracePeriodDays: gracePeriodDays ?? this.gracePeriodDays,
      paymentDestinationRef:
          paymentDestinationRef ?? this.paymentDestinationRef,
      billingCycleDay: billingCycleDay ?? this.billingCycleDay,
      isConfigured: isConfigured ?? this.isConfigured,
      oneTimeBillEnabled: oneTimeBillEnabled ?? this.oneTimeBillEnabled,
      oneTimeBillAmount: oneTimeBillAmount ?? this.oneTimeBillAmount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'estate_id': estateId,
      'dues_amount': duesAmount,
      'billing_frequency': billingFrequency.name,
      'grace_period_days': gracePeriodDays,
      'payment_destination_ref': paymentDestinationRef,
      'billing_cycle_day': billingCycleDay,
      'is_configured': isConfigured,
      'one_time_bill_enabled': oneTimeBillEnabled,
      'one_time_bill_amount': oneTimeBillAmount,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory EstatePaymentConfig.fromMap(Map<String, dynamic> map) {
    // Handle created_at as either Timestamp or String
    DateTime parsedCreatedAt;
    final createdAtValue = map['created_at'];
    if (createdAtValue is Timestamp) {
      parsedCreatedAt = createdAtValue.toDate();
    } else if (createdAtValue is String) {
      parsedCreatedAt = DateTime.parse(createdAtValue);
    } else {
      parsedCreatedAt = DateTime.now();
    }

    // Handle updated_at
    DateTime? parsedUpdatedAt;
    if (map['updated_at'] != null) {
      final updatedAtValue = map['updated_at'];
      if (updatedAtValue is Timestamp) {
        parsedUpdatedAt = updatedAtValue.toDate();
      } else if (updatedAtValue is String) {
        parsedUpdatedAt = DateTime.parse(updatedAtValue);
      }
    }

    // Parse billing frequency with fallback for backward compatibility
    BillingFrequency parsedFrequency = BillingFrequency.monthly;
    if (map['billing_frequency'] != null) {
      final frequencyStr = map['billing_frequency'] as String;
      parsedFrequency = BillingFrequency.values.firstWhere(
        (e) => e.name == frequencyStr,
        orElse: () => BillingFrequency.monthly,
      );
    }

    // Support both old 'monthly_dues_amount' and new 'dues_amount' fields
    final amount = map['dues_amount'] ?? map['monthly_dues_amount'] ?? 0;

    return EstatePaymentConfig(
      estateId: map['estate_id'] as String,
      duesAmount: amount as int,
      billingFrequency: parsedFrequency,
      gracePeriodDays: map['grace_period_days'] as int? ?? 7,
      paymentDestinationRef: map['payment_destination_ref'] as String? ?? '',
      billingCycleDay: map['billing_cycle_day'] as int? ?? 1,
      isConfigured: map['is_configured'] as bool? ?? false,
      oneTimeBillEnabled: map['one_time_bill_enabled'] as bool? ?? false,
      oneTimeBillAmount: map['one_time_bill_amount'] as int? ?? 0,
      createdAt: parsedCreatedAt,
      updatedAt: parsedUpdatedAt,
    );
  }

  String toJson() => json.encode(toMap());

  factory EstatePaymentConfig.fromJson(String source) =>
      EstatePaymentConfig.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'EstatePaymentConfig(estateId: $estateId, duesAmount: $duesAmount, billingFrequency: $billingFrequency, gracePeriodDays: $gracePeriodDays, billingCycleDay: $billingCycleDay, isConfigured: $isConfigured, oneTimeBillEnabled: $oneTimeBillEnabled, oneTimeBillAmount: $oneTimeBillAmount)';
  }

  @override
  bool operator ==(covariant EstatePaymentConfig other) {
    if (identical(this, other)) return true;

    return other.estateId == estateId &&
        other.duesAmount == duesAmount &&
        other.billingFrequency == billingFrequency &&
        other.gracePeriodDays == gracePeriodDays &&
        other.paymentDestinationRef == paymentDestinationRef &&
        other.billingCycleDay == billingCycleDay &&
        other.isConfigured == isConfigured &&
        other.oneTimeBillEnabled == oneTimeBillEnabled &&
        other.oneTimeBillAmount == oneTimeBillAmount;
  }

  @override
  int get hashCode {
    return estateId.hashCode ^
        duesAmount.hashCode ^
        billingFrequency.hashCode ^
        gracePeriodDays.hashCode ^
        paymentDestinationRef.hashCode ^
        billingCycleDay.hashCode ^
        isConfigured.hashCode ^
        oneTimeBillEnabled.hashCode ^
        oneTimeBillAmount.hashCode;
  }

  factory EstatePaymentConfig.empty() => EstatePaymentConfig(
        estateId: '',
        duesAmount: 0,
        gracePeriodDays: 7,
        paymentDestinationRef: '',
        billingCycleDay: 1,
        isConfigured: false,
        createdAt: DateTime.now(),
      );
}
