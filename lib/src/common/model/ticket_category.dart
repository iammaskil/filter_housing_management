// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

/// Represents a category for facility maintenance tickets.
///
/// Stored at: `/estates/{eId}/ticket_categories/{id}`
///
/// Admins/managers create categories (e.g. "Plumbing", "Electrical",
/// "Landscaping") that residents pick from when raising a ticket.
class TicketCategory {
  final String id;
  final String estateId;
  final String name;
  final String? description;
  final String? iconName; // Material icon name string, e.g. 'plumbing'
  final bool isActive;
  final DateTime createdAt;

  const TicketCategory({
    required this.id,
    required this.estateId,
    required this.name,
    this.description,
    this.iconName,
    this.isActive = true,
    required this.createdAt,
  });

  TicketCategory copyWith({
    String? id,
    String? estateId,
    String? name,
    String? description,
    String? iconName,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return TicketCategory(
      id: id ?? this.id,
      estateId: estateId ?? this.estateId,
      name: name ?? this.name,
      description: description ?? this.description,
      iconName: iconName ?? this.iconName,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'estate_id': estateId,
      'name': name,
      'description': description,
      'icon_name': iconName,
      'is_active': isActive,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  factory TicketCategory.fromMap(Map<String, dynamic> map) {
    DateTime parseCreatedAt(dynamic v) {
      if (v == null) return DateTime.now();
      if (v is String) return DateTime.parse(v);
      // Firestore Timestamp
      try {
        return (v as dynamic).toDate() as DateTime;
      } catch (_) {
        return DateTime.now();
      }
    }

    return TicketCategory(
      id: map['id'] as String? ?? '',
      estateId: map['estate_id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      description: map['description'] as String?,
      iconName: map['icon_name'] as String?,
      isActive: map['is_active'] as bool? ?? true,
      createdAt: parseCreatedAt(map['created_at']),
    );
  }

  String toJson() => json.encode(toMap());

  factory TicketCategory.fromJson(String source) =>
      TicketCategory.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() =>
      'TicketCategory(id: $id, name: $name, isActive: $isActive)';

  @override
  bool operator ==(covariant TicketCategory other) {
    if (identical(this, other)) return true;
    return other.id == id &&
        other.estateId == estateId &&
        other.name == name &&
        other.isActive == isActive;
  }

  @override
  int get hashCode {
    return id.hashCode ^ estateId.hashCode ^ name.hashCode ^ isActive.hashCode;
  }
}
