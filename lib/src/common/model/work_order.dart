// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Work order statuses
abstract class WorkOrderStatus {
  static const String pending = 'Pending';
  static const String inProgress = 'In Progress';
  static const String completed = 'Completed';
  static const String cancelled = 'Cancelled';
}

/// Represents an approved and generated work order for a facility maintenance
/// ticket. Auto-generated after financial approval is granted.
///
/// Residents can read work orders from `/estates/{eId}/work_orders/{wId}`
/// to see the scope of approved work on their complaint detail screen.
class WorkOrder {
  final String id;
  final String complaintId;
  final String estateId;
  final String technicianId;
  final String financialApprovalId;
  final String status;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;

  WorkOrder({
    required this.id,
    required this.complaintId,
    required this.estateId,
    required this.technicianId,
    required this.financialApprovalId,
    this.status = WorkOrderStatus.pending,
    required this.createdAt,
    this.startedAt,
    this.completedAt,
  });

  WorkOrder copyWith({
    String? id,
    String? complaintId,
    String? estateId,
    String? technicianId,
    String? financialApprovalId,
    String? status,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? completedAt,
  }) {
    return WorkOrder(
      id: id ?? this.id,
      complaintId: complaintId ?? this.complaintId,
      estateId: estateId ?? this.estateId,
      technicianId: technicianId ?? this.technicianId,
      financialApprovalId: financialApprovalId ?? this.financialApprovalId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'complaint_id': complaintId,
      'estate_id': estateId,
      'technician_id': technicianId,
      'financial_approval_id': financialApprovalId,
      'status': status,
      'created_at': Timestamp.fromDate(createdAt),
      'started_at': startedAt != null ? Timestamp.fromDate(startedAt!) : null,
      'completed_at':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
    };
  }

  factory WorkOrder.fromMap(Map<String, dynamic> map) {
    return WorkOrder(
      id: map['id'] as String? ?? '',
      complaintId: map['complaint_id'] as String? ?? '',
      estateId: map['estate_id'] as String? ?? '',
      technicianId: map['technician_id'] as String? ?? '',
      financialApprovalId: map['financial_approval_id'] as String? ?? '',
      status: map['status'] as String? ?? WorkOrderStatus.pending,
      createdAt:
          (map['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      startedAt: (map['started_at'] as Timestamp?)?.toDate(),
      completedAt: (map['completed_at'] as Timestamp?)?.toDate(),
    );
  }

  String toJson() => jsonEncode(toMap());

  factory WorkOrder.fromJson(String source) =>
      WorkOrder.fromMap(jsonDecode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'WorkOrder(id: $id, complaintId: $complaintId, estateId: $estateId, technicianId: $technicianId, status: $status)';
  }

  @override
  bool operator ==(covariant WorkOrder other) {
    if (identical(this, other)) return true;
    return other.id == id &&
        other.complaintId == complaintId &&
        other.estateId == estateId &&
        other.technicianId == technicianId &&
        other.financialApprovalId == financialApprovalId &&
        other.status == status;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        complaintId.hashCode ^
        estateId.hashCode ^
        technicianId.hashCode ^
        financialApprovalId.hashCode ^
        status.hashCode;
  }
}
