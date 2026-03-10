// import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
// import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
// import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
// import 'package:filter_housing_management_app/src/modules/payments/controller/payment_controller.dart';
// import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
// import 'package:filter_housing_management_app/src/modules/payments/view/payment_history_screen.dart';
// import 'package:filter_housing_management_app/src/modules/payments/widgets/dues_payment_card.dart';
// import 'package:filter_housing_management_app/src/modules/payments/widgets/payment_confirmation_dialog.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:intl/intl.dart';
// import 'package:sizer/sizer.dart';

// /// Payments screen for residents to view their payment status and dues.
// class PaymentsScreen extends ConsumerWidget {
//   const PaymentsScreen({super.key});

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final paymentStatusAsync = ref.watch(myPaymentStatusProvider);
//     final computedStatus = ref.watch(paymentStatusTypeProvider);
//     final configAsync = ref.watch(estatePaymentConfigProvider);

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Payments'),
//       ),
//       body: paymentStatusAsync.when(
//         data: (status) {
//           return SingleChildScrollView(
//             padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Payment Status Card
//                 _buildStatusCard(context, ref, status, computedStatus),

//                 SizedBox(height: 2.h),

//                 // Periodic Dues Section
//                 configAsync.when(
//                   data: (config) {
//                     if (config == null || !config.isConfigured) {
//                       return _buildNoDuesConfiguredCard();
//                     }
//                     return DuesPaymentCard(
//                       config: config,
//                       status: status,
//                       computedStatus: computedStatus,
//                     );
//                   },
//                   loading: () =>
//                       const Center(child: CircularProgressIndicator()),
//                   error: (_, __) => const SizedBox.shrink(),
//                 ),

//                 SizedBox(height: 2.h),

//                 // Optional Bills Section
//                 _buildOptionalBillsSection(ref),

//                 // Payment History Placeholder
//                 _buildPaymentHistoryPlaceholder(context),
//               ],
//             ),
//           );
//         },
//         loading: () => const ShimmerListTileLoader(itemCount: 4),
//         error: (error, _) => Center(
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               const Icon(Icons.error_outline, size: 48, color: Colors.red),
//               const SizedBox(height: 16),
//               Text('Error loading payment status: $error'),
//               const SizedBox(height: 16),
//               ElevatedButton(
//                 onPressed: () => ref.refresh(myPaymentStatusProvider),
//                 child: const Text('Retry'),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildOptionalBillsSection(WidgetRef ref) {
//     final billsAsync = ref.watch(myOptionalBillsProvider);

//     return billsAsync.when(
//       data: (bills) {
//         if (bills.isEmpty) return const SizedBox.shrink();
//         return Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             const Text(
//               'Optional Bills',
//               style: TextStyle(
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             SizedBox(height: 1.h),
//             ...bills.map((bill) => _buildBillCard(ref.context, ref, bill)),
//             SizedBox(height: 2.h),
//           ],
//         );
//       },
//       loading: () => const ShimmerListTileLoader(itemCount: 3),
//       error: (_, __) => const SizedBox.shrink(),
//     );
//   }

//   Widget _buildBillCard(
//     BuildContext context,
//     WidgetRef ref,
//     OneTimeBill bill,
//   ) {
//     final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
//     final userId = ref.read(userProvider).user.value?.uid;
//     final isPaid = userId != null && bill.isPaidByResident(userId);
//     final isExpired = bill.isExpired;

//     // Compute per-bill status
//     Color billStatusColor;
//     String billStatusLabel;
//     IconData billStatusIcon;

//     if (isPaid) {
//       billStatusColor = Colors.green;
//       billStatusLabel = 'Paid';
//       billStatusIcon = Icons.check_circle;
//     } else if (isExpired) {
//       billStatusColor = Colors.grey;
//       billStatusLabel = 'Expired';
//       billStatusIcon = Icons.event_busy;
//     } else if (userId != null) {
//       final billStatus = computeBillStatus(bill, userId);
//       switch (billStatus) {
//         case PaymentStatusType.active:
//           billStatusColor = Colors.green;
//           billStatusLabel = 'Active';
//           billStatusIcon = Icons.check_circle;
//           break;
//         case PaymentStatusType.grace:
//           billStatusColor = Colors.orange;
//           billStatusLabel = 'Grace Period';
//           billStatusIcon = Icons.schedule;
//           break;
//         case PaymentStatusType.restricted:
//           billStatusColor = Colors.red;
//           billStatusLabel = 'Restricted';
//           billStatusIcon = Icons.block;
//           break;
//       }
//     } else {
//       billStatusColor = Colors.grey;
//       billStatusLabel = 'Unknown';
//       billStatusIcon = Icons.help_outline;
//     }

//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: Colors.grey.shade200),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.05),
//             blurRadius: 8,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Expanded(
//                 child: Text(
//                   bill.title,
//                   style: const TextStyle(
//                     fontSize: 16,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//               ),
//               Container(
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: billStatusColor.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Icon(billStatusIcon, color: billStatusColor, size: 14),
//                     const SizedBox(width: 4),
//                     Text(
//                       billStatusLabel,
//                       style: TextStyle(
//                         color: billStatusColor,
//                         fontSize: 12,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 8),
//           Text(
//             currencyFormat.format(bill.amount),
//             style: const TextStyle(
//               fontSize: 20,
//               fontWeight: FontWeight.bold,
//               color: Color(0xFF2FB9B1),
//             ),
//           ),
//           if (bill.description != null && bill.description!.isNotEmpty) ...[
//             const SizedBox(height: 8),
//             Text(
//               bill.description!,
//               style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
//             ),
//           ],
//           const SizedBox(height: 16),
//           if (!isPaid && !isExpired)
//             SizedBox(
//               width: double.infinity,
//               child: OutlinedButton(
//                 onPressed: () {
//                   PaymentConfirmationDialog.show(
//                     context: context,
//                     title: 'Pay Optional Bill',
//                     amount: bill.amount,
//                     description: bill.title,
//                     onConfirm: (ref) async {
//                       final controller =
//                           ref.read(paymentControllerProvider.notifier);
//                       return controller.payBill(bill.billId, amount: bill.amount);
//                     },
//                   );
//                 },
//                 style: OutlinedButton.styleFrom(
//                   foregroundColor: const Color(0xFF2FB9B1),
//                   side: const BorderSide(color: Color(0xFF2FB9B1)),
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                 ),
//                 child: const Text('Pay Bill'),
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   Widget _buildStatusCard(BuildContext context, WidgetRef ref,
//       ResidentPaymentStatus? status, PaymentStatusType? computedStatus) {
//     if (status == null) {
//       return _buildNoPaymentDataCard();
//     }

//     final effectiveStatus = computedStatus ?? status.status;
//     Color statusColor;
//     IconData statusIcon;
//     String statusTitle;
//     String statusMessage;

//     switch (effectiveStatus) {
//       case PaymentStatusType.active:
//         statusColor = Colors.green;
//         statusIcon = Icons.check_circle;
//         statusTitle = 'Good Standing';
//         statusMessage = 'Your payments are up to date';
//         break;
//       case PaymentStatusType.grace:
//         statusColor = Colors.orange;
//         statusIcon = Icons.schedule;
//         statusTitle = 'Grace Period';
//         final graceEndDate = ref.watch(closestGraceEndDateProvider);
//         final daysLeft = graceEndDate != null
//             ? graceEndDate.difference(DateTime.now()).inDays
//             : 0;
//         statusMessage =
//             'Payment overdue. ${daysLeft > 0 ? "$daysLeft days" : "Less than a day"} remaining';
//         break;
//       case PaymentStatusType.restricted:
//         statusColor = Colors.red;
//         statusIcon = Icons.warning;
//         statusTitle = 'Restricted';
//         statusMessage = 'Some features are limited due to payment status';
//         break;
//     }

//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [statusColor, statusColor.withOpacity(0.7)],
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//         ),
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: statusColor.withOpacity(0.3),
//             blurRadius: 10,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(12),
//             decoration: BoxDecoration(
//               color: Colors.white.withOpacity(0.2),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: Icon(statusIcon, color: Colors.white, size: 32),
//           ),
//           const SizedBox(width: 16),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   statusTitle,
//                   style: const TextStyle(
//                     color: Colors.white,
//                     fontSize: 20,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 Text(
//                   statusMessage,
//                   style: TextStyle(
//                     color: Colors.white.withOpacity(0.9),
//                     fontSize: 14,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildNoPaymentDataCard() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: Colors.grey.shade100,
//         borderRadius: BorderRadius.circular(16),
//       ),
//       child: Row(
//         children: [
//           Icon(Icons.info_outline, color: Colors.grey.shade600, size: 32),
//           const SizedBox(width: 16),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'No Payment Data',
//                   style: TextStyle(
//                     color: Colors.grey.shade700,
//                     fontSize: 18,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 Text(
//                   'Your payment status will appear here once configured by your estate.',
//                   style: TextStyle(
//                     color: Colors.grey.shade600,
//                     fontSize: 13,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildNoDuesConfiguredCard() {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.blue.shade50,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: Colors.blue.shade100),
//       ),
//       child: Row(
//         children: [
//           Icon(Icons.info_outline, color: Colors.blue.shade700),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Text(
//               'Estate dues have not been configured yet. Check back later.',
//               style: TextStyle(color: Colors.blue.shade700, fontSize: 13),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildPaymentHistoryPlaceholder(BuildContext context) {
//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: Colors.grey.shade200),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.05),
//             blurRadius: 10,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: InkWell(
//         onTap: () {
//           Navigator.push(
//             context,
//             MaterialPageRoute(
//               builder: (context) => const PaymentHistoryScreen(),
//             ),
//           );
//         },
//         borderRadius: BorderRadius.circular(12),
//         child: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(10),
//                 decoration: BoxDecoration(
//                   color: const Color(0xFF2FB9B1).withOpacity(0.1),
//                   shape: BoxShape.circle,
//                 ),
//                 child: const Icon(Icons.history,
//                     color: Color(0xFF2FB9B1), size: 24),
//               ),
//               const SizedBox(width: 16),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'Payment History',
//                       style: TextStyle(
//                         fontWeight: FontWeight.bold,
//                         fontSize: 16,
//                         color: Colors.grey.shade800,
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       'View all your past transactions and receipts',
//                       style: TextStyle(
//                         fontSize: 13,
//                         color: Colors.grey.shade600,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               Icon(Icons.chevron_right, color: Colors.grey.shade400),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

