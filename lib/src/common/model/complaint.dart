// ignore_for_file: avoid_print
// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

abstract class StatusType {
  // Legacy (unchanged)
  static const String unread = 'Unread';
  static const String pending = 'Pending';
  static const String close = 'Close';
  static const String open = 'Open';
  static const String acknowledged = 'Acknowledged'; // from housing app
  // FM extended (only used when isFacilityMaintenance == true)
  static const String assigned = 'Assigned';
  static const String assessment = 'Assessment';
  static const String pendingApproval = 'Pending Approval';
  static const String approved = 'Approved';
  static const String inProgress = 'In Progress';
  static const String pendingSignoff = 'Pending Sign-off';
  static const String completed = 'Completed';
  static const String cancelled = 'Cancelled';
}

abstract class ComplaintPriority {
  static const String low = 'Low';
  static const String medium = 'Medium';
  static const String high = 'High';
  static const String emergency = 'Emergency';
}

abstract class PersonnelType {
  static const String technician = 'Technician';
  static const String security = 'Security';
  static const String thirdParty = 'Third Party';
}

class Complaint {
  // ── Existing (untouched) ──
  String complaintId;
  String estateId;
  String userId;
  String subjectOfMatter;
  String status;
  DateTime updatedAt;
  DateTime createdAt;

  // ── NEW (nullable) ──
  bool isFacilityMaintenance;
  String? category;
  String? priority;
  String? description;
  List<String>? mediaUrls;

  // Assignment
  String? assignedTechnicianId;
  String? assignedTechnicianName;
  String? assignedTechnicianImageUrl;
  String? assignedPersonnelType;
  DateTime? assignedAt;
  DateTime? acknowledgedAt;

  // Financial
  String? financialApprovalId;
  String? workOrderId;
  double? estimatedCost;

  // SLA
  DateTime? slaResponseDeadline;
  DateTime? slaResolutionDeadline;
  bool? isSlaBreached;

  // Flags
  bool isEmergency;

  // Sign-off
  String? signedOffByResidentId;
  DateTime? signedOffAt;

  /// Optional photos the resident attaches when confirming completion.
  List<String>? signOffPhotoUrls;

  // Damage billing
  String? linkedBillId;

  // Unread tracking
  int unreadCount;
  Map<String, int> unreadCountsByUid;
  String? lastSenderId;

  // Soft-delete
  List<String> deletedForUids;

  Complaint({
    required this.userId,
    required this.complaintId,
    required this.estateId,
    required this.subjectOfMatter,
    required this.status,
    required this.updatedAt,
    required this.createdAt,
    this.isFacilityMaintenance = false,
    this.category,
    this.priority,
    this.description,
    this.mediaUrls,
    this.assignedTechnicianId,
    this.assignedTechnicianName,
    this.assignedTechnicianImageUrl,
    this.assignedPersonnelType,
    this.assignedAt,
    this.acknowledgedAt,
    this.financialApprovalId,
    this.workOrderId,
    this.estimatedCost,
    this.slaResponseDeadline,
    this.slaResolutionDeadline,
    this.isSlaBreached,
    this.isEmergency = false,
    this.signedOffByResidentId,
    this.signedOffAt,
    this.signOffPhotoUrls,
    this.linkedBillId,
    this.unreadCount = 0,
    this.unreadCountsByUid = const {},
    this.lastSenderId,
    this.deletedForUids = const [],
  });

  Complaint copyWith({
    String? complaintId,
    String? estateId,
    String? subjectOfMatter,
    String? status,
    String? userId,
    DateTime? updatedAt,
    DateTime? createdAt,
    bool? isFacilityMaintenance,
    String? category,
    String? priority,
    String? description,
    List<String>? mediaUrls,
    String? assignedTechnicianId,
    String? assignedTechnicianName,
    String? assignedTechnicianImageUrl,
    String? assignedPersonnelType,
    DateTime? assignedAt,
    DateTime? acknowledgedAt,
    String? financialApprovalId,
    String? workOrderId,
    double? estimatedCost,
    DateTime? slaResponseDeadline,
    DateTime? slaResolutionDeadline,
    bool? isSlaBreached,
    bool? isEmergency,
    String? signedOffByResidentId,
    DateTime? signedOffAt,
    List<String>? signOffPhotoUrls,
    String? linkedBillId,
    int? unreadCount,
    Map<String, int>? unreadCountsByUid,
    String? lastSenderId,
    List<String>? deletedForUids,
  }) {
    return Complaint(
      userId: userId ?? this.userId,
      complaintId: complaintId ?? this.complaintId,
      estateId: estateId ?? this.estateId,
      subjectOfMatter: subjectOfMatter ?? this.subjectOfMatter,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
      createdAt: createdAt ?? this.createdAt,
      isFacilityMaintenance: isFacilityMaintenance ?? this.isFacilityMaintenance,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      description: description ?? this.description,
      mediaUrls: mediaUrls ?? this.mediaUrls,
      assignedTechnicianId: assignedTechnicianId ?? this.assignedTechnicianId,
      assignedTechnicianName: assignedTechnicianName ?? this.assignedTechnicianName,
      assignedTechnicianImageUrl: assignedTechnicianImageUrl ?? this.assignedTechnicianImageUrl,
      assignedPersonnelType: assignedPersonnelType ?? this.assignedPersonnelType,
      assignedAt: assignedAt ?? this.assignedAt,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      financialApprovalId: financialApprovalId ?? this.financialApprovalId,
      workOrderId: workOrderId ?? this.workOrderId,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      slaResponseDeadline: slaResponseDeadline ?? this.slaResponseDeadline,
      slaResolutionDeadline: slaResolutionDeadline ?? this.slaResolutionDeadline,
      isSlaBreached: isSlaBreached ?? this.isSlaBreached,
      isEmergency: isEmergency ?? this.isEmergency,
      signedOffByResidentId: signedOffByResidentId ?? this.signedOffByResidentId,
      signedOffAt: signedOffAt ?? this.signedOffAt,
      signOffPhotoUrls: signOffPhotoUrls ?? this.signOffPhotoUrls,
      linkedBillId: linkedBillId ?? this.linkedBillId,
      unreadCount: unreadCount ?? this.unreadCount,
      unreadCountsByUid: unreadCountsByUid ?? this.unreadCountsByUid,
      lastSenderId: lastSenderId ?? this.lastSenderId,
      deletedForUids: deletedForUids ?? this.deletedForUids,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'complaint_id': complaintId,
      'estate_id': estateId,
      'subject_of_matter': subjectOfMatter,
      'status': status,
      'updated_at': updatedAt,
      'created_at': createdAt,
      'user_id': userId,
      'is_facility_maintenance': isFacilityMaintenance,
      'category': category,
      'priority': priority,
      'description': description,
      'media_urls': mediaUrls,
      'assigned_technician_id': assignedTechnicianId,
      'assigned_technician_name': assignedTechnicianName,
      'assigned_technician_img_url': assignedTechnicianImageUrl,
      'assigned_personnel_type': assignedPersonnelType,
      'assigned_at': assignedAt != null ? Timestamp.fromDate(assignedAt!) : null,
      'acknowledged_at': acknowledgedAt != null ? Timestamp.fromDate(acknowledgedAt!) : null,
      'financial_approval_id': financialApprovalId,
      'work_order_id': workOrderId,
      'estimated_cost': estimatedCost,
      'sla_response_deadline': slaResponseDeadline != null ? Timestamp.fromDate(slaResponseDeadline!) : null,
      'sla_resolution_deadline': slaResolutionDeadline != null ? Timestamp.fromDate(slaResolutionDeadline!) : null,
      'is_sla_breached': isSlaBreached,
      'is_emergency': isEmergency,
      'signed_off_by_resident_id': signedOffByResidentId,
      'signed_off_at': signedOffAt != null ? Timestamp.fromDate(signedOffAt!) : null,
      'sign_off_photo_urls': signOffPhotoUrls,
      'linked_bill_id': linkedBillId,
      'unread_count': unreadCount,
      'unread_counts_by_uid': unreadCountsByUid,
      'last_sender_id': lastSenderId,
      'deleted_for_uids': deletedForUids,
    };
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  factory Complaint.fromMap(Map<String, dynamic> map) {
    try {
      final rawUnreadCounts = map['unread_counts_by_uid'];
      return Complaint(
        userId: map['user_id'] as String,
        complaintId: map['complaint_id'] as String,
        estateId: map['estate_id'] as String,
        subjectOfMatter: map['subject_of_matter'] as String,
        status: map['status'] as String,
        updatedAt: _parseDateTime(map['updated_at']) ?? DateTime.now(),
        createdAt: _parseDateTime(map['created_at']) ?? DateTime.now(),
        isFacilityMaintenance: map['is_facility_maintenance'] as bool? ?? false,
        category: map['category'] as String?,
        priority: map['priority'] as String?,
        description: map['description'] as String?,
        mediaUrls: map['media_urls'] != null ? List<String>.from(map['media_urls'] as List<dynamic>) : null,
        assignedTechnicianId: map['assigned_technician_id'] as String?,
        assignedTechnicianName: map['assigned_technician_name'] as String?,
        assignedTechnicianImageUrl: map['assigned_technician_img_url'] as String?,
        assignedPersonnelType: map['assigned_personnel_type'] as String?,
        assignedAt: _parseDateTime(map['assigned_at']),
        acknowledgedAt: _parseDateTime(map['acknowledged_at']),
        financialApprovalId: map['financial_approval_id'] as String?,
        workOrderId: map['work_order_id'] as String?,
        estimatedCost: (map['estimated_cost'] as num?)?.toDouble(),
        slaResponseDeadline: _parseDateTime(map['sla_response_deadline']),
        slaResolutionDeadline: _parseDateTime(map['sla_resolution_deadline']),
        isSlaBreached: map['is_sla_breached'] as bool?,
        isEmergency: map['is_emergency'] as bool? ?? false,
        signedOffByResidentId: map['signed_off_by_resident_id'] as String?,
        signedOffAt: _parseDateTime(map['signed_off_at']),
        signOffPhotoUrls: map['sign_off_photo_urls'] != null
            ? List<String>.from(map['sign_off_photo_urls'] as List<dynamic>)
            : null,
        linkedBillId: map['linked_bill_id'] as String?,
        unreadCount: map['unread_count'] as int? ?? 0,
        unreadCountsByUid: rawUnreadCounts is Map
            ? rawUnreadCounts.map(
                (key, value) => MapEntry(key.toString(), (value as num).toInt()),
              )
            : const {},
        lastSenderId: map['last_sender_id'] as String?,
        deletedForUids: map['deleted_for_uids'] != null
            ? List<String>.from(map['deleted_for_uids'] as List<dynamic>)
            : const [],
      );
    } catch (e, stack) {
      print('DEBUG: Complaint.fromMap failed for map: $map');
      print('DEBUG: Error: $e');
      print('DEBUG: StackTrace: $stack');
      rethrow;
    }

  }

  int unreadCountFor(String uid) {
    if (unreadCountsByUid.containsKey(uid)) {
      return unreadCountsByUid[uid]!;
    }
    return lastSenderId == uid ? 0 : unreadCount;
  }

  String toJson() => json.encode(toMap());

  factory Complaint.fromJson(String source) =>
      Complaint.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'Complaint(complaintId: $complaintId, estateId: $estateId, userId: $userId, subjectOfMatter: $subjectOfMatter, status: $status, updatedAt: $updatedAt, createdAt: $createdAt, isFacilityMaintenance: $isFacilityMaintenance, category: $category, priority: $priority, isEmergency: $isEmergency, unreadCount: $unreadCount, lastSenderId: $lastSenderId)';
  }

  @override
  bool operator ==(covariant Complaint other) {
    if (identical(this, other)) return true;

    return other.complaintId == complaintId &&
        other.estateId == estateId &&
        other.userId == userId &&
        other.subjectOfMatter == subjectOfMatter &&
        other.status == status &&
        other.updatedAt == updatedAt &&
        other.createdAt == createdAt &&
        other.isFacilityMaintenance == isFacilityMaintenance &&
        other.category == category &&
        other.priority == priority &&
        other.description == description &&
        listEquals(other.mediaUrls, mediaUrls) &&
        other.assignedTechnicianId == assignedTechnicianId &&
        other.assignedTechnicianName == assignedTechnicianName &&
        other.assignedTechnicianImageUrl == assignedTechnicianImageUrl &&
        other.assignedPersonnelType == assignedPersonnelType &&
        other.assignedAt == assignedAt &&
        other.acknowledgedAt == acknowledgedAt &&
        other.financialApprovalId == financialApprovalId &&
        other.workOrderId == workOrderId &&
        other.estimatedCost == estimatedCost &&
        other.slaResponseDeadline == slaResponseDeadline &&
        other.slaResolutionDeadline == slaResolutionDeadline &&
        other.isSlaBreached == isSlaBreached &&
        other.isEmergency == isEmergency &&
        other.signedOffByResidentId == signedOffByResidentId &&
        other.signedOffAt == signedOffAt &&
        listEquals(other.signOffPhotoUrls, signOffPhotoUrls) &&
        other.linkedBillId == linkedBillId &&
        other.unreadCount == unreadCount &&
        mapEquals(other.unreadCountsByUid, unreadCountsByUid) &&
        other.lastSenderId == lastSenderId;
  }

  @override
  int get hashCode {
    return complaintId.hashCode ^
        estateId.hashCode ^
        userId.hashCode ^
        subjectOfMatter.hashCode ^
        status.hashCode ^
        updatedAt.hashCode ^
        createdAt.hashCode ^
        isFacilityMaintenance.hashCode ^
        category.hashCode ^
        priority.hashCode ^
        description.hashCode ^
        mediaUrls.hashCode ^
        assignedTechnicianId.hashCode ^
        assignedTechnicianName.hashCode ^
        assignedTechnicianImageUrl.hashCode ^
        assignedPersonnelType.hashCode ^
        assignedAt.hashCode ^
        acknowledgedAt.hashCode ^
        financialApprovalId.hashCode ^
        workOrderId.hashCode ^
        estimatedCost.hashCode ^
        slaResponseDeadline.hashCode ^
        slaResolutionDeadline.hashCode ^
        isSlaBreached.hashCode ^
        isEmergency.hashCode ^
        signedOffByResidentId.hashCode ^
        signedOffAt.hashCode ^
        signOffPhotoUrls.hashCode ^
        linkedBillId.hashCode ^
        unreadCount.hashCode ^
        Object.hashAll(
          unreadCountsByUid.entries.map((entry) => Object.hash(entry.key, entry.value)),
        ) ^
        lastSenderId.hashCode;
  }
}
