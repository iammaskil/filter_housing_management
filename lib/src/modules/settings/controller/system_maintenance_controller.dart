import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SystemMaintenanceState {
  final bool isEnabled;
  final DateTime? endTime;
  final String? message;

  SystemMaintenanceState({
    required this.isEnabled,
    this.endTime,
    this.message,
  });

  factory SystemMaintenanceState.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return SystemMaintenanceState(isEnabled: false);
    }
    final endTimeStamp = map['end_time'] as Timestamp?;
    return SystemMaintenanceState(
      isEnabled: map['is_enabled'] as bool? ?? false,
      endTime: endTimeStamp?.toDate(),
      message: map['message'] as String?,
    );
  }
}

final systemMaintenanceProvider = StreamProvider.autoDispose<SystemMaintenanceState>((ref) {
  return FirebaseFirestore.instance
      .collection('system_settings')
      .doc('maintenance')
      .snapshots()
      .map((snapshot) {
        if (!snapshot.exists || snapshot.data() == null) {
          return SystemMaintenanceState(isEnabled: false);
        }
        return SystemMaintenanceState.fromMap(snapshot.data()!);
      });
});
