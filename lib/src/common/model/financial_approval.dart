// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

abstract class ApprovalStatus {
  static const String pending = 'Pending';
  static const String approved = 'Approved';
  static const String rejected = 'Rejected';
}

/// Represents a financial approval request raised by a technician after
/// assessing a facility maintenance ticket.
///
/// The Financial Secretary (FS) reviews and approves/rejects this.
/// Auto-approval applies when `amount <= fm_auto_approve_threshold` and
/// `requiresCommittee == false`.
class FinancialApproval {
  final String id;
  final String ticketId;
  final String estateId;
  final double amount;
  final String description;
  final String requestedBy;
  final DateTime requestedAt;
  final String status;
  final String? approvedBy;
  final DateTime? decidedAt;
  final String? rejectionReason;
  final bool requiresCommittee;

  /// Optional photo/receipt URLs submitted with the quotation.
  final List<String> quotationMediaUrls;

  /// Populated when the FS converts the approval into a damage bill.
  final String? linkedBillId;

  FinancialApproval({
    required this.id,
    required this.ticketId,
    required this.estateId,
    required this.amount,
    required this.description,
    required this.requestedBy,
    required this.requestedAt,
    this.status = ApprovalStatus.pending,
    this.approvedBy,
    this.decidedAt,
    this.rejectionReason,
    this.requiresCommittee = false,
    List<String>? quotationMediaUrls,
    this.linkedBillId,
  }) : quotationMediaUrls = quotationMediaUrls ?? [];

  FinancialApproval copyWith({
    String? id,
    String? ticketId,
    String? estateId,
    double? amount,
    String? description,
    String? requestedBy,
    DateTime? requestedAt,
    String? status,
    String? approvedBy,
    DateTime? decidedAt,
    String? rejectionReason,
    bool? requiresCommittee,
    List<String>? quotationMediaUrls,
    String? linkedBillId,
  }) {
    return FinancialApproval(
      id: id ?? this.id,
      ticketId: ticketId ?? this.ticketId,
      estateId: estateId ?? this.estateId,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      requestedBy: requestedBy ?? this.requestedBy,
      requestedAt: requestedAt ?? this.requestedAt,
      status: status ?? this.status,
      approvedBy: approvedBy ?? this.approvedBy,
      decidedAt: decidedAt ?? this.decidedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      requiresCommittee: requiresCommittee ?? this.requiresCommittee,
      quotationMediaUrls: quotationMediaUrls ?? this.quotationMediaUrls,
      linkedBillId: linkedBillId ?? this.linkedBillId,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'ticket_id': ticketId,
      'estate_id': estateId,
      'amount': amount,
      'description': description,
      'requested_by': requestedBy,
      'requested_at': Timestamp.fromDate(requestedAt),
      'status': status,
      'approved_by': approvedBy,
      'decided_at': decidedAt != null ? Timestamp.fromDate(decidedAt!) : null,
      'rejection_reason': rejectionReason,
      'requires_committee': requiresCommittee,
      'quotation_media_urls': quotationMediaUrls,
      'linked_bill_id': linkedBillId,
    };
  }

  factory FinancialApproval.fromMap(Map<String, dynamic> map) {
    return FinancialApproval(
      id: map['id'] as String,
      ticketId: map['ticket_id'] as String,
      estateId: map['estate_id'] as String,
      amount: (map['amount'] as num).toDouble(),
      description: map['description'] as String,
      requestedBy: map['requested_by'] as String,
      requestedAt: (map['requested_at'] as Timestamp).toDate(),
      status: map['status'] as String? ?? ApprovalStatus.pending,
      approvedBy: map['approved_by'] as String?,
      decidedAt: map['decided_at'] != null
          ? (map['decided_at'] as Timestamp).toDate()
          : null,
      rejectionReason: map['rejection_reason'] as String?,
      requiresCommittee: map['requires_committee'] as bool? ?? false,
      quotationMediaUrls: map['quotation_media_urls'] != null
          ? List<String>.from(map['quotation_media_urls'] as List)
          : [],
      linkedBillId: map['linked_bill_id'] as String?,
    );
  }

  String toJson() => json.encode(toMap());

  factory FinancialApproval.fromJson(String source) =>
      FinancialApproval.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'FinancialApproval(id: $id, ticketId: $ticketId, amount: $amount, '
        'status: $status, approvedBy: $approvedBy, linkedBillId: $linkedBillId)';
  }

  @override
  bool operator ==(covariant FinancialApproval other) {
    if (identical(this, other)) return true;
    return other.id == id &&
        other.ticketId == ticketId &&
        other.estateId == estateId &&
        other.amount == amount &&
        other.description == description &&
        other.requestedBy == requestedBy &&
        other.status == status &&
        other.approvedBy == approvedBy &&
        other.rejectionReason == rejectionReason &&
        other.requiresCommittee == requiresCommittee &&
        listEquals(other.quotationMediaUrls, quotationMediaUrls) &&
        other.linkedBillId == linkedBillId;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        ticketId.hashCode ^
        estateId.hashCode ^
        amount.hashCode ^
        description.hashCode ^
        requestedBy.hashCode ^
        status.hashCode ^
        approvedBy.hashCode ^
        rejectionReason.hashCode ^
        requiresCommittee.hashCode ^
        quotationMediaUrls.hashCode ^
        linkedBillId.hashCode;
  }
}
