// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'features.dart';

class Estate {
  String name;
  String phoneNumber;
  String imageUrl;
  String estateId;
  bool activated;
  String location;
  String password;
  String? email;
  Features features;
  PilotSettings? pilotSettings;
  List<String> facilityRules;
  DateTime? facilityRulesUpdatedAt;
  String? contactEmail;
  String? contactPhone;
  bool isContactPhoneWhatsApp;
  bool useNormalContactDetails;

  /// Whether the estate is integrated with our automated payment system.
  /// If false, the estate handles payments and billing offline/manually.
  bool isAutomatedPayments;

  // ── Paystack settlement status (for gating payments) ─────────────────────
  final bool paystackSubaccountActive;
  final String? bankVerificationStatus;

  /// Helper getter: true if Paystack settlement is active and verified for the estate.
  bool get isBankActive =>
      paystackSubaccountActive && bankVerificationStatus == 'active';

  final String? viewOnlyEmail;
  final String? viewOnlyPassword;
  final String? viewOnlyPhoneNumber;

  Estate({
    required this.name,
    required this.activated,
    required this.phoneNumber,
    required this.imageUrl,
    required this.estateId,
    required this.location,
    required this.password,
    this.email,
    required this.features,
    this.pilotSettings,
    List<String>? facilityRules,
    this.paystackSubaccountActive = false,
    this.bankVerificationStatus,
    this.viewOnlyEmail,
    this.viewOnlyPassword,
    this.viewOnlyPhoneNumber,
    this.isAutomatedPayments = true,
    this.facilityRulesUpdatedAt,
    this.contactEmail,
    this.contactPhone,
    this.isContactPhoneWhatsApp = false,
    this.useNormalContactDetails = false,
  }) : facilityRules = facilityRules ?? [];

  Estate copyWith({
    String? name,
    String? phoneNumber,
    String? imageUrl,
    String? estateId,
    String? location,
    String? password,
    bool? activated,
    String? email,
    Features? features,
    PilotSettings? pilotSettings,
    List<String>? facilityRules,
    bool? paystackSubaccountActive,
    String? bankVerificationStatus,
    bool? isAutomatedPayments,
    String? viewOnlyEmail,
    String? viewOnlyPassword,
    String? viewOnlyPhoneNumber,
    DateTime? facilityRulesUpdatedAt,
    String? contactEmail,
    String? contactPhone,
    bool? isContactPhoneWhatsApp,
    bool? useNormalContactDetails,
  }) {
    return Estate(
        activated: activated ?? this.activated,
        name: name ?? this.name,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        imageUrl: imageUrl ?? this.imageUrl,
        estateId: estateId ?? this.estateId,
        location: location ?? this.location,
        password: password ?? this.password,
        email: email ?? this.email,
        features: features ?? this.features,
        pilotSettings: pilotSettings ?? this.pilotSettings,
        facilityRules: facilityRules ?? this.facilityRules,
        paystackSubaccountActive:
            paystackSubaccountActive ?? this.paystackSubaccountActive,
        bankVerificationStatus:
            bankVerificationStatus ?? this.bankVerificationStatus,
        isAutomatedPayments: isAutomatedPayments ?? this.isAutomatedPayments,
        viewOnlyEmail: viewOnlyEmail ?? this.viewOnlyEmail,
        viewOnlyPassword: viewOnlyPassword ?? this.viewOnlyPassword,
        viewOnlyPhoneNumber: viewOnlyPhoneNumber ?? this.viewOnlyPhoneNumber,
        facilityRulesUpdatedAt: facilityRulesUpdatedAt ?? this.facilityRulesUpdatedAt,
        contactEmail: contactEmail ?? this.contactEmail,
        contactPhone: contactPhone ?? this.contactPhone,
        isContactPhoneWhatsApp: isContactPhoneWhatsApp ?? this.isContactPhoneWhatsApp,
      useNormalContactDetails: useNormalContactDetails ?? this.useNormalContactDetails,
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'activated': activated,
      'name': name,
      'phone_number': phoneNumber,
      'image_url': imageUrl,
      'estate_id': estateId,
      'location': location,
      'password': password,
      'features': features.toMap(),
      'is_automated_payments': isAutomatedPayments,
      'facility_rules': facilityRules,
      if (pilotSettings != null) 'pilot_settings': pilotSettings!.toMap(),
      if (facilityRulesUpdatedAt != null) 'facility_rules_updated_at': facilityRulesUpdatedAt!.millisecondsSinceEpoch,
      if (contactEmail != null && contactEmail!.isNotEmpty) 'contact_email': contactEmail,
      if (contactPhone != null && contactPhone!.isNotEmpty) 'contact_phone': contactPhone,
      'is_contact_phone_whatsapp': isContactPhoneWhatsApp,
      'use_normal_contact_details': useNormalContactDetails,
    };

    if (email != null && email!.isNotEmpty) {
      map['email'] = email;
    }
    map['paystack_subaccount_active'] = paystackSubaccountActive;
    if (bankVerificationStatus != null && bankVerificationStatus!.isNotEmpty) {
      map['bank_verification_status'] = bankVerificationStatus;
    }
    map['view_only_email'] = viewOnlyEmail ?? '';
    map['view_only_password'] = viewOnlyPassword ?? '';
    map['view_only_phone_number'] = viewOnlyPhoneNumber ?? '';

    return map;
  }

  factory Estate.fromMap(Map<String, dynamic> map) {
    return Estate(
        activated: map['activated'] as bool,
        name: map['name'] as String,
        phoneNumber: map['phone_number'] as String,
        imageUrl: map['image_url'] as String,
        estateId: map['estate_id'] as String,
        location: map['location'] as String,
        password: map['password'] as String,
        email: map.containsKey('email') && map['email'] != null
            ? map['email'] as String
            : null,
        features: map.containsKey('features') && map['features'] != null
            ? Features.fromMap(map['features'] as Map<String, dynamic>)
            : Features.basePlan(),
        pilotSettings: map.containsKey('pilot_settings') && map['pilot_settings'] != null
            ? PilotSettings.fromMap(map['pilot_settings'] as Map<String, dynamic>)
            : null,
        facilityRules: map['facility_rules'] != null
            ? List<String>.from(map['facility_rules'] as List<dynamic>)
            : [],
        paystackSubaccountActive:
            (map['paystack_subaccount_active'] as bool?) ?? false,
        bankVerificationStatus: map['bank_verification_status'] as String?,
        isAutomatedPayments: map['is_automated_payments'] as bool? ?? true,
        viewOnlyEmail: map['view_only_email'] as String?,
        viewOnlyPassword: map['view_only_password'] as String?,
        viewOnlyPhoneNumber: map['view_only_phone_number'] as String?,
        facilityRulesUpdatedAt: map['facility_rules_updated_at'] != null 
            ? DateTime.fromMillisecondsSinceEpoch(map['facility_rules_updated_at'] as int)
            : null,
        contactEmail: map['contact_email'] as String?,
        contactPhone: map['contact_phone'] as String?,
        isContactPhoneWhatsApp: map['is_contact_phone_whatsapp'] as bool? ?? false,
        useNormalContactDetails: map['use_normal_contact_details'] as bool? ?? false,
    );
  }

  String toJson() => json.encode(toMap());

  factory Estate.fromJson(String source) =>
      Estate.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'Estate(name: $name, phone_number: $phoneNumber, imageUrl: $imageUrl, estateId: $estateId, location: $location, password: $password, email: $email, features: $features, pilotSettings: $pilotSettings, paystackSubaccountActive: $paystackSubaccountActive, bankVerificationStatus: $bankVerificationStatus, isAutomatedPayments: $isAutomatedPayments, viewOnlyEmail: $viewOnlyEmail, viewOnlyPassword: $viewOnlyPassword, viewOnlyPhoneNumber: $viewOnlyPhoneNumber)';
  }

  @override
  bool operator ==(covariant Estate other) {
    if (identical(this, other)) return true;

    return other.name == name &&
        other.phoneNumber == phoneNumber &&
        other.imageUrl == imageUrl &&
        other.estateId == estateId &&
        other.location == location &&
        other.password == password &&
        other.email == email &&
        other.features == features &&
        other.pilotSettings == pilotSettings &&
        other.isAutomatedPayments == isAutomatedPayments &&
        other.viewOnlyEmail == viewOnlyEmail &&
        other.viewOnlyPassword == viewOnlyPassword &&
        other.viewOnlyPhoneNumber == viewOnlyPhoneNumber;
  }

  @override
  int get hashCode {
    return name.hashCode ^
        (email?.hashCode ?? 0) ^
        features.hashCode ^
        imageUrl.hashCode ^
        estateId.hashCode ^
        location.hashCode ^
        password.hashCode ^
        email.hashCode ^
        pilotSettings.hashCode ^
        isAutomatedPayments.hashCode ^
        (viewOnlyEmail?.hashCode ?? 0) ^
        (viewOnlyPassword?.hashCode ?? 0) ^
        (viewOnlyPhoneNumber?.hashCode ?? 0);
  }
}

class PilotSettings {
  final bool isEnabled;
  final bool paymentsLocked;
  final bool communityLocked;
  final bool servicesLocked;

  PilotSettings({
    this.isEnabled = false,
    this.paymentsLocked = true,
    this.communityLocked = true,
    this.servicesLocked = true,
  });

  PilotSettings copyWith({
    bool? isEnabled,
    bool? paymentsLocked,
    bool? communityLocked,
    bool? servicesLocked,
  }) {
    return PilotSettings(
      isEnabled: isEnabled ?? this.isEnabled,
      paymentsLocked: paymentsLocked ?? this.paymentsLocked,
      communityLocked: communityLocked ?? this.communityLocked,
      servicesLocked: servicesLocked ?? this.servicesLocked,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'is_enabled': isEnabled,
      'payments_locked': paymentsLocked,
      'community_locked': communityLocked,
      'services_locked': servicesLocked,
    };
  }

  factory PilotSettings.fromMap(Map<String, dynamic> map) {
    return PilotSettings(
      isEnabled: map['is_enabled'] as bool? ?? false,
      paymentsLocked: map['payments_locked'] as bool? ?? true,
      communityLocked: map['community_locked'] as bool? ?? true,
      servicesLocked: map['services_locked'] as bool? ?? true,
    );
  }

  String toJson() => json.encode(toMap());

  factory PilotSettings.fromJson(String source) =>
      PilotSettings.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'PilotSettings(isEnabled: $isEnabled, paymentsLocked: $paymentsLocked, communityLocked: $communityLocked, servicesLocked: $servicesLocked)';
  }

  @override
  bool operator ==(covariant PilotSettings other) {
    if (identical(this, other)) return true;

    return other.isEnabled == isEnabled &&
        other.paymentsLocked == paymentsLocked &&
        other.communityLocked == communityLocked &&
        other.servicesLocked == servicesLocked;
  }

  @override
  int get hashCode {
    return isEnabled.hashCode ^
        paymentsLocked.hashCode ^
        communityLocked.hashCode ^
        servicesLocked.hashCode;
  }
}

