import 'package:filter_housing_management_app/src/common/model/payment_transaction.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ReceiptDialog extends StatelessWidget {
  final PaymentTransaction transaction;

  const ReceiptDialog({super.key, required this.transaction});

  static Future<void> show(
      BuildContext context, PaymentTransaction transaction) {
    return showDialog(
      context: context,
      builder: (context) => ReceiptDialog(transaction: transaction),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat = DateFormat('MMM d, yyyy h:mm a');

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFF2FB9B1),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Column(
              children: [
                const Icon(Icons.receipt_long, color: Colors.white, size: 48),
                const SizedBox(height: 12),
                Text(
                  'Payment Receipt',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  currencyFormat.format(transaction.amount),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          // Details
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildRow('Description', transaction.description),
                _buildRow('Period', transaction.periodDescription),
                _buildRow('Date', dateFormat.format(transaction.paymentDate)),
                _buildRow('Reference', transaction.reference),
                _buildRow('Method', transaction.paymentMethod),
                _buildRow(
                  'Status',
                  transaction.status.name.toUpperCase(),
                  valueColor: _getStatusColor(transaction.status),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Close Button
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              foregroundColor: Colors.grey.shade700,
            ),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? Colors.black87,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(PaymentTransactionStatus status) {
    switch (status) {
      case PaymentTransactionStatus.success:
        return Colors.green;
      case PaymentTransactionStatus.pending:
        return Colors.orange;
      case PaymentTransactionStatus.failed:
        return Colors.red;
    }
  }
}
