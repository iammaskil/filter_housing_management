// ── dues_payment_card.dart ──────────────────────────────────────────────────
import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/housing_plan.dart';
import 'package:filter_housing_management_app/src/common/model/resident_billing_doc.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/payments/controller/payment_controller.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/payment_receipt_sheet.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/payment_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';

// ── Widget ─────────────────────────────────────────────────────────────────────

class DuesPaymentCard extends ConsumerStatefulWidget {
  final EstatePaymentConfig config;
  final HousingPlan? plan;
  final ResidentBillingDoc? status;
  final PaymentStatusType? computedStatus;
  final int unitMultiplier;

  const DuesPaymentCard({
    super.key,
    required this.config,
    this.plan,
    required this.status,
    required this.computedStatus,
    this.unitMultiplier = 1,
  });

  @override
  ConsumerState<DuesPaymentCard> createState() => _DuesPaymentCardState();
}

class _DuesPaymentCardState extends ConsumerState<DuesPaymentCard> {
  int _selectedMultiplier = 1;
  int _currentStep = 0; // 0: Configure, 1: Confirm, 2: Processing, 3: Success
  String? _errorMessage;

  final _currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
  final _dateFormat = DateFormat('MMM d, yyyy');

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      alignment: Alignment.topCenter,
      curve: Curves.easeInOut,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
        child: _buildCurrentStep(context),
      ),
    );
  }

  Widget _buildCurrentStep(BuildContext context) {
    switch (_currentStep) {
      case 0:
        return _buildConfigureStep(context);
      case 1:
        return _buildConfirmStep(context);
      case 2:
        return const PaymentProcessingStep();
      case 3:
        return const PaymentSuccessStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // ── Step 0: Configure ─────────────────────────────────────────────────────

  Widget _buildConfigureStep(BuildContext context) {
    final duesAmount = widget.plan?.hasDues == true
        ? widget.plan!.duesAmount
        : widget.config.duesAmount;
    final billingFrequency = widget.plan?.hasDues == true
        ? widget.plan!.duesFrequency
        : widget.config.billingFrequency;

    final includeOneTimeBill = widget.config.oneTimeBillEnabled &&
        widget.status != null &&
        !widget.status!.oneTimeBillPaid;
    final periodicAmount =
        duesAmount * _selectedMultiplier * widget.unitMultiplier;
    final oneTimeAmount =
        includeOneTimeBill ? widget.config.oneTimeBillAmount : 0;

    // Pro-rata credit reduces the first payment only (when multiplier == 1).
    // The credit is stored in Firestore and cleared by the webhook after payment.
    final availableCredit = widget.status?.prorataCreditRemaining ?? 0;
    final creditApplied = widget.status?.prorataCreditApplied ?? true;
    final creditToApply =
        (!creditApplied && availableCredit > 0 && _selectedMultiplier == 1)
            ? availableCredit
            : 0;
    final totalAmount = ((periodicAmount + oneTimeAmount) - creditToApply)
        .clamp(0, double.maxFinite)
        .toInt();
    final totalMonths = billingFrequency.months * _selectedMultiplier;
    final actualStatus = widget.computedStatus ?? widget.status?.status;
    final needsPayment = actualStatus == PaymentStatusType.grace ||
        actualStatus == PaymentStatusType.restricted;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PaymentSheetHeader(
          title: 'Make Payment',
          currentStep: 1,
          totalSteps: 2,
          onClose: () => Navigator.pop(context),
        ),
        const SizedBox(height: 26),

        // ── Hero amount ──────────────────────────────────────
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.bgBase,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                    color: AppColors.tealLight, shape: BoxShape.circle),
                child: Icon(Icons.apartment_rounded,
                    size: 18, color: AppColors.teal),
              ),
              const SizedBox(height: 10),
              Text(
                'Total Amount',
                style: TextStyle(
                  fontSize: 11.rf,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _currencyFormat.format(totalAmount),
                  style: TextStyle(
                    fontSize: 32.rf,
                    fontWeight: FontWeight.w900,
                    color: AppColors.teal,
                    letterSpacing: -1,
                  ),
                ),
              ),
              if (creditToApply > 0 || includeOneTimeBill) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    if (creditToApply > 0)
                      _Pill(
                        text:
                            'Pro-Rata Credit Applied: −${_currencyFormat.format(creditToApply)}',
                        color: AppColors.teal,
                      ),
                    if (includeOneTimeBill)
                      _Pill(
                          text: '+ One-Time Bill Included',
                          color: AppColors.amber),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        // ── Duration selector ────────────────────────────────
        Text(
          'Payment Duration',
          style: TextStyle(
              fontSize: 12.5.rf,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        PaymentDurationDropdown(
          value: _selectedMultiplier,
          getDurationLabel: _getDurationLabel,
          onChanged: (v) => setState(() => _selectedMultiplier = v),
        ),

        // ── New expiry info ──────────────────────────────────
        if (widget.status != null && widget.status!.nextDueDate != null) ...[
          const SizedBox(height: 16),
          PaymentInfoBox(
            label: 'New Expiry Date',
            value: _dateFormat.format(DateTime(
              widget.status!.nextDueDate!.year,
              widget.status!.nextDueDate!.month + totalMonths,
              widget.status!.nextDueDate!.day,
            )),
          ),
        ],
        const SizedBox(height: 22),

        // ── CTA ──────────────────────────────────────────────
        PaymentSheetButton(
          label: needsPayment ? 'Review & Pay' : 'Review Payment',
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: () => setState(() => _currentStep = 1),
        ),
      ],
    );
  }

  // ── Step 1: Confirm ───────────────────────────────────────────────────────

  Widget _buildConfirmStep(BuildContext context) {
    final duesAmount = widget.plan?.hasDues == true
        ? widget.plan!.duesAmount
        : widget.config.duesAmount;
    final billingFrequency = widget.plan?.hasDues == true
        ? widget.plan!.duesFrequency
        : widget.config.billingFrequency;

    final includeOneTimeBill = widget.config.oneTimeBillEnabled &&
        widget.status != null &&
        !widget.status!.oneTimeBillPaid;
    final periodicAmount =
        duesAmount * _selectedMultiplier * widget.unitMultiplier;
    final oneTimeAmount =
        includeOneTimeBill ? widget.config.oneTimeBillAmount : 0;
    final availableCredit = widget.status?.prorataCreditRemaining ?? 0;
    final creditApplied = widget.status?.prorataCreditApplied ?? true;
    final creditToApply =
        (!creditApplied && availableCredit > 0 && _selectedMultiplier == 1)
            ? availableCredit
            : 0;
    final subtotal = (periodicAmount + oneTimeAmount).toInt();
    final totalAmount =
        (subtotal - creditToApply).clamp(0, double.maxFinite).toInt();
    final totalMonths = billingFrequency.months * _selectedMultiplier;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PaymentBackHeader(
          title: 'Confirm Details',
          onBack: () => setState(() {
            _errorMessage = null;
            _currentStep = 0;
          }),
        ),
        const SizedBox(height: 20),

        // ── Receipt card ─────────────────────────────────────
        PaymentReceiptCard(
          rows: [
            PaymentReceiptRowData(
                'Duration', _getDurationLabel(_selectedMultiplier)),
            if (widget.unitMultiplier > 1)
              PaymentReceiptRowData(
                  'Unit Size', '${widget.unitMultiplier} Residents'),
            PaymentReceiptRowData(
                'Periodic Dues', _currencyFormat.format(periodicAmount)),
            if (includeOneTimeBill)
              PaymentReceiptRowData(
                  'One-Time Bill', _currencyFormat.format(oneTimeAmount)),
            if (creditToApply > 0)
              PaymentReceiptRowData('Plan Transition Credit',
                  '−${_currencyFormat.format(creditToApply)}'),
          ],
          totalLabel: 'Total Payment',
          totalValue: _currencyFormat.format(totalAmount),
        ),

        if (_errorMessage != null) ...[
          const SizedBox(height: 14),
          PaymentErrorBanner(message: _errorMessage!),
        ],
        const SizedBox(height: 22),

        PaymentSheetButton(
          label: 'Confirm & Pay Now',
          onPressed: () async {
            setState(() => _currentStep = 2);
            try {
              final controller = ref.read(paymentControllerProvider.notifier);
              final success = await controller.payDues(
                context: context,
                amount: totalAmount, // net amount after credit deduction
                frequencyMonths: totalMonths,
                includesOneTimeBill: includeOneTimeBill,
              );
              if (mounted) {
                if (success == true) {
                  final ref =
                      controller.lastPaymentReference ?? 'REF_NOT_FOUND';
                  final paidAt =
                      controller.lastPaymentCompletedAt ?? DateTime.now();
                  final monthLabel =
                      '$totalMonths Month${totalMonths > 1 ? 's' : ''}';
                  final desc = includeOneTimeBill
                      ? 'Estate Dues — $monthLabel + One-Time Bill'
                      : 'Estate Dues — $monthLabel';
                  Navigator.pop(context); // Close the dues sheet first

                  // Show the receipt sheet
                  PaymentReceiptSheet.show(
                    context,
                    paymentType: 'Estate Dues',
                    amountPaid: totalAmount,
                    reference: ref,
                    completedAt: paidAt,
                    description: desc,
                    periodDescription: monthLabel,
                  );
                } else {
                  setState(() {
                    _errorMessage =
                        controller.error ?? 'Payment failed. Please try again.';
                    _currentStep = 1;
                  });
                }
              }
            } catch (e) {
              if (mounted) {
                setState(() {
                  _errorMessage = 'An error occurred: $e';
                  _currentStep = 1;
                });
              }
            }
          },
        ),
      ],
    );
  }

  // ── Helpers (untouched) ──────────────────────────────────────────────────────

  String _getDurationLabel(int multiplier) {
    final billingFrequency = widget.plan?.hasDues == true
        ? widget.plan!.duesFrequency
        : widget.config.billingFrequency;
    final totalMonths = billingFrequency.months * multiplier;
    if (totalMonths < 12) {
      return '$totalMonths Month${totalMonths > 1 ? 's' : ''}';
    }
    final years = totalMonths ~/ 12;
    final rem = totalMonths % 12;
    if (rem == 0) return '$years Year${years > 1 ? 's' : ''}';
    return '$years Year${years > 1 ? 's' : ''}, $rem Month${rem > 1 ? 's' : ''}';
  }
}

// ── Local pill (small enough it doesn't need to live in the shared file) ───────

class _Pill extends StatelessWidget {
  final String text;
  final Color color;
  const _Pill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
            fontSize: 10.5.rf, color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
