import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/dues_payment_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class DuesDetailsScreen extends ConsumerWidget {
  const DuesDetailsScreen({super.key});

  final Color _brandColor = const Color(0xFF2FB9B1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(myPaymentStatusProvider);
    final computedStatus = ref.watch(duesOnlyStatusProvider);
    final configAsync = ref.watch(estatePaymentConfigProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Dues Details',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: configAsync.when(
        data: (config) {
          if (config == null || !config.isConfigured) {
            return _buildEmptyConfig();
          }

          return statusAsync.when(
            data: (status) =>
                _buildContent(context, ref, config, status, computedStatus),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Error: $err')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    EstatePaymentConfig config,
    ResidentPaymentStatus? status,
    PaymentStatusType? computedStatus,
  ) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat = DateFormat('MMM d, yyyy');
    final actualStatus = computedStatus ?? status?.status;
    final needsPayment = actualStatus == PaymentStatusType.grace ||
        actualStatus == PaymentStatusType.restricted;

    final includeOneTimeBill =
        config.oneTimeBillEnabled && status != null && !status.oneTimeBillPaid;
    final displayAmount = includeOneTimeBill
        ? config.duesAmount + config.oneTimeBillAmount
        : config.duesAmount;

    // Status UI Mapping
    final (statusLabel, statusIcon, statusColor) =
        _getStatusAesthetics(actualStatus);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Hero Amount Card ──
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: actualStatus == PaymentStatusType.restricted
                          ? [AppColors.error, Colors.redAccent]
                          : [_brandColor, const Color(0xFF26A69A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: _brandColor.withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildGlassStatus(statusLabel, statusIcon),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'TOTAL PAYABLE',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        currencyFormat.format(displayAmount),
                        style: const TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -1,
                        ),
                      ),
                      if (includeOneTimeBill) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Incl. ${currencyFormat.format(config.oneTimeBillAmount)} One-time Bill',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                _buildSectionHeader('PAYMENT BREAKDOWN'),
                const SizedBox(height: 16),

                // ── Breakdown Card ──
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      _buildDetailRow(
                          'Periodic Dues',
                          currencyFormat.format(config.duesAmount),
                          Icons.receipt_outlined),
                      _buildDivider(),
                      _buildDetailRow(
                          'Billing Cycle',
                          getBillingFrequencyByMonth(config.billingFrequency),
                          Icons.sync_rounded),
                      if (status != null) ...[
                        _buildDivider(),
                        _buildDetailRow(
                            'Next Due Date',
                            dateFormat.format(status.nextDueDate),
                            Icons.event_available),
                        _buildDivider(),
                        _buildDetailRow(
                            'Grace Period',
                            '${config.gracePeriodDays} Days',
                            Icons.hourglass_top_rounded),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── Destination Info ──
                if (config.paymentDestinationRef.isNotEmpty) ...[
                  _buildSectionHeader('HOW TO PAY'),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.blue.withOpacity(0.1)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline,
                            color: Colors.blue, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            config.paymentDestinationRef,
                            style: TextStyle(
                              color: Colors.blue.shade900,
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // ── Sticky Pay Button ──
        _buildBottomAction(
            context, needsPayment, config, status, computedStatus),
      ],
    );
  }

  // ── Helper Widgets ──

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        color: Colors.grey[500],
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildGlassStatus(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: _brandColor),
        ),
        const SizedBox(width: 16),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
            fontWeight: FontWeight.w500,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black),
        ),
      ],
    );
  }

  Widget _buildDivider() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Divider(height: 1, color: Colors.grey[100]),
      );

  Widget _buildBottomAction(
      BuildContext context,
      bool needsPayment,
      EstatePaymentConfig config,
      ResidentPaymentStatus? status,
      PaymentStatusType? computedStatus) {
    return Container(
      padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 4.h),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5)),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              builder: (context) => DuesPaymentCard(
                config: config,
                status: status,
                computedStatus: computedStatus,
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: needsPayment ? Colors.redAccent[700] : _brandColor,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.account_balance_wallet_outlined),
              const SizedBox(width: 12),
              Text(
                needsPayment ? 'Pay Overdue Amount' : 'Pay Dues Now',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  (String, IconData, Color) _getStatusAesthetics(PaymentStatusType? status) {
    switch (status) {
      case PaymentStatusType.active:
        return ('Active', Icons.verified_user_rounded, Colors.white);
      case PaymentStatusType.grace:
        return ('Grace Period', Icons.history_toggle_off_rounded, Colors.white);
      case PaymentStatusType.restricted:
        return ('Restricted', Icons.report_problem_rounded, Colors.white);
      default:
        return ('Unknown', Icons.help_outline, Colors.white);
    }
  }

  Widget _buildEmptyConfig() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.settings_applications_outlined,
              size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('Dues not configured',
              style:
                  TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
        ],
      ),
    );
  }
}

// helper to get billing frequncy by month
String getBillingFrequencyByMonth(BillingFrequency frequency) {
  switch (frequency) {
    case BillingFrequency.monthly:
      return 'Monthly';
    case BillingFrequency.biMonthly:
      return '2 Months';
    case BillingFrequency.quarterly:
      return '3 Months';
    case BillingFrequency.semiAnnually:
      return '6 Months';
    case BillingFrequency.annually:
      return 'Yearly';
  }
}
