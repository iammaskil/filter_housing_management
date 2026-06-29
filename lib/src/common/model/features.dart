// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

class Features {
  final bool invitations;
  final bool complaints;
  final bool meetings;
  final bool announcements;
  final bool polls;
  final bool ads;
  final bool panic;
  final bool patrols;
  final bool accessCards;
  final bool facilityManagement;
  final bool createOwnStaff;
  final double financialApprovalThreshold;

  Features({
    required this.invitations,
    required this.complaints,
    required this.meetings,
    required this.announcements,
    required this.polls,
    required this.ads,
    required this.panic,
    required this.patrols,
    required this.accessCards,
    required this.facilityManagement,
    this.createOwnStaff = false,
    this.financialApprovalThreshold = 20000.0,
  });

  /// Factory constructor for a basic plan (all features disabled)
  factory Features.basePlan() {
    return Features(
      invitations: false,
      complaints: false,
      meetings: false,
      announcements: false,
      polls: false,
      ads: false,
      panic: false,
      patrols: false,
      accessCards: false,
      facilityManagement: false,
      createOwnStaff: false,
      financialApprovalThreshold: 20000.0,
    );
  }

  Features copyWith({
    bool? invitations,
    bool? complaints,
    bool? meetings,
    bool? announcements,
    bool? polls,
    bool? ads,
    bool? panic,
    bool? patrols,
    bool? accessCards,
    bool? facilityManagement,
    bool? createOwnStaff,
    double? financialApprovalThreshold,
  }) {
    return Features(
      invitations: invitations ?? this.invitations,
      complaints: complaints ?? this.complaints,
      meetings: meetings ?? this.meetings,
      announcements: announcements ?? this.announcements,
      polls: polls ?? this.polls,
      ads: ads ?? this.ads,
      panic: panic ?? this.panic,
      patrols: patrols ?? this.patrols,
      accessCards: accessCards ?? this.accessCards,
      facilityManagement: facilityManagement ?? this.facilityManagement,
      createOwnStaff: createOwnStaff ?? this.createOwnStaff,
      financialApprovalThreshold: financialApprovalThreshold ?? this.financialApprovalThreshold,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'invitations': invitations,
      'complaints': complaints,
      'meetings': meetings,
      'announcements': announcements,
      'polls': polls,
      'ads': ads,
      'panic': panic,
      'patrols': patrols,
      'access_cards': accessCards,
      'facility_management': facilityManagement,
      'create_own_staff': createOwnStaff,
      'financial_approval_threshold': financialApprovalThreshold,
    };
  }

  factory Features.fromMap(Map<String, dynamic> map) {
    return Features(
      invitations: map['invitations'] as bool? ?? false,
      complaints: map['complaints'] as bool? ?? false,
      meetings: map['meetings'] as bool? ?? false,
      announcements: map['announcements'] as bool? ?? false,
      polls: map['polls'] as bool? ?? false,
      ads: map['ads'] as bool? ?? false,
      panic: map['panic'] as bool? ?? false,
      patrols: map['patrols'] as bool? ?? false,
      accessCards: map['access_cards'] as bool? ?? false,
      facilityManagement: map['facility_management'] as bool? ?? false,
      createOwnStaff: map['create_own_staff'] as bool? ?? false,
      financialApprovalThreshold: (map['financial_approval_threshold'] as num?)?.toDouble() ?? 20000.0,
    );
  }

  String toJson() => json.encode(toMap());

  factory Features.fromJson(String source) =>
      Features.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'Features(invitations: $invitations, complaints: $complaints, meetings: $meetings, announcements: $announcements, polls: $polls, ads: $ads, panic: $panic, patrols: $patrols, accessCards: $accessCards, facilityManagement: $facilityManagement, createOwnStaff: $createOwnStaff)';
  }

  @override
  bool operator ==(covariant Features other) {
    if (identical(this, other)) return true;

    return other.invitations == invitations &&
        other.complaints == complaints &&
        other.meetings == meetings &&
        other.announcements == announcements &&
        other.polls == polls &&
        other.ads == ads &&
        other.panic == panic &&
        other.patrols == patrols &&
        other.accessCards == accessCards &&
        other.facilityManagement == facilityManagement &&
        other.createOwnStaff == createOwnStaff;
  }

  @override
  int get hashCode {
    return invitations.hashCode ^
        complaints.hashCode ^
        meetings.hashCode ^
        announcements.hashCode ^
        polls.hashCode ^
        ads.hashCode ^
        panic.hashCode ^
        patrols.hashCode ^
        accessCards.hashCode ^
        facilityManagement.hashCode ^
        createOwnStaff.hashCode;
  }
}

