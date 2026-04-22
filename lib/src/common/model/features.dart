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
      patrols: true,
      accessCards: true,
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
    );
  }

  String toJson() => json.encode(toMap());

  factory Features.fromJson(String source) =>
      Features.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'Features(invitations: $invitations, complaints: $complaints, meetings: $meetings, announcements: $announcements, polls: $polls, ads: $ads, panic: $panic, patrols: $patrols, accessCards: $accessCards)';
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
        other.accessCards == accessCards;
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
        accessCards.hashCode;
  }
}

