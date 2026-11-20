import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/utils/safe_firestore.dart';

class ComplaintWorkOrderResolver {
  const ComplaintWorkOrderResolver._();

  static Future<DocumentReference<Map<String, dynamic>>?> resolve({
    required FirebaseFirestore db,
    required String estateId,
    required String complaintId,
    required Map<String, dynamic> complaintData,
  }) async {
    final workOrders =
        db.collection('estates').doc(estateId).collection('work_orders');
    final workOrderNumber = complaintData['work_order_id']?.toString() ?? '';

    if (workOrderNumber.isNotEmpty) {
      final matches = await workOrders
          .where('wo_number', isEqualTo: workOrderNumber)
          .limit(1)
          .get()
          .timeout(SafeFirestore.defaultTimeout);
      if (matches.docs.isNotEmpty) return matches.docs.first.reference;
    }

    final directOrder = await workOrders
        .doc(complaintId)
        .get()
        .timeout(SafeFirestore.defaultTimeout);
    if (directOrder.exists) return directOrder.reference;

    final historicalOrders = await workOrders
        .where(
          FieldPath.documentId,
          isGreaterThanOrEqualTo: '${complaintId}_',
        )
        .where(
          FieldPath.documentId,
          isLessThanOrEqualTo: '${complaintId}_\uf8ff',
        )
        .limit(1)
        .get()
        .timeout(SafeFirestore.defaultTimeout);
    if (historicalOrders.docs.isNotEmpty) {
      return historicalOrders.docs.first.reference;
    }

    final linkedOrders = await workOrders
        .where('complaint_id', isEqualTo: complaintId)
        .limit(1)
        .get()
        .timeout(SafeFirestore.defaultTimeout);
    return linkedOrders.docs.isEmpty ? null : linkedOrders.docs.first.reference;
  }
}
