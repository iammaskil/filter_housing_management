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

  Dependent({
    required this.id,
    required this.principalResidentId,
    required this.estateId,
    required this.name,
    required this.role,
    this.imageUrl,
    required this.isRestricted,
    required this.createdAt,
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
    );
  }
}
