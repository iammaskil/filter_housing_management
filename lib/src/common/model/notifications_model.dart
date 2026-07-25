import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  notice,
  complaint,
  poll,
  meeting,
  admin,
  invitation,
  feature,
  facilityMaintenance,
  accessCard,
  payment,
  resident,
  incident,
  complaintWorkOrder,
  access,
  paymentDue,
  graceStarted,
  restrictionApplied,
  duesChanged,
  newMandatoryBill,
  patrol,
}

enum NotificationTarget { resident, manager, all }

class NotificationModel {
  String id;
  bool general;
  List<String> targetUid;
  List<String> targetStreets;
  List<String> usersViewed;
  String title;
  String details;
  String notificationTarget;
  DateTime createdDate;
  DateTime? expiresAt;
  DateTime? updatedAt;
  List<String> pinnedBy;
  List<String>? estateIds;
  String estateId;
  String notificationType;
  String source; // 'admin' or 'estate'
  bool? isShownToResident;

  NotificationModel({
    required this.usersViewed,
    required this.targetUid,
    required this.general,
    required this.notificationTarget,
    required this.id,
    required this.title,
    required this.details,
    required this.notificationType,
    required this.createdDate,
    this.expiresAt,
    this.updatedAt,
    this.pinnedBy = const [],
    this.estateIds,
    required this.estateId,
    List<String>? targetStreets,
    this.source = 'estate',
    this.isShownToResident,
  }) : targetStreets = targetStreets ?? [];

  NotificationModel copyWith({
    List<String>? usersViewed,
    String? id,
    List<String>? targetUid,
    List<String>? targetStreets,
    bool? general,
    String? notificationTarget,
    String? title,
    String? details,
    DateTime? createdDate,
    DateTime? expiresAt,
    DateTime? updatedAt,
    String? notificationType,
    List<String>? pinnedBy,
    List<String>? estateIds,
    String? estateId,
    String? source,
    bool? isShownToResident,
  }) {
    return NotificationModel(
      usersViewed: usersViewed ?? this.usersViewed,
      id: id ?? this.id,
      targetUid: targetUid ?? this.targetUid,
      targetStreets: targetStreets ?? this.targetStreets,
      general: general ?? this.general,
      notificationTarget: notificationTarget ?? this.notificationTarget,
      notificationType: notificationType ?? this.notificationType,
      title: title ?? this.title,
      details: details ?? this.details,
      createdDate: createdDate ?? this.createdDate,
      expiresAt: expiresAt ?? this.expiresAt,
      updatedAt: updatedAt ?? this.updatedAt,
      pinnedBy: pinnedBy ?? this.pinnedBy,
      estateIds: estateIds ?? this.estateIds,
      estateId: estateId ?? this.estateId,
      source: source ?? this.source,
      isShownToResident: isShownToResident ?? this.isShownToResident,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'users_viewed': usersViewed,
      'target_streets': targetStreets,
      'id': id,
      'target_uid': targetUid,
      'general': general,
      'title': title,
      'details': details,
      'created_date': createdDate,
      'expires_at': expiresAt,
      'updated_at': updatedAt,
      'pinned_by': pinnedBy,
      'estate_ids': estateIds,
      'notification_type': notificationType,
      'notification_target': notificationTarget,
      'estate_id': estateId,
      'source': source,
      'is_shown_to_resident': isShownToResident,
    };
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    List<String> targetUids = [];
    List<String> targetStreets = [];
    List<String> usersViewed = [];
    List<String> pinnedByList = [];
    List<String>? estateIdsList;

    if (map['target_uid'] != null) {
      for (var item in map['target_uid']) {
        targetUids.add(item);
      }
    }

    if (map['users_viewed'] != null) {
      for (var item in map['users_viewed']) {
        usersViewed.add(item);
      }
    }

    if (map['target_streets'] != null) {
      for (var item in map['target_streets']) {
        targetStreets.add(item);
      }
    }

    if (map['pinned_by'] != null) {
      for (var item in map['pinned_by']) {
        pinnedByList.add(item);
      }
    }

    if (map['estate_ids'] != null) {
      estateIdsList = [];
      for (var item in map['estate_ids']) {
        estateIdsList.add(item);
      }
    }

    // Handle created_date as either Timestamp or String
    DateTime parsedDate;
    final createdDateValue = map['created_date'];
    if (createdDateValue is Timestamp) {
      parsedDate = createdDateValue.toDate();
    } else if (createdDateValue is String) {
      parsedDate = DateTime.parse(createdDateValue);
    } else {
      parsedDate = DateTime.now();
    }

    DateTime? expiresAt;
    if (map['expires_at'] != null) {
      if (map['expires_at'] is Timestamp) {
        expiresAt = (map['expires_at'] as Timestamp).toDate();
      } else if (map['expires_at'] is String) {
        expiresAt = DateTime.parse(map['expires_at'] as String);
      }
    }

    // Handle updated_at
    DateTime? updatedAt;
    if (map['updated_at'] != null) {
      if (map['updated_at'] is Timestamp) {
        updatedAt = (map['updated_at'] as Timestamp).toDate();
      } else if (map['updated_at'] is String) {
        updatedAt = DateTime.parse(map['updated_at'] as String);
      }
    }

        String? details;
    if (map['details'] != null) {
      details = map['details'] as String;
    }

    // notification target
    String? notificationTarget;
    if (map['notification_target'] != null) {
      notificationTarget = map['notification_target'] as String;
    }

    return NotificationModel(
      targetUid: targetUids,
      targetStreets: targetStreets,
      id: map['id'] as String,
      general: map['general'] as bool,
      usersViewed: usersViewed,
      notificationTarget: notificationTarget ?? '',
      notificationType:
          map['notification_type'] as String? ?? NotificationType.notice.name,
      title: map['title'] as String,
      details: details ?? '',
      createdDate: parsedDate,
      expiresAt: expiresAt,
      updatedAt: updatedAt,
      pinnedBy: pinnedByList,
      estateIds: estateIdsList,
      estateId: map['estate_id'] as String,
      source: map['source'] as String? ?? 'estate',
      isShownToResident: map['is_shown_to_resident'] as bool?,
    );
  }

  String toJson() => json.encode(toMap());

  factory NotificationModel.fromJson(String source) =>
      NotificationModel.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'NotificationModel(title: $title, details: $details, createdDate: $createdDate, estateId: $estateId, isShownToResident: $isShownToResident)';
  }

  @override
  bool operator ==(covariant NotificationModel other) {
    if (identical(this, other)) return true;

    return other.title == title &&
        other.details == details &&
        other.createdDate == createdDate &&
        other.estateId == estateId &&
        other.isShownToResident == isShownToResident;
  }

  @override
  int get hashCode {
    return title.hashCode ^
        details.hashCode ^
        createdDate.hashCode ^
        estateId.hashCode ^
        isShownToResident.hashCode;
  }
}

