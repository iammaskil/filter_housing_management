import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/resident_rent_config.dart';
import 'package:filter_housing_management_app/src/modules/payments/controller/payment_controller.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/payment_receipt_sheet.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/payment_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';

// ── Widget ─────────────────────────────────────────────────────────────────────

class RentPaymentCard extends ConsumerStatefulWidget {
  final ResidentRentConfig config;

  const RentPaymentCard({super.key, required this.config});

  @override
  ConsumerState<RentPaymentCard> createState() => _RentPaymentCardState();
}

class _RentPaymentCardState extends ConsumerState<RentPaymentCard> {
  int _selectedMultiplier = 1;

  // Steps: 0 = Review, 1 = Confirm, 2 = Processing
  // Step 3 (success) removed — receipt sheet handles success UI.
  int _step = 0;
  String? _error;

  final _currencyFmt = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
  final _dateFmt     = DateFormat('MMM d, yyyy');

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 300),
        alignment: Alignment.topCenter,
        curve: Curves.easeInOut,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: _buildCurrentStep(context),
        ),
      ),
    );
  }

  Widget _buildCurrentStep(BuildContext context) {
    switch (_step) {
      case 0:  return _buildReviewStep(context);
      case 1:  return _buildConfirmStep(context);
      case 2:  return const PaymentProcessingStep();
      default: return const SizedBox.shrink();
    }
  }

  // ── Step 0: Review ────────────────────────────────────────────────────────

  Widget _buildReviewStep(BuildContext context) {
    final config      = widget.config;
    final totalAmount = config.rentAmount * _selectedMultiplier;
    final totalMonths = config.billingFrequency.months * _selectedMultiplier;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PaymentSheetHeader(
          title: 'Make Payment',
          subtitle: 'Step 1 of 2',
          onClose: () => Navigator.pop(context),
        ),
        const SizedBox(height: 28),

        // ── Hero amount ──────────────────────────────────────
        Center(
          child: Column(
            children: [
              Text(
                'Total Amount',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _currencyFmt.format(totalAmount),
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: AppColors.teal,
                  letterSpacing: -1,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // ── Breakdown mini-card ──────────────────────────────
        PaymentReceiptCard(
          showTotal: false,
          rows: [
            PaymentReceiptRowData(
                'Rent Amount', _currencyFmt.format(config.rentAmount)),
            PaymentReceiptRowData(
                'Frequency', _frequencyLabel(config.billingFrequency)),
            PaymentReceiptRowData(
                'Due Date', _dateFmt.format(config.nextRentDueDate)),
          ],
        ),
        const SizedBox(height: 20),

        // ── Duration selector ────────────────────────────────
        Text(
          'Payment Duration',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        PaymentDurationDropdown(
          value: _selectedMultiplier,
          getDurationLabel: _getDurationLabel,
          onChanged: (v) => setState(() => _selectedMultiplier = v),
        ),
        const SizedBox(height: 16),

        // ── New due date info ────────────────────────────────
        PaymentInfoBox(
          label: 'New Due Date',
          // ✅ Fixed: safe month addition — no day overflow
          value: _dateFmt.format(
            addMonthsSafe(config.nextRentDueDate, totalMonths),
          ),
        ),
        const SizedBox(height: 24),

        PaymentSheetButton(
          label: 'Review Payment',
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: () => setState(() => _step = 1),
        ),
      ],
    );
  }

  // ── Step 1: Confirm ───────────────────────────────────────────────────────

  Widget _buildConfirmStep(BuildContext context) {
    final totalAmount = widget.config.rentAmount * _selectedMultiplier;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PaymentBackHeader(
          title: 'Confirm Details',
          onBack: () => setState(() {
            _error = null;
            _step  = 0;
          }),
        ),
        const SizedBox(height: 20),

        PaymentReceiptCard(
          rows: [
            PaymentReceiptRowData(
                'Duration', _getDurationLabel(_selectedMultiplier)),
            PaymentReceiptRowData(
                'Rent', _currencyFmt.format(totalAmount)),
          ],
          totalLabel: 'Total Payment',
          totalValue: _currencyFmt.format(totalAmount),
        ),

        if (_error != null) ...[
          const SizedBox(height: 14),
          PaymentErrorBanner(message: _error!),
        ],
        const SizedBox(height: 24),

        PaymentSheetButton(
          label: 'Confirm & Pay Now',
          onPressed: () => _processPayment(context, totalAmount: totalAmount),
        ),
      ],
    );
  }

  // ── Payment logic ─────────────────────────────────────────────────────────

  Future<void> _processPayment(
    BuildContext context, {
    required int totalAmount,
  }) async {
    setState(() {
      _step  = 2;
      _error = null;
    });

    try {
      final controller  = ref.read(paymentControllerProvider.notifier);
      final totalMonths =
          widget.config.billingFrequency.months * _selectedMultiplier;

      final success = await controller.payRent(
        context: context,
        amount: totalAmount,
        frequencyMonths: totalMonths,
      );

      if (!mounted) return;

      if (success) {
        final payRef     = controller.lastPaymentReference ?? 'REF_NOT_FOUND';
        final paidAt     = controller.lastPaymentCompletedAt ?? DateTime.now();
        final monthLabel = '$totalMonths Month${totalMonths > 1 ? 's' : ''}';
        Navigator.pop(context); // close rent sheet
        PaymentReceiptSheet.show(
          context,
          paymentType:       'Estate Rent',
          amountPaid:        totalAmount,
          reference:         payRef,
          completedAt:       paidAt,
          description:       'Rent Payment — $monthLabel',
          periodDescription: monthLabel,
        );
      } else {
        setState(() {
          _error = controller.error ?? 'Payment failed. Please try again.';
          _step  = 1;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'An error occurred: $e';
          _step  = 1;
        });
      }
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _frequencyLabel(BillingFrequency freq) {
    switch (freq) {
      case BillingFrequency.monthly:      return 'Monthly';
      case BillingFrequency.biMonthly:    return 'Bi-Monthly';
      case BillingFrequency.quarterly:    return 'Quarterly';
      case BillingFrequency.semiAnnually: return 'Semi-Annual';
      case BillingFrequency.annually:     return 'Annual';
    }
  }

  String _getDurationLabel(int multiplier) {
    final totalMonths = widget.config.billingFrequency.months * multiplier;
    if (totalMonths < 12) {
      return '$totalMonths Month${totalMonths > 1 ? 's' : ''}';
    }
    final years = totalMonths ~/ 12;
    final rem   = totalMonths % 12;
    if (rem == 0) return '$years Year${years > 1 ? 's' : ''}';
    return '$years Year${years > 1 ? 's' : ''}, $rem Month${rem > 1 ? 's' : ''}';
  }
}