import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a household dependent (e.g., child, staff) who does not have an app account.
/// Dependents are managed by the Principal Resident.
class Dependent {
  final String id;
  final String principalResidentId;
  final String estateId;
  final String name;
  final String role;
  final String? imageUrl;
  final bool isRestricted;
  final DateTime createdAt;

  // ── Access Schedule ──────────────────────────────────────────────────────
  /// Whether time-based access restriction is active.
  final bool scheduleEnabled;
  /// Days the card is allowed. 0=Sun, 1=Mon, … 6=Sat (JS-compatible).
  /// Empty list means all days are allowed.
  final List<int> allowedDays;
  /// Start of allowed window in 'HH:mm' 24-hour format, e.g. '06:00'.
  final String? startTime;
  /// End of allowed window in 'HH:mm' 24-hour format, e.g. '18:00'.
  final String? endTime;

  Dependent({
    required this.id,
    required this.principalResidentId,
    required this.estateId,
    required this.name,
    required this.role,
    this.imageUrl,
    required this.isRestricted,
    required this.createdAt,
    this.scheduleEnabled = false,
    this.allowedDays = const [],
    this.startTime,
    this.endTime,
  });

  Dependent copyWith({
    String? id,
    String? principalResidentId,
    String? estateId,
    String? name,
    String? role,
    String? imageUrl,
    bool? isRestricted,
    DateTime? createdAt,
    bool? scheduleEnabled,
    List<int>? allowedDays,
    String? startTime,
    String? endTime,
  }) {
    return Dependent(
      id: id ?? this.id,
      principalResidentId: principalResidentId ?? this.principalResidentId,
      estateId: estateId ?? this.estateId,
      name: name ?? this.name,
      role: role ?? this.role,
      imageUrl: imageUrl ?? this.imageUrl,
      isRestricted: isRestricted ?? this.isRestricted,
      createdAt: createdAt ?? this.createdAt,
      scheduleEnabled: scheduleEnabled ?? this.scheduleEnabled,
      allowedDays: allowedDays ?? this.allowedDays,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'principal_resident_id': principalResidentId,
      'estate_id': estateId,
      'name': name,
      'role': role,
      'image_url': imageUrl,
      'is_restricted': isRestricted,
      'created_at': createdAt,
      'schedule_enabled': scheduleEnabled,
      'allowed_days': allowedDays,
      'start_time': startTime,
      'end_time': endTime,
    };
  }

  factory Dependent.fromMap(Map<String, dynamic> map) {
    return Dependent(
      id: map['id'] as String,
      principalResidentId: map['principal_resident_id'] as String,
      estateId: map['estate_id'] as String,
      name: map['name'] as String,
      role: map['role'] as String,
      imageUrl: map['image_url'] as String?,
      isRestricted: map['is_restricted'] as bool? ?? false,
      createdAt: map['created_at'] != null
          ? (map['created_at'] as Timestamp).toDate()
          : DateTime.now(),
      scheduleEnabled: map['schedule_enabled'] as bool? ?? false,
      allowedDays: (map['allowed_days'] as List<dynamic>?)
              ?.map((e) => e as int)
              .toList() ??
          [],
      startTime: map['start_time'] as String?,
      endTime: map['end_time'] as String?,
    );
  }
}
