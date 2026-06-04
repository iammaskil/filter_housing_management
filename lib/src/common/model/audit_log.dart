import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuditLog {
  final String id;
  final String estateId;
  final String entityId;
  final String entityType; // 'Ticket', 'FinancialApproval', 'WorkOrder'
  final String action;
  final String performedBy;
  final DateTime performedAt;
  final Map<String, dynamic>? previousState;
  final Map<String, dynamic>? newState;

  AuditLog({
    required this.id,
    required this.estateId,
    required this.entityId,
    required this.entityType,
    required this.action,
    required this.performedBy,
    required this.performedAt,
    this.previousState,
    this.newState,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'estate_id': estateId,
      'entity_id': entityId,
      'entity_type': entityType,
      'action': action,
      'performed_by': performedBy,
      'performed_at': Timestamp.fromDate(performedAt),
      'previous_state': previousState,
      'new_state': newState,
    };
  }

  factory AuditLog.fromMap(Map<String, dynamic> map) {
    return AuditLog(
      id: map['id'] as String,
      estateId: map['estate_id'] as String,
      entityId: map['entity_id'] as String,
      entityType: map['entity_type'] as String,
      action: map['action'] as String,
      performedBy: map['performed_by'] as String,
      performedAt: (map['performed_at'] as Timestamp).toDate(),
      previousState: map['previous_state'] != null ? Map<String, dynamic>.from(map['previous_state'] as Map) : null,
      newState: map['new_state'] != null ? Map<String, dynamic>.from(map['new_state'] as Map) : null,
    );
  }

  String toJson() => json.encode(toMap());
  factory AuditLog.fromJson(String source) => AuditLog.fromMap(json.decode(source) as Map<String, dynamic>);
}
