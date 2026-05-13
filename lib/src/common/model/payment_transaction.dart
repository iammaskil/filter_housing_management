import 'package:cloud_firestore/cloud_firestore.dart';

enum PaymentTransactionType {
  dues,
  oneTimeBill,
  rent,
  other,
}

enum PaymentTransactionStatus {
  success,
  pending,
  failed,
}

class PaymentTransaction {
  final String id;
  final String residentId;
  final String residentName;
  final String estateId;
  final int amount;
  final PaymentTransactionType type;
  final String description;
  final String periodDescription; // e.g. "Jan 2026", "2026 Dues"
  final DateTime paymentDate;
  final String paymentMethod;
  final String reference;
  final PaymentTransactionStatus status;
  final String? receiptUrl;
  final String? billId;

  PaymentTransaction({
    required this.id,
    required this.residentId,
    required this.residentName,
    required this.estateId,
    required this.amount,
    required this.type,
    required this.description,
    required this.periodDescription,
    required this.paymentDate,
    required this.paymentMethod,
    required this.reference,
    required this.status,
    this.receiptUrl,
    this.billId,
  });

  factory PaymentTransaction.fromMap(Map<String, dynamic> map, String id) {
    return PaymentTransaction(
      id: id,
      residentId: map['resident_id'] as String? ?? '',
      residentName: map['resident_name'] as String? ?? 'Unknown Resident',
      estateId: map['estate_id'] as String? ?? '',
      amount: map['amount'] as int? ?? 0,
      type: PaymentTransactionType.values.firstWhere(
        (e) => e.name == (map['type'] as String?),
        orElse: () => PaymentTransactionType.other,
      ),
      description: map['description'] as String? ?? '',
      periodDescription: map['period_description'] as String? ?? '',
      paymentDate:
          (map['payment_date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paymentMethod: map['payment_method'] as String? ?? 'Unknown',
      reference: map['reference'] as String? ?? '',
      status: PaymentTransactionStatus.values.firstWhere(
        (e) => e.name == (map['status'] as String?),
        orElse: () => PaymentTransactionStatus.success,
      ),
      receiptUrl: map['receipt_url'] as String?,
      billId: map['bill_id'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'resident_id': residentId,
      'resident_name': residentName,
      'estate_id': estateId,
      'amount': amount,
      'type': type.name,
      'description': description,
      'period_description': periodDescription,
      'payment_date': Timestamp.fromDate(paymentDate),
      'payment_method': paymentMethod,
      'reference': reference,
      'status': status.name,
      'receipt_url': receiptUrl,
      if (billId != null) 'bill_id': billId,
    };
  }
}
