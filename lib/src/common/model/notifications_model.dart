import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Standardized notification categories
enum NotificationCategory {
  notice,              // General notices, announcements, billing/dues updates, payment reminders
  access,              // NFC Gate Tap scans (Entry/Exit)
  invitation,          // Guest gate passes
  poll,                // Community voting & polls
  meeting,             // Town halls & meetings
  complaint,           // Resident complaints & work orders
  facilityMaintenance, // Facility bookings & work orders
  incident,            // Panic alerts & security triggers
  resident,            // Resident onboarding & household updates
  patrol,              // Guard patrol notifications
  admin,               // Platform admin notifications
  feature,             // New feature announcements
}

/// Backward compatible alias for NotificationCategory
typedef NotificationType = NotificationCategory;

class NotificationModel {
  String id;
  String title;
  String details;
  String notificationType; // 'notice', 'access', 'invitation', 'poll', 'meeting', 'complaint', 'facilityMaintenance', 'incident', 'resident', 'patrol', 'admin', 'feature'
  String source; // 'admin' | 'estate'
  DateTime createdDate;
  DateTime? expiresAt;
  DateTime? updatedAt;
  String estateId; // Originating estate ID (or empty for platform-wide admin notices)

  // ── Estate-Level Direct Targeting (Single source of truth) ──
  List<String> targetUid; // Exact recipient user UIDs for estate notifications

  // ── Admin Broad Targeting Fields ─────────────────────────
  String? recipientType; // 'estates' | 'staff'
  List<String> resolvedEstateIds; // Target estate IDs (empty = all estates)
  bool includeResidents; // In 'estates' mode: whether residents also see the notice
  String? staffType; // In 'staff' mode: 'all' | 'global' | 'local'

  // ── Bookkeeping & Delivery ───────────────────────────────
  List<String> usersViewed; // UIDs of users who opened/marked read
  List<String> pinnedBy; // UIDs of users who pinned notice
  String? dispatchId; // UUID for idempotency
  Map<String, dynamic>? deliveryStatus; // e.g. {'push': 'sent'}

  // ── Navigation & Context ─────────────────────────────────
  String? accessTargetType; // 'principal' | 'dependent' (for NFC gate taps)
  String? targetId; // Context entity ID
  NotificationNavigationPayload? navigation;

  NotificationModel({
    required this.id,
    required this.title,
    required this.details,
    required this.notificationType,
    required this.createdDate,
    this.source = 'estate',
    this.expiresAt,
    this.updatedAt,
    this.estateId = '',
    List<String>? targetUid,
    this.recipientType,
    List<String>? resolvedEstateIds,
    this.includeResidents = false,
    this.staffType,
    List<String>? usersViewed,
    List<String>? pinnedBy,
    this.dispatchId,
    this.deliveryStatus,
    this.accessTargetType,
    this.targetId,
    this.navigation,
  })  : targetUid = targetUid ?? [],
        resolvedEstateIds = resolvedEstateIds ?? [],
        usersViewed = usersViewed ?? [],
        pinnedBy = pinnedBy ?? [];

  NotificationModel copyWith({
    String? id,
    String? title,
    String? details,
    String? notificationType,
    String? source,
    DateTime? createdDate,
    DateTime? expiresAt,
    DateTime? updatedAt,
    String? estateId,
    List<String>? targetUid,
    String? recipientType,
    List<String>? resolvedEstateIds,
    bool? includeResidents,
    String? staffType,
    List<String>? usersViewed,
    List<String>? pinnedBy,
    String? dispatchId,
    Map<String, dynamic>? deliveryStatus,
    String? accessTargetType,
    String? targetId,
    NotificationNavigationPayload? navigation,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      details: details ?? this.details,
      notificationType: notificationType ?? this.notificationType,
      source: source ?? this.source,
      createdDate: createdDate ?? this.createdDate,
      expiresAt: expiresAt ?? this.expiresAt,
      updatedAt: updatedAt ?? this.updatedAt,
      estateId: estateId ?? this.estateId,
      targetUid: targetUid ?? this.targetUid,
      recipientType: recipientType ?? this.recipientType,
      resolvedEstateIds: resolvedEstateIds ?? this.resolvedEstateIds,
      includeResidents: includeResidents ?? this.includeResidents,
      staffType: staffType ?? this.staffType,
      usersViewed: usersViewed ?? this.usersViewed,
      pinnedBy: pinnedBy ?? this.pinnedBy,
      dispatchId: dispatchId ?? this.dispatchId,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      accessTargetType: accessTargetType ?? this.accessTargetType,
      targetId: targetId ?? this.targetId,
      navigation: navigation ?? this.navigation,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'details': details,
      'notification_type': notificationType,
      'source': source,
      'created_date': createdDate,
      'estate_id': estateId,
      'target_uid': targetUid,
      'users_viewed': usersViewed,
      'pinned_by': pinnedBy,
      'resolved_estate_ids': resolvedEstateIds,
      'include_residents': includeResidents,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (recipientType != null) 'recipient_type': recipientType,
      if (staffType != null) 'staff_type': staffType,
      if (dispatchId != null) 'dispatch_id': dispatchId,
      if (deliveryStatus != null) 'delivery_status': deliveryStatus,
      if (accessTargetType != null) 'access_target_type': accessTargetType,
      if (targetId != null) 'target_id': targetId,
      if (navigation != null) 'navigation': navigation!.toMap(),
    };
  }

  static String parseCategoryString(String? rawType) {
    if (rawType == null || rawType.isEmpty) return 'notice';
    var s = rawType.trim();
    if (s.startsWith('NotificationType.') || s.startsWith('NotificationCategory.')) {
      s = s.split('.').last;
    }
    switch (s) {
      case 'invitation':
      case 'invite':
        return 'invitation';
      case 'meeting':
        return 'meeting';
      case 'poll':
        return 'poll';
      case 'complaint':
      case 'complaintWorkOrder':
      case 'complaint_work_order':
      case 'workOrder':
      case 'work_order':
        return 'complaint';
      case 'facilityMaintenance':
      case 'facility_maintenance':
      case 'facility':
        return 'facilityMaintenance';
      case 'access':
        return 'access';
      case 'incident':
        return 'incident';
      case 'resident':
      case 'unitMember':
      case 'unit_member':
        return 'resident';
      case 'patrol':
        return 'patrol';
      case 'admin':
        return 'admin';
      case 'feature':
        return 'feature';
      case 'notice':
      default:
        return 'notice';
    }
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    List<String> targetUids = [];
    List<String> usersViewed = [];
    List<String> pinnedByList = [];
    List<String> resolvedEstates = [];

    final rawUids = map['target_uid'];
    if (rawUids != null && rawUids is Iterable) {
      for (var item in rawUids) {
        targetUids.add(item.toString());
      }
    }

    if (map['users_viewed'] != null && map['users_viewed'] is Iterable) {
      for (var item in map['users_viewed']) {
        usersViewed.add(item.toString());
      }
    }

    if (map['pinned_by'] != null && map['pinned_by'] is Iterable) {
      for (var item in map['pinned_by']) {
        pinnedByList.add(item.toString());
      }
    }

    final rawResolved = map['resolved_estate_ids'];
    if (rawResolved != null && rawResolved is Iterable) {
      for (var item in rawResolved) {
        resolvedEstates.add(item.toString());
      }
    }

    // Handle created_date
    DateTime parsedDate;
    final createdDateValue = map['created_date'];
    if (createdDateValue is Timestamp) {
      parsedDate = createdDateValue.toDate();
    } else if (createdDateValue is String) {
      parsedDate = DateTime.tryParse(createdDateValue) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    DateTime? expiresAt;
    if (map['expires_at'] != null) {
      if (map['expires_at'] is Timestamp) {
        expiresAt = (map['expires_at'] as Timestamp).toDate();
      } else if (map['expires_at'] is String) {
        expiresAt = DateTime.tryParse(map['expires_at'] as String);
      }
    }

    DateTime? updatedAt;
    if (map['updated_at'] != null) {
      if (map['updated_at'] is Timestamp) {
        updatedAt = (map['updated_at'] as Timestamp).toDate();
      } else if (map['updated_at'] is String) {
        updatedAt = DateTime.tryParse(map['updated_at'] as String);
      }
    }

    String details = (map['details'] as String?) ?? '';
    String notificationType = parseCategoryString(map['notification_type'] as String?);
    String? gateAccessTarget = map['access_target_type'] as String?;

    NotificationNavigationPayload? navPayload;
    if (map['navigation'] != null && map['navigation'] is Map) {
      navPayload = NotificationNavigationPayload.fromMap(Map<String, dynamic>.from(map['navigation']));
    } else if (map['route'] != null || map['entity_id'] != null) {
      navPayload = NotificationNavigationPayload(
        route: (map['route'] as String?) ?? '',
        entityId: (map['entity_id'] as String?) ?? '',
      );
    } else if (notificationType == 'access') {
      navPayload = NotificationNavigationPayload(
        route: '/notification',
        entityId: (map['target_id'] as String?) ?? '',
      );
    } else if (notificationType == 'notice') {
      navPayload = NotificationNavigationPayload(
        route: '/notification',
        entityId: (map['id'] as String?) ?? '',
      );
    }

    return NotificationModel(
      id: (map['id'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      details: details,
      notificationType: notificationType,
      source: (map['source'] as String?) ?? 'estate',
      createdDate: parsedDate,
      expiresAt: expiresAt,
      updatedAt: updatedAt,
      estateId: (map['estate_id'] as String?) ?? '',
      targetUid: targetUids,
      recipientType: map['recipient_type'] as String?,
      resolvedEstateIds: resolvedEstates,
      includeResidents: (map['include_residents'] as bool?) ?? false,
      staffType: map['staff_type'] as String?,
      usersViewed: usersViewed,
      pinnedBy: pinnedByList,
      dispatchId: map['dispatch_id'] as String?,
      deliveryStatus: map['delivery_status'] is Map ? Map<String, dynamic>.from(map['delivery_status']) : null,
      accessTargetType: gateAccessTarget,
      targetId: map['target_id'] as String?,
      navigation: navPayload,
    );
  }

  String toJson() => json.encode(toMap());

  factory NotificationModel.fromJson(String source) =>
      NotificationModel.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'NotificationModel(id: $id, title: $title, details: $details, createdDate: $createdDate, estateId: $estateId, source: $source, notificationType: $notificationType)';
  }

  @override
  bool operator ==(covariant NotificationModel other) {
    if (identical(this, other)) return true;

    return other.id == id &&
        other.title == title &&
        other.details == details &&
        other.createdDate == createdDate &&
        other.estateId == estateId &&
        other.source == source;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        title.hashCode ^
        details.hashCode ^
        createdDate.hashCode ^
        estateId.hashCode ^
        source.hashCode;
  }
}

class NotificationNavigationPayload {
  final String route;
  final String entityId;
  final Map<String, dynamic>? extra;

  NotificationNavigationPayload({
    required this.route,
    required this.entityId,
    this.extra,
  });

  factory NotificationNavigationPayload.fromMap(Map<String, dynamic> map) {
    return NotificationNavigationPayload(
      route: (map['route'] as String?) ?? '',
      entityId: (map['entity_id'] as String?) ?? (map['id'] as String?) ?? '',
      extra: map['extra'] is Map ? Map<String, dynamic>.from(map['extra']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'route': route,
      'entity_id': entityId,
      if (extra != null) 'extra': extra,
    };
  }
}

NotificationType notificationTypeFromString(String? rawType) {
  final cat = NotificationModel.parseCategoryString(rawType);
  for (var value in NotificationType.values) {
    if (value.name == cat) return value;
  }
  return NotificationType.notice;
}
