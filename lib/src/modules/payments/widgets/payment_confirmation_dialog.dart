// import 'package:filter_housing_management_app/src/modules/payments/controller/payment_controller.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:intl/intl.dart';

// /// Reusable payment confirmation dialog.
// ///
// /// Shows amount, description, and a "Confirm Payment" button.
// /// On confirm: calls the appropriate controller method, shows feedback.
// class PaymentConfirmationDialog extends ConsumerStatefulWidget {
//   /// Title shown at the top (e.g., "Pay Estate Dues", "Pay Security Levy").
//   final String title;

//   /// Amount to pay in Naira.
//   final int amount;

//   /// Optional description / subtitle.
//   final String? description;

//   /// Called when payment is confirmed. Returns true if successful.
//   final Future<bool> Function(WidgetRef ref) onConfirm;

//   const PaymentConfirmationDialog({
//     super.key,
//     required this.title,
//     required this.amount,
//     this.description,
//     required this.onConfirm,
//   });

//   /// Shows the dialog and returns true if payment was successful.
//   static Future<bool> show({
//     required BuildContext context,
//     required String title,
//     required int amount,
//     String? description,
//     required Future<bool> Function(WidgetRef ref) onConfirm,
//   }) async {
//     final result = await showDialog<bool>(
//       context: context,
//       barrierDismissible: false,
//       builder: (context) => PaymentConfirmationDialog(
//         title: title,
//         amount: amount,
//         description: description,
//         onConfirm: onConfirm,
//       ),
//     );
//     return result ?? false;
//   }

//   @override
//   ConsumerState<PaymentConfirmationDialog> createState() =>
//       _PaymentConfirmationDialogState();
// }

// class _PaymentConfirmationDialogState
//     extends ConsumerState<PaymentConfirmationDialog> {
//   bool _isProcessing = false;

//   @override
//   Widget build(BuildContext context) {
//     final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);

//     return AlertDialog(
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//       title: Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               color:AppColors.primary.shade50,
//               shape: BoxShape.circle,
//             ),
//             child: Icon(Icons.payment, color:AppColors.primary.shade700),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Text(
//               widget.title,
//               style: const TextStyle(fontSize: 18),
//             ),
//           ),
//         ],
//       ),
//       content: Column(
//         mainAxisSize: MainAxisSize.min,
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Amount display
//           Container(
//             width: double.infinity,
//             padding: const EdgeInsets.all(16),
//             decoration: BoxDecoration(
//               color: Colors.grey.shade50,
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(color: Colors.grey.shade200),
//             ),
//             child: Column(
//               children: [
//                 const Text(
//                   'Amount',
//                   style: TextStyle(
//                     fontSize: 13,
//                     color: Colors.grey,
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 Text(
//                   currencyFormat.format(widget.amount),
//                   style: const TextStyle(
//                     fontSize: 28,
//                     fontWeight: FontWeight.bold,
//                     color: Color(0xFF2FB9B1),
//                   ),
//                 ),
//               ],
//             ),
//           ),

//           if (widget.description != null) ...[
//             const SizedBox(height: 12),
//             Text(
//               widget.description!,
//               style: TextStyle(
//                 color: Colors.grey.shade600,
//                 fontSize: 13,
//               ),
//             ),
//           ],

//           const SizedBox(height: 16),

//           // Placeholder notice
//           Container(
//             padding: const EdgeInsets.all(10),
//             decoration: BoxDecoration(
//               color: Colors.amber.shade50,
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: Colors.amber.shade200),
//             ),
//             child: Row(
//               children: [
//                 Icon(Icons.info_outline,
//                     size: 16, color: Colors.amber.shade700),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Text(
//                     'This is a placeholder. Payment gateway coming soon.',
//                     style: TextStyle(
//                       fontSize: 11,
//                       color: Colors.amber.shade700,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//       actions: [
//         TextButton(
//           onPressed:
//               _isProcessing ? null : () => Navigator.of(context).pop(false),
//           child: const Text('Cancel'),
//         ),
//         ElevatedButton(
//           onPressed: _isProcessing ? null : _handleConfirm,
//           style: ElevatedButton.styleFrom(
//             backgroundColor:AppColors.primary,
//             shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(8),
//             ),
//           ),
//           child: _isProcessing
//               ? const SizedBox(
//                   width: 20,
//                   height: 20,
//                   child: CircularProgressIndicator(
//                     strokeWidth: 2,
//                     color: Colors.white,
//                   ),
//                 )
//               : const Text(
//                   'Confirm Payment',
//                   style: TextStyle(color: Colors.white),
//                 ),
//         ),
//       ],
//     );
//   }

//   Future<void> _handleConfirm() async {
//     setState(() => _isProcessing = true);

//     final success = await widget.onConfirm(ref);

//     if (mounted) {
//       Navigator.of(context).pop(success);

//       if (success) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('Payment confirmed!'),
//             backgroundColor:AppColors.primary,
//           ),
//         );
//       } else {
//         final error = ref.read(paymentControllerProvider).error;
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(error ?? 'Payment failed'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     }
//   }
// }
