import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/optional_bill_payment_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class OptionalBillDetailsScreen extends ConsumerWidget {
  final OneTimeBill bill;

  const OptionalBillDetailsScreen({super.key, required this.bill});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the live bill stream so payment changes reflect immediately
    final billsAsync = ref.watch(myBillsProvider);
    final liveBill = billsAsync.whenData((bills) {
      try {
        return bills.firstWhere((b) => b.billId == bill.billId);
      } catch (_) {
        return bill; // Fallback to constructor bill if not found
      }
    });
    final currentBill = liveBill.value ?? bill;

    final userId = ref.read(userProvider).user.value?.uid;
    final isPaid = userId != null && currentBill.isPaidByResident(userId);
    final isExpired = currentBill.isExpired;

    // Compute per-bill status
    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    if (isPaid) {
      statusColor = const Color(0xFF27AE60); // Success Green
      statusLabel = 'Paid';
      statusIcon = Icons.check_circle_rounded;
    } else if (isExpired) {
      statusColor = Colors.grey;
      statusLabel = 'Expired';
      statusIcon = Icons.event_busy_rounded;
    } else if (userId != null) {
      final billStatus = computeBillStatus(currentBill, userId);
      switch (billStatus) {
        case PaymentStatusType.active:
          statusColor = const Color(0xFF2FB9B1); // Brand Teal
          statusLabel = 'Active';
          statusIcon = Icons.verified_user_rounded;
          break;
        case PaymentStatusType.grace:
          statusColor = const Color(0xFFF39C12); // Warning Orange
          statusLabel = 'Grace Period';
          statusIcon = Icons.timer_rounded;
          break;
        case PaymentStatusType.restricted:
          statusColor = const Color(0xFFE74C3C); // Danger Red
          statusLabel = 'Restricted';
          statusIcon = Icons.gpp_bad_rounded;
          break;
      }
    } else {
      statusColor = Colors.grey;
      statusLabel = 'Unknown';
      statusIcon = Icons.help_outline_rounded;
    }

    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat = DateFormat('MMM d, yyyy');

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA), // Light grey background
      appBar: AppBar(
        title: const Text(
          'Bill Details',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 2,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          statusColor,
                          statusColor.withOpacity(0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: statusColor.withOpacity(0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                currentBill.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(
                                    color: Colors.white.withOpacity(0.2)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(statusIcon,
                                      color: Colors.white, size: 14),
                                  const SizedBox(width: 6),
                                  Text(
                                    statusLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Total Amount',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          currencyFormat.format(currentBill.amount),
                          style: const TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Details Section
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Text(
                      'DETAILS',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        if (currentBill.description != null &&
                            currentBill.description!.isNotEmpty) ...[
                          _buildModernRow(
                            label: 'Description',
                            value: currentBill.description!,
                            icon: Icons.notes_rounded,
                            isLongText: true,
                          ),
                          _buildDivider(),
                        ],
                        _buildModernRow(
                          label: 'Date Created',
                          value: dateFormat.format(currentBill.createdAt),
                          icon: Icons.calendar_today_rounded,
                        ),
                        if (currentBill.expiryDate != null) ...[
                          _buildDivider(),
                          _buildModernRow(
                            label: 'Due Date',
                            value: dateFormat.format(currentBill.expiryDate!),
                            icon: Icons.event_available_rounded,
                            valueColor: isExpired ? Colors.red : null,
                          ),
                        ],
                        if (currentBill.gracePeriodDays != null) ...[
                          _buildDivider(),
                          _buildModernRow(
                            label: 'Grace Period',
                            value: '${currentBill.gracePeriodDays} Days',
                            icon: Icons.hourglass_empty_rounded,
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Bottom spacer to ensure scrolling clears the fixed bottom bar
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),

          // Fixed Bottom Action Bar
          Container(
            padding: EdgeInsets.fromLTRB(
                5.w, 20, 5.w, 5.w + MediaQuery.of(context).padding.bottom),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, -5),
                ),
              ],
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: isPaid
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9), // Light Green
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: const Color(0xFF27AE60).withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.check_circle, color: Color(0xFF27AE60)),
                        SizedBox(width: 8),
                        Text(
                          'Payment Complete',
                          style: TextStyle(
                            color: Color(0xFF27AE60),
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton(
                      onPressed: (!isPaid && !isExpired)
                          ? () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.white,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(20)),
                                ),
                                builder: (context) =>
                                    OptionalBillPaymentSheet(bill: currentBill),
                              );
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: statusColor == Colors.red
                            ? Colors.red.shade600
                            : const Color(0xFF2FB9B1),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        disabledBackgroundColor: Colors.grey.shade300,
                        disabledForegroundColor: Colors.grey.shade500,
                      ),
                      child: Text(
                        isExpired
                            ? 'Bill Expired'
                            : 'Pay ${currencyFormat.format(currentBill.amount)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernRow({
    required String label,
    required String value,
    required IconData icon,
    Color? valueColor,
    bool isLongText = false,
  }) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment:
            isLongText ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: const Color(0xFF2FB9B1)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    // uppercase: true,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: valueColor ?? Colors.black87,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      thickness: 1,
      color: Colors.grey.shade100,
      indent: 66, // Align with text
    );
  }
}
