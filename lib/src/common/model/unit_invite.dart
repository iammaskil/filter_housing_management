// ══════════════════════════════════════════════════════════════════════════════
// MY UNIT FEATURE — COMMENTED OUT
// To re-enable, uncomment everything below this banner.
// ══════════════════════════════════════════════════════════════════════════════

// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Model for unit invitations stored in the `unit_invites` Firestore collection.
///
/// A principal resident sends an invite to another resident to join their
/// billing unit. The invited resident can accept or decline.
class UnitInvite {
  /// Firestore document ID
  final String id;

  /// The UID of the principal (unit owner) who sent the invite
  final String principalResidentId;

  /// The UID of the resident being invited
  final String invitedResidentId;

  /// The estate this unit belongs to
  final String estateId;

  /// Current invite status: 'pending', 'accepted', 'declined', 'cancelled'
  final String status;

  /// When the invite was created
  final DateTime createdAt;

  /// When the invite was resolved (accepted/declined/cancelled), null if pending
  final DateTime? resolvedAt;

  /// Name of the principal (for display in the invite prompt)
  final String? principalName;

  /// Name of the invited resident (for display)
  final String? invitedResidentName;

  UnitInvite({
    required this.id,
    required this.principalResidentId,
    required this.invitedResidentId,
    required this.estateId,
    required this.status,
    required this.createdAt,
    this.resolvedAt,
    this.principalName,
    this.invitedResidentName,
  });

  /// Whether this invite is still pending
  bool get isPending => status == 'pending';

  /// Whether this invite was accepted
  bool get isAccepted => status == 'accepted';

  /// Whether this invite was declined
  bool get isDeclined => status == 'declined';

  /// Whether this invite was cancelled by the principal
  bool get isCancelled => status == 'cancelled';

  UnitInvite copyWith({
    String? id,
    String? principalResidentId,
    String? invitedResidentId,
    String? estateId,
    String? status,
    DateTime? createdAt,
    DateTime? resolvedAt,
    String? principalName,
    String? invitedResidentName,
  }) {
    return UnitInvite(
      id: id ?? this.id,
      principalResidentId: principalResidentId ?? this.principalResidentId,
      invitedResidentId: invitedResidentId ?? this.invitedResidentId,
      estateId: estateId ?? this.estateId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      principalName: principalName ?? this.principalName,
      invitedResidentName: invitedResidentName ?? this.invitedResidentName,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'principal_resident_id': principalResidentId,
      'invited_resident_id': invitedResidentId,
      'estate_id': estateId,
      'status': status,
      'created_at': createdAt,
      'resolved_at': resolvedAt,
      'principal_name': principalName,
      'invited_resident_name': invitedResidentName,
    };
  }

  /// Helper to parse a DateTime from Firestore (Timestamp or String).
  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  factory UnitInvite.fromMap(Map<String, dynamic> map) {
    return UnitInvite(
      id: map['id'] as String,
      principalResidentId: map['principal_resident_id'] as String,
      invitedResidentId: map['invited_resident_id'] as String,
      estateId: map['estate_id'] as String,
      status: map['status'] as String? ?? 'pending',
      createdAt: _parseDateTime(map['created_at']) ?? DateTime.now(),
      resolvedAt: _parseDateTime(map['resolved_at']),
      principalName: map['principal_name'] as String?,
      invitedResidentName: map['invited_resident_name'] as String?,
    );
  }

  String toJson() => json.encode(toMap());

  factory UnitInvite.fromJson(String source) =>
      UnitInvite.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'UnitInvite(id: $id, principalResidentId: $principalResidentId, invitedResidentId: $invitedResidentId, estateId: $estateId, status: $status, createdAt: $createdAt, resolvedAt: $resolvedAt)';
  }

  @override
  bool operator ==(covariant UnitInvite other) {
    if (identical(this, other)) return true;
    return other.id == id &&
        other.principalResidentId == principalResidentId &&
        other.invitedResidentId == invitedResidentId &&
        other.estateId == estateId &&
        other.status == status;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        principalResidentId.hashCode ^
        invitedResidentId.hashCode ^
        estateId.hashCode ^
        status.hashCode;
  }
}
