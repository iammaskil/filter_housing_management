import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/common/model/resident_rent_config.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/dues_details_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/optional_bill_details_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/payment_history_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/rent_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

/// Dedicated "My Bills" screen accessible from Settings.
class ResidentBillsScreen extends ConsumerWidget {
  const ResidentBillsScreen({super.key});

  final Color _primaryTeal = const Color(0xFF2FB9B1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(myPaymentStatusProvider);
    final duesStatus = ref.watch(duesOnlyStatusProvider);
    final configAsync = ref.watch(estatePaymentConfigProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50], // Light background for contrast
      appBar: AppBar(
        title: const Text(
          'My Bills',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
        centerTitle: false,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 2,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            tooltip: 'History',
            icon: const Icon(Icons.calendar_month, color: Colors.black87),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PaymentHistoryScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh, color: Colors.black87),
            onPressed: () => ref.refresh(myPaymentStatusProvider),
          ),
          SizedBox(width: 2.w),
        ],
      ),
      body: statusAsync.when(
        data: (status) {
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(myPaymentStatusProvider),
            color: _primaryTeal,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.5.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Periodic Dues ──
                  configAsync.when(
                    data: (config) {
                      if (config == null || !config.isConfigured) {
                        return _buildEmptyState();
                      }
                      return _buildDuesSection(
                          context, ref, config, status, duesStatus);
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, __) => const SizedBox.shrink(),
                  ),

                  // ── Rent ──
                  _buildRentSectionWrapper(context, ref),

                  SizedBox(height: 3.h),

                  // ── Optional Bills ──
                  _buildOptionalBillsSection(ref, status),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _buildErrorState(ref, error),
      ),
    );
  }

  // ─── Sections ──────────────────────────────────────────────────────────────

  /// Watches [myRentConfigProvider] and only shows the rent card for tenants.
  Widget _buildRentSectionWrapper(BuildContext context, WidgetRef ref) {
    final rentAsync = ref.watch(myRentConfigProvider);

    return rentAsync.when(
      data: (config) {
        if (config == null) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(top: 3.h),
          child: _buildRentSection(context, config),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildRentSection(BuildContext context, ResidentRentConfig config) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat = DateFormat('MMM d, yyyy');

    // Resolve UI properties based on status
    final (statusColor, statusLabel, statusIcon) =
        _getStatusProps(config.status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'RENT',
          style: TextStyle(
            fontSize: 11.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: Colors.grey[600],
          ),
        ),
        SizedBox(height: 1.5.h),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const RentDetailsScreen(),
              ),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 5),
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Status Color Bar
                    Container(width: 6, color: statusColor),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: _primaryTeal.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(Icons.home_work_outlined,
                                      color: _primaryTeal, size: 24),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Rent',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16.sp,
                                          color: Colors.grey[800],
                                        ),
                                      ),
                                      SizedBox(height: 0.5.h),
                                      Text(
                                        '${getBillingFrequencyByMonth(config.billingFrequency)} rent',
                                        style: TextStyle(
                                          color: Colors.grey[500],
                                          fontSize: 10.sp,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Status badge
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: statusColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: statusColor.withOpacity(0.3)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(statusIcon,
                                          size: 13, color: statusColor),
                                      const SizedBox(width: 4),
                                      Text(
                                        statusLabel,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: statusColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 2.h),
                            // Amount row
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.grey[50],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.attach_money,
                                          size: 16, color: Colors.grey[600]),
                                      const SizedBox(width: 8),
                                      Text(
                                        currencyFormat
                                            .format(config.rentAmount),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.sp,
                                          color: Colors.grey[800],
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      Icon(Icons.event,
                                          size: 14, color: Colors.grey[500]),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Due ${dateFormat.format(config.nextRentDueDate)}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey[500],
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDuesSection(
    BuildContext context,
    WidgetRef ref,
    EstatePaymentConfig config,
    ResidentPaymentStatus? status,
    PaymentStatusType? duesStatus,
  ) {
    final actualStatus = duesStatus ?? status?.status;

    // Determine if one-time bill should be included
    final includeOneTimeBill =
        config.oneTimeBillEnabled && status != null && !status.oneTimeBillPaid;
    final displayAmount = includeOneTimeBill
        ? config.duesAmount + config.oneTimeBillAmount
        : config.duesAmount;

    // Resolve UI properties based on status
    final (statusColor, statusLabel, statusIcon) =
        _getStatusProps(actualStatus);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ESTATE DUES',
          style: TextStyle(
            fontSize: 11.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: Colors.grey[600],
          ),
        ),
        SizedBox(height: 1.5.h),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const DuesDetailsScreen(),
              ),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 5),
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Status Color Bar
                    Container(width: 6, color: statusColor),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: _primaryTeal.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(Icons.home_work_outlined,
                                      color: _primaryTeal, size: 24),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Periodic Dues',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        config.billingFrequency.displayName,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                _buildStatusBadge(
                                    statusColor, statusLabel, statusIcon),
                              ],
                            ),
                            SizedBox(height: 2.5.h),
                            Divider(
                                height: 1,
                                thickness: 1,
                                color: Colors.grey[100]),
                            SizedBox(height: 2.h),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                _buildAmountDisplay(config.duesAmount),
                                if (status != null)
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'Due Date',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.grey[500],
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        DateFormat('MMM d, yyyy')
                                            .format(status.nextDueDate),
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey[800],
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionalBillsSection(
      WidgetRef ref, ResidentPaymentStatus? status) {
    final billsAsync = ref.watch(myOptionalBillsProvider);

    return billsAsync.when(
      data: (bills) {
        if (bills.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'OPTIONAL BILLS',
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 1.5.h),
            ...bills.map((bill) => _buildBillCard(ref.context, ref, bill)),
            SizedBox(height: 2.h),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildBillCard(
    BuildContext context,
    WidgetRef ref,
    OneTimeBill bill,
  ) {
    final userId = ref.read(userProvider).user.value?.uid;
    final isExpired = bill.isExpired;

    // Compute per-bill status
    Color billStatusColor;
    String billStatusLabel;
    IconData billStatusIcon;

    if (isExpired) {
      billStatusColor = Colors.grey;
      billStatusLabel = 'Expired';
      billStatusIcon = Icons.event_busy;
    } else if (userId != null) {
      final billStatus = computeBillStatus(bill, userId);
      final props = _getStatusProps(billStatus);
      billStatusColor = props.$1;
      billStatusLabel = props.$2;
      billStatusIcon = props.$3;
    } else {
      billStatusColor = Colors.grey;
      billStatusLabel = 'Unknown';
      billStatusIcon = Icons.help_outline;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OptionalBillDetailsScreen(bill: bill),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Icon(Icons.receipt_long_outlined,
                      color: Colors.grey[700], size: 22),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              bill.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _buildMiniStatus(billStatusColor, billStatusLabel),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            NumberFormat.currency(symbol: '₦', decimalDigits: 0)
                                .format(bill.amount),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: _primaryTeal,
                            ),
                          ),
                          if (bill.expiryDate != null)
                            Text(
                              'Exp: ${DateFormat('MMM d').format(bill.expiryDate!)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[500],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, color: Colors.grey[300], size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  /// Determine status aesthetics based on enum
  (Color, String, IconData) _getStatusProps(PaymentStatusType? status) {
    switch (status) {
      case PaymentStatusType.active:
        return (const Color(0xFF2E7D32), 'Active', Icons.check_circle);
      case PaymentStatusType.grace:
        return (const Color(0xFFED6C02), 'Grace Period', Icons.timelapse);
      case PaymentStatusType.restricted:
        return (const Color(0xFFD32F2F), 'Restricted', Icons.block);
      default:
        return (Colors.grey, 'Unknown', Icons.help_outline);
    }
  }

  /// Professional amount formatting using RichText
  Widget _buildAmountDisplay(int amount) {
    final currencyFormat = NumberFormat.currency(symbol: '', decimalDigits: 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total Amount',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Colors.grey[500],
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: '₦',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: _primaryTeal,
                  fontFamily: 'Inter', // Or your app font
                ),
              ),
              TextSpan(
                text: ' ${currencyFormat.format(amount)}',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                  letterSpacing: -0.5,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(Color color, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  /// A smaller status indicator for optional bill lists
  Widget _buildMiniStatus(Color color, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child:
                  Icon(Icons.receipt_long, size: 40, color: Colors.grey[400]),
            ),
            SizedBox(height: 2.h),
            Text(
              'No Bills Configured',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your estate has not configured any dues yet.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(WidgetRef ref, Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'Unable to load bills',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800]),
            ),
            const SizedBox(height: 8),
            Text(
              'Please check your internet connection.',
              style: TextStyle(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => ref.refresh(myPaymentStatusProvider),
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _primaryTeal,
                side: BorderSide(color: _primaryTeal),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
