import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  notice,
  complaint,
  poll,
  meeting,
  admin,
  invitation,
}

enum NotificationTarget { resident, manager, all }

class NotificationModel {
  String id;
  bool general;
  List<String> targetUid;
  List<String> usersViewed;
  String title;
  String details;
  String notificationTarget;
  DateTime createdDate;
  String estateId;
  String notificationType;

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
    required this.estateId,
  });

  NotificationModel copyWith({
    List<String>? usersViewed,
    String? id,
    List<String>? targetUid,
    bool? general,
    String? notificationTarget,
    String? title,
    String? details,
    DateTime? createdDate,
    String? notificationType,
    String? estateId,
  }) {
    return NotificationModel(
      usersViewed: usersViewed ?? this.usersViewed,
      id: id ?? this.id,
      targetUid: targetUid ?? this.targetUid,
      general: general ?? this.general,
      notificationTarget: notificationTarget ?? this.notificationTarget,
      notificationType: notificationType ?? this.notificationType,
      title: title ?? this.title,
      details: details ?? this.details,
      createdDate: createdDate ?? this.createdDate,
      estateId: estateId ?? this.estateId,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'users_viewed': usersViewed,
      'id': id,
      'target_uid': targetUid,
      'general': general,
      'title': title,
      'details': details,
      'created_date': createdDate,
      'notification_type': notificationType,
      'notification_target': notificationTarget,
      'estate_id': estateId,
    };
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    List<String> targetUids = [];
    List<String> usersViewed = [];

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
    DateTime createdDate;
    if (map['created_date'] is Timestamp) {
      createdDate = (map['created_date'] as Timestamp).toDate();
    } else {
      createdDate = DateTime.parse(map['created_date'] as String);
    }

    return NotificationModel(
      targetUid: targetUids,
      id: map['id'] as String,
      general: map['general'] as bool,
      usersViewed: usersViewed,
      notificationTarget: map['notification_target'] as String,
      notificationType: map['notification_type'] as String,
      title: map['title'] as String,
      details: map['details'] as String,
      createdDate: createdDate,
      estateId: map['estate_id'] as String,
    );
  }

  String toJson() => json.encode(toMap());

  factory NotificationModel.fromJson(String source) =>
      NotificationModel.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'NotificationModel(title: $title, details: $details, createdDate: $createdDate, estateId: $estateId)';
  }

  @override
  bool operator ==(covariant NotificationModel other) {
    if (identical(this, other)) return true;

    return other.title == title &&
        other.details == details &&
        other.createdDate == createdDate &&
        other.estateId == estateId;
  }

  @override
  int get hashCode {
    return title.hashCode ^
        details.hashCode ^
        createdDate.hashCode ^
        estateId.hashCode;
  }
}
