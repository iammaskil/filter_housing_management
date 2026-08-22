import 'package:cloud_firestore/cloud_firestore.dart';

class EmailChangeRequest {
  final String id;
  final String uid;
  final String estateId;
  final String estateName;
  final String userName;
  final String userPhone;
  final String currentEmail;
  final String newEmail;
  final String reason;
  final String status; // 'pending' | 'approved' | 'rejected'
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? rejectionReason;

  EmailChangeRequest({
    required this.id,
    required this.uid,
    required this.estateId,
    required this.estateName,
    required this.userName,
    required this.userPhone,
    required this.currentEmail,
    required this.newEmail,
    required this.reason,
    required this.status,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.rejectionReason,
  });

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uid': uid,
      'estate_id': estateId,
      'estate_name': estateName,
      'user_name': userName,
      'user_phone': userPhone,
      'current_email': currentEmail,
      'new_email': newEmail,
      'reason': reason,
      'status': status,
      'submitted_at': Timestamp.fromDate(submittedAt),
      if (reviewedAt != null) 'reviewed_at': Timestamp.fromDate(reviewedAt!),
      if (reviewedBy != null) 'reviewed_by': reviewedBy,
      if (rejectionReason != null) 'rejection_reason': rejectionReason,
    };
  }

  factory EmailChangeRequest.fromMap(Map<String, dynamic> map, [String? docId]) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return DateTime.now();
    }

    return EmailChangeRequest(
      id: map['id'] ?? docId ?? '',
      uid: map['uid'] ?? '',
      estateId: map['estate_id'] ?? map['estateId'] ?? '',
      estateName: map['estate_name'] ?? map['estateName'] ?? '',
      userName: map['user_name'] ?? map['userName'] ?? '',
      userPhone: map['user_phone'] ?? map['userPhone'] ?? '',
      currentEmail: map['current_email'] ?? map['currentEmail'] ?? '',
      newEmail: map['new_email'] ?? map['newEmail'] ?? '',
      reason: map['reason'] ?? '',
      status: map['status'] ?? 'pending',
      submittedAt: parseDate(map['submitted_at'] ?? map['submittedAt']),
      reviewedAt: map['reviewed_at'] != null ? parseDate(map['reviewed_at']) : null,
      reviewedBy: map['reviewed_by'],
      rejectionReason: map['rejection_reason'] ?? map['rejectionReason'],
    );
  }

  EmailChangeRequest copyWith({
    String? id,
    String? uid,
    String? estateId,
    String? estateName,
    String? userName,
    String? userPhone,
    String? currentEmail,
    String? newEmail,
    String? reason,
    String? status,
    DateTime? submittedAt,
    DateTime? reviewedAt,
    String? reviewedBy,
    String? rejectionReason,
  }) {
    return EmailChangeRequest(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      estateId: estateId ?? this.estateId,
      estateName: estateName ?? this.estateName,
      userName: userName ?? this.userName,
      userPhone: userPhone ?? this.userPhone,
      currentEmail: currentEmail ?? this.currentEmail,
      newEmail: newEmail ?? this.newEmail,
      reason: reason ?? this.reason,
      status: status ?? this.status,
      submittedAt: submittedAt ?? this.submittedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }
}
