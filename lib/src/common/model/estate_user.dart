// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'features.dart';

class UserType {
  static const String security = "security";
  static const String user = "user";
  static const String manager = "manager";
  static const String technician = "technician";
  static const String financialSecretary = "financial_secretary";
}

/// Whether a resident owns or rents their home in the estate.
enum OccupancyType {
  /// Resident owns their home — no rent owed to the estate
  owner,

  /// Resident rents — must pay rent to the estate
  tenant,

  /// Resident is a member of a principal resident's household
  member,

  /// Principal resident of an estate that handles its own payments
  resident,
}

/// Extension for display and serialization helpers on [OccupancyType].
extension OccupancyTypeExtension on OccupancyType {
  /// User-friendly label for UI display
  String get displayName {
    switch (this) {
      case OccupancyType.owner:
        return 'Owner';
      case OccupancyType.tenant:
        return 'Tenant';
      case OccupancyType.member:
        return 'Member';
      case OccupancyType.resident:
        return 'Principal Resident';
    }
  }
}

class EstateUser {
  final String uid;
  final String phoneNumber;
  final String name;
  final String estateId;
  final String userType;
  final String imageUrl;
  final String address;
  final String password;
  final String? email;
  final String? houseNumber;
  final String? blockOrStreetName;
  final Features? features;
  final List<String>? tokens;

  /// Whether this resident is an owner or tenant.
  /// Defaults to [OccupancyType.owner] for backward compatibility.
  final OccupancyType occupancyType;

  /// The housing plan assigned to this tenant (null for owners).
  final String? housingPlanId;

  /// Optional ID of the principal resident assigned during registration.
  /// Used to suggest members to the principal before an invite is sent/accepted.
  final String? linkedPrincipalId;

  // ── Unit / Community fields ──

  /// The principal resident's ID if this resident is a sub-tenant in a unit.
  /// null = standalone resident (not in any unit).
  final String? principalResidentId;

  /// Date this resident accepted a unit invite and joined the unit.
  final DateTime? unitJoinDate;

  /// The resident's original due date at account creation. Stored as a
  /// fallback reference even if the resident later joins a unit.
  final DateTime? originalDueDate;

  /// List of accepted sub-tenant resident IDs in this principal's unit.
  /// Only populated on the principal's record.
  final List<String>? unitMembers;

  /// Tracks the unit invite state: 'none', 'pending', or 'accepted'.
  final String? unitInviteStatus;

  /// Whether this sub-tenant has been restricted by their principal.
  /// Principals toggle this to enforce accountability within their unit.
  final bool restrictedByPrincipal;

  /// When this resident account was created.
  /// Backfilled from Firebase Auth metadata for existing users.
  final DateTime? createdAt;

  /// Whether this resident has requested account deletion and is pending removal.
  final bool isDeactivated;

  /// When this resident's deactivation was requested.
  final DateTime? deactivatedAt;

  /// Whether this user has accepted the FILTER Terms of Service & Privacy Policy.
  final bool acceptedTerms;

  /// When this user accepted the Terms of Service.
  final DateTime? acceptedTermsAt;

  /// The version of terms accepted by the user (e.g. "2026-08-11").
  final String? termsVersion;

  /// When this user last accepted the facility rules.
  final DateTime? acceptedFacilityRulesAt;

  /// Whether the user has completed the welcome flow.
  final bool welcomeCompleted;

  // ── FM fields ──
  final String? specialty;
  final String? currentTicketId;
  final String? currentEstateId;
  final List<String>? assignedEstateIds;
  final bool isLocalStaff;
  final bool isViewOnly;

  EstateUser({
    required this.uid,
    required this.phoneNumber,
    required this.name,
    required this.estateId,
    required this.userType,
    required this.imageUrl,
    required this.address,
    required this.password,
    this.email,
    this.houseNumber,
    this.blockOrStreetName,
    this.features,
    this.tokens,
    this.occupancyType = OccupancyType.owner,
    this.housingPlanId,
    this.linkedPrincipalId,
    this.principalResidentId,
    this.unitJoinDate,
    this.originalDueDate,
    this.unitMembers,
    this.unitInviteStatus,
    this.restrictedByPrincipal = false,
    this.createdAt,
    this.isDeactivated = false,
    this.deactivatedAt,
    this.acceptedTerms = false,
    this.acceptedTermsAt,
    this.termsVersion,
    this.acceptedFacilityRulesAt,
    this.welcomeCompleted = false,
    this.specialty,
    this.currentTicketId,
    this.currentEstateId,
    this.assignedEstateIds,
    this.isLocalStaff = false,
    this.isViewOnly = false,
  });

  /// Whether this resident is a tenant (convenience getter)
  bool get isTenant => occupancyType == OccupancyType.tenant;

  /// Whether this resident is a member (convenience getter)
  bool get isMember => occupancyType == OccupancyType.member;

  /// Whether this resident is an owner or manual resident (convenience getter)
  bool get isOwner => occupancyType == OccupancyType.owner || occupancyType == OccupancyType.resident;

  /// Whether this resident is a sub-tenant inside a unit.
  bool get isInUnit => principalResidentId != null;

  /// Whether this resident is the principal of a unit.
  /// Principals remain principals even if they have zero members (all members left/kicked out).
  bool get isPrincipal => isOwner || isTenant || (unitMembers != null);

  /// Whether this resident has scheduled their account for deletion.
  bool get isPendingDeletion => isDeactivated;

  /// Whether this sub-tenant is currently restricted by their principal.
  bool get isRestrictedByPrincipal => isInUnit && restrictedByPrincipal;

  /// Total number of people in the unit (principal + sub-tenants).
  /// Returns 1 for standalone residents.
  int get unitSize => isPrincipal ? 1 + (unitMembers?.length ?? 0) : 1;

  /// Whether a technician is available for a new job.
  bool get isAvailable => currentTicketId == null;

  EstateUser copyWith({
    String? uid,
    String? phoneNumber,
    String? name,
    String? estateId,
    String? userType,
    String? imageUrl,
    String? address,
    String? password,
    String? email,
    String? houseNumber,
    String? blockOrStreetName,
    Features? features,
    List<String>? tokens,
    OccupancyType? occupancyType,
    String? housingPlanId,
    String? linkedPrincipalId,
    String? principalResidentId,
    DateTime? unitJoinDate,
    DateTime? originalDueDate,
    List<String>? unitMembers,
    String? unitInviteStatus,
    bool? restrictedByPrincipal,
    DateTime? createdAt,
    bool? isDeactivated,
    DateTime? deactivatedAt,
    bool? acceptedTerms,
    DateTime? acceptedTermsAt,
    String? termsVersion,
    DateTime? acceptedFacilityRulesAt,
    bool? welcomeCompleted,
    String? specialty,
    String? currentTicketId,
    String? currentEstateId,
    List<String>? assignedEstateIds,
    bool? isLocalStaff,
    bool? isViewOnly,
  }) {
    return EstateUser(
      uid: uid ?? this.uid,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      name: name ?? this.name,
      estateId: estateId ?? this.estateId,
      userType: userType ?? this.userType,
      imageUrl: imageUrl ?? this.imageUrl,
      address: address ?? this.address,
      password: password ?? this.password,
      email: email ?? this.email,
      houseNumber: houseNumber ?? this.houseNumber,
      blockOrStreetName: blockOrStreetName ?? this.blockOrStreetName,
      features: features ?? this.features,
      tokens: tokens ?? this.tokens,
      occupancyType: occupancyType ?? this.occupancyType,
      housingPlanId: housingPlanId ?? this.housingPlanId,
      linkedPrincipalId: linkedPrincipalId ?? this.linkedPrincipalId,
      principalResidentId: principalResidentId ?? this.principalResidentId,
      unitJoinDate: unitJoinDate ?? this.unitJoinDate,
      originalDueDate: originalDueDate ?? this.originalDueDate,
      unitMembers: unitMembers ?? this.unitMembers,
      unitInviteStatus: unitInviteStatus ?? this.unitInviteStatus,
      restrictedByPrincipal: restrictedByPrincipal ?? this.restrictedByPrincipal,
      createdAt: createdAt ?? this.createdAt,
      isDeactivated: isDeactivated ?? this.isDeactivated,
      deactivatedAt: deactivatedAt ?? this.deactivatedAt,
      acceptedTerms: acceptedTerms ?? this.acceptedTerms,
      acceptedTermsAt: acceptedTermsAt ?? this.acceptedTermsAt,
      termsVersion: termsVersion ?? this.termsVersion,
      acceptedFacilityRulesAt: acceptedFacilityRulesAt ?? this.acceptedFacilityRulesAt,
      welcomeCompleted: welcomeCompleted ?? this.welcomeCompleted,
      specialty: specialty ?? this.specialty,
      currentTicketId: currentTicketId ?? this.currentTicketId,
      currentEstateId: currentEstateId ?? this.currentEstateId,
      assignedEstateIds: assignedEstateIds ?? this.assignedEstateIds,
      isLocalStaff: isLocalStaff ?? this.isLocalStaff,
      isViewOnly: isViewOnly ?? this.isViewOnly,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'user_type': userType,
      'phone_number': phoneNumber,
      'estate_id': estateId,
      'password': password,
      'img_url': imageUrl,
      'name': name,
      'address': address,
      'email': email,
      'house_number': houseNumber,
      'block_or_street_name': blockOrStreetName,
      'features': features?.toMap() ?? Features.basePlan().toMap(),
      'tokens': tokens,
      'occupancy_type': occupancyType.name,
      'housing_plan_id': housingPlanId,
      'linked_principal_id': linkedPrincipalId,
      'principal_resident_id': principalResidentId,
      'unit_join_date': unitJoinDate,
      'original_due_date': originalDueDate,
      'unit_members': unitMembers,
      'unit_invite_status': unitInviteStatus,
      'restricted_by_principal': restrictedByPrincipal,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'is_deactivated': isDeactivated,
      'deactivated_at': deactivatedAt != null ? Timestamp.fromDate(deactivatedAt!) : null,
      'accepted_terms': acceptedTerms,
      'accepted_terms_at': acceptedTermsAt != null ? Timestamp.fromDate(acceptedTermsAt!) : null,
      'terms_version': termsVersion,
      'accepted_facility_rules_at': acceptedFacilityRulesAt != null ? Timestamp.fromDate(acceptedFacilityRulesAt!) : null,
      'welcome_completed': welcomeCompleted,
      'specialty': specialty,
      'current_ticket_id': currentTicketId,
      'current_estate_id': currentEstateId,
      'assigned_estate_ids': assignedEstateIds,
      'is_local_staff': isLocalStaff,
      'is_view_only': isViewOnly,
    };
  }

  /// Helper to parse a DateTime from Firestore (Timestamp or String).
  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  factory EstateUser.fromMap(Map<String, dynamic> map) {
    // Parse occupancy type with backward compatibility
    OccupancyType parsedOccupancyType = OccupancyType.owner;
    if (map['occupancy_type'] != null) {
      final typeStr = map['occupancy_type'] as String;
      parsedOccupancyType = OccupancyType.values.firstWhere(
        (e) => e.name == typeStr,
        orElse: () => OccupancyType.owner,
      );
    }
    String field(String name, {String? d}) {
      return map[name] as String? ?? d ?? '';
    }

    return EstateUser(
      uid: field('uid'),
      userType: field('user_type'),
      password: field('password'),
      phoneNumber: field('phone_number'),
      estateId: field('estate_id'),
      imageUrl: field('img_url'),
      name: field('name'),
      address: field('address'),
      email: map['email'],
      houseNumber: map['house_number'],
      blockOrStreetName: map['block_or_street_name'],
      features: map.containsKey('features') && map['features'] != null
          ? Features.fromMap(map['features'] as Map<String, dynamic>)
          : Features.basePlan(),
      tokens: (map['tokens'] is Iterable)
          ? List<String>.from(map['tokens'] as Iterable)
          : null,
      occupancyType: parsedOccupancyType,
      housingPlanId: map['housing_plan_id'] as String?,
      linkedPrincipalId: map['linked_principal_id'] as String?,
      principalResidentId: map['principal_resident_id'] as String?,
      unitJoinDate: _parseDateTime(map['unit_join_date']),
      originalDueDate: _parseDateTime(map['original_due_date']),
      unitMembers: ((map['unit_members'] ?? map['unitMembers']) is Iterable)
          ? List<String>.from((map['unit_members'] ?? map['unitMembers']) as Iterable)
          : (parsedOccupancyType == OccupancyType.owner || parsedOccupancyType == OccupancyType.tenant || parsedOccupancyType == OccupancyType.resident)
              ? <String>[]
              : null,
      unitInviteStatus: map['unit_invite_status'] as String?,
      restrictedByPrincipal: map['restricted_by_principal'] as bool? ?? false,
      createdAt: _parseDateTime(map['created_at']),
      isDeactivated: map['is_deactivated'] as bool? ?? false,
      deactivatedAt: _parseDateTime(map['deactivated_at']),
      acceptedTerms: map['accepted_terms'] as bool? ?? false,
      acceptedTermsAt: _parseDateTime(map['accepted_terms_at']),
      termsVersion: map['terms_version'] as String?,
      acceptedFacilityRulesAt: _parseDateTime(map['accepted_facility_rules_at']),
      welcomeCompleted: map['welcome_completed'] as bool? ?? false,
      specialty: map['specialty'] as String?,
      currentTicketId: map['current_ticket_id'] as String?,
      currentEstateId: map['current_estate_id'] as String?,
      assignedEstateIds: (map['assigned_estate_ids'] is Iterable)
          ? List<String>.from(map['assigned_estate_ids'] as Iterable)
          : null,
      isLocalStaff: map['is_local_staff'] as bool? ?? false,
      isViewOnly: map['is_view_only'] as bool? ?? false,
    );
  }

  String toJson() => json.encode(toMap());

  factory EstateUser.fromJson(String source) =>
      EstateUser.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'EstateUser(uid: $uid, phoneNumber: $phoneNumber, name: $name, estateId: $estateId, userType: $userType, imageUrl: $imageUrl, address: $address, password: $password, email: $email, houseNumber: $houseNumber, blockOrStreetName: $blockOrStreetName, features: $features, tokens: $tokens, occupancyType: $occupancyType, housingPlanId: $housingPlanId, linkedPrincipalId: $linkedPrincipalId, principalResidentId: $principalResidentId, unitMembers: $unitMembers, unitInviteStatus: $unitInviteStatus, createdAt: $createdAt, specialty: $specialty, currentTicketId: $currentTicketId, currentEstateId: $currentEstateId, assignedEstateIds: $assignedEstateIds, isLocalStaff: $isLocalStaff, isViewOnly: $isViewOnly)';
  }

  @override
  bool operator ==(covariant EstateUser other) {
    if (identical(this, other)) return true;

    return other.uid == uid &&
        other.phoneNumber == phoneNumber &&
        other.name == name &&
        other.estateId == estateId &&
        other.userType == userType &&
        other.imageUrl == imageUrl &&
        other.address == address &&
        other.password == password &&
        other.email == email &&
        other.houseNumber == houseNumber &&
        other.blockOrStreetName == blockOrStreetName &&
        other.features == features &&
        listEquals(other.tokens, tokens) &&
        other.occupancyType == occupancyType &&
        other.housingPlanId == housingPlanId &&
        other.linkedPrincipalId == linkedPrincipalId &&
        other.principalResidentId == principalResidentId &&
        other.unitJoinDate == unitJoinDate &&
        other.originalDueDate == originalDueDate &&
        listEquals(other.unitMembers, unitMembers) &&
        other.unitInviteStatus == unitInviteStatus &&
        other.restrictedByPrincipal == restrictedByPrincipal &&
        other.createdAt == createdAt &&
        other.specialty == specialty &&
        other.currentTicketId == currentTicketId &&
        other.currentEstateId == currentEstateId &&
        other.isLocalStaff == isLocalStaff &&
        other.isViewOnly == isViewOnly &&
        listEquals(other.assignedEstateIds, assignedEstateIds);
  }

  @override
  int get hashCode {
    return uid.hashCode ^
        phoneNumber.hashCode ^
        name.hashCode ^
        estateId.hashCode ^
        userType.hashCode ^
        imageUrl.hashCode ^
        address.hashCode ^
        password.hashCode ^
        email.hashCode ^
        houseNumber.hashCode ^
        blockOrStreetName.hashCode ^
        features.hashCode ^
        tokens.hashCode ^
        occupancyType.hashCode ^
        housingPlanId.hashCode ^
        linkedPrincipalId.hashCode ^
        principalResidentId.hashCode ^
        unitJoinDate.hashCode ^
        originalDueDate.hashCode ^
        unitMembers.hashCode ^
        unitInviteStatus.hashCode ^
        restrictedByPrincipal.hashCode ^
        createdAt.hashCode ^
        specialty.hashCode ^
        currentTicketId.hashCode ^
        currentEstateId.hashCode ^
        isLocalStaff.hashCode ^
        isViewOnly.hashCode ^
        assignedEstateIds.hashCode;
  }
}
