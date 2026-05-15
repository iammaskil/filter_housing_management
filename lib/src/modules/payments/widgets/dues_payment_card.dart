import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/housing_plan.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/modules/payments/controller/payment_controller.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/payment_receipt_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';



// ── Widget ─────────────────────────────────────────────────────────────────────

class DuesPaymentCard extends ConsumerStatefulWidget {
  final EstatePaymentConfig config;
  final HousingPlan? plan;
  final ResidentPaymentStatus? status;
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
  final _dateFormat     = DateFormat('MMM d, yyyy');

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16, right: 16, top: 16,
      ),
      child: AnimatedSize(
        duration:  Duration(milliseconds: 300),
        alignment: Alignment.topCenter,
        curve: Curves.easeInOut,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),

          ),
          padding:  EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: _buildCurrentStep(context),
        ),
      ),
    );
  }

  Widget _buildCurrentStep(BuildContext context) {
    switch (_currentStep) {
      case 0: return _buildConfigureStep(context);
      case 1: return _buildConfirmStep(context);
      case 2: return _buildProcessingStep();
      case 3: return _buildSuccessStep();
      default: return  SizedBox.shrink();
    }
  }

  // ── Step 0: Configure ─────────────────────────────────────────────────────

  Widget _buildConfigureStep(BuildContext context) {
    final duesAmount = widget.plan?.hasDues == true ? widget.plan!.duesAmount : widget.config.duesAmount;
    final billingFrequency = widget.plan?.hasDues == true ? widget.plan!.duesFrequency : widget.config.billingFrequency;

    final includeOneTimeBill = widget.config.oneTimeBillEnabled &&
        widget.status != null && !widget.status!.oneTimeBillPaid;
    final periodicAmount = duesAmount * _selectedMultiplier * widget.unitMultiplier;
    final oneTimeAmount  = includeOneTimeBill ? widget.config.oneTimeBillAmount : 0;

    // Pro-rata credit reduces the first payment only (when multiplier == 1).
    // The credit is stored in Firestore and cleared by the webhook after payment.
    final availableCredit = widget.status?.prorataCreditRemaining ?? 0;
    final creditApplied   = widget.status?.prorataCreditApplied ?? true;
    final creditToApply   = (!creditApplied && availableCredit > 0 && _selectedMultiplier == 1)
        ? availableCredit
        : 0;
    final totalAmount    = ((periodicAmount + oneTimeAmount) - creditToApply).clamp(0, double.maxFinite).toInt();
    final totalMonths    = billingFrequency.months * _selectedMultiplier;
    final actualStatus   = widget.computedStatus ?? widget.status?.status;
    final needsPayment   = actualStatus == PaymentStatusType.grace || actualStatus == PaymentStatusType.restricted;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SheetHeader(title: 'Make Payment', subtitle: 'Step 1 of 2', onClose: () => Navigator.pop(context)),
         SizedBox(height: 28),

        // ── Hero amount ──────────────────────────────────────
        Center(
          child: Column(
            children: [
              Text('Total Amount', style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600, letterSpacing: 1)),
               SizedBox(height: 6),
              Text(
                _currencyFormat.format(totalAmount),
                style:  TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: AppColors.teal, letterSpacing: -1),
              ),
              if (creditToApply > 0) ...[
                 SizedBox(height: 10),
                Container(
                  padding:  EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.tealLight,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.teal.withOpacity(0.3)),
                  ),
                  child: Text('Pro-Rata Credit Applied: −${_currencyFormat.format(creditToApply)}', style: TextStyle(fontSize: 11, color: AppColors.teal, fontWeight: FontWeight.w700)),
                ),
              ],
              if (includeOneTimeBill) ...[
                 SizedBox(height: 10),
                Container(
                  padding:  EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.amberLight,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.amber.withOpacity(0.3)),
                  ),
                  child: Text('+ One-Time Bill Included', style: TextStyle(fontSize: 11, color: AppColors.amber, fontWeight: FontWeight.w700)),
                ),
              ],
            ],
          ),
        ),
         SizedBox(height: 28),

        // ── Duration selector ────────────────────────────────
        Text('Payment Duration', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
         SizedBox(height: 8),
        _DurationDropdown(
          value: _selectedMultiplier,
          getDurationLabel: _getDurationLabel,
          onChanged: (v) => setState(() => _selectedMultiplier = v),
        ),

        // ── New expiry info ──────────────────────────────────
        if (widget.status != null) ...[
           SizedBox(height: 16),
          _InfoBox(
            label: 'New Expiry Date',
            value: _dateFormat.format(DateTime(
              widget.status!.nextDueDate.year,
              widget.status!.nextDueDate.month + totalMonths,
              widget.status!.nextDueDate.day,
            )),
          ),
        ],
         SizedBox(height: 28),

        // ── CTA ──────────────────────────────────────────────
        _SheetButton(
          label: needsPayment ? 'Review & Pay' : 'Review Payment',
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: () => setState(() => _currentStep = 1),
        ),
      ],
    );
  }

  // ── Step 1: Confirm ───────────────────────────────────────────────────────

  Widget _buildConfirmStep(BuildContext context) {
    final duesAmount = widget.plan?.hasDues == true ? widget.plan!.duesAmount : widget.config.duesAmount;
    final billingFrequency = widget.plan?.hasDues == true ? widget.plan!.duesFrequency : widget.config.billingFrequency;

    final includeOneTimeBill = widget.config.oneTimeBillEnabled &&
        widget.status != null && !widget.status!.oneTimeBillPaid;
    final periodicAmount  = duesAmount * _selectedMultiplier * widget.unitMultiplier;
    final oneTimeAmount   = includeOneTimeBill ? widget.config.oneTimeBillAmount : 0;
    final availableCredit = widget.status?.prorataCreditRemaining ?? 0;
    final creditApplied   = widget.status?.prorataCreditApplied ?? true;
    final creditToApply   = (!creditApplied && availableCredit > 0 && _selectedMultiplier == 1)
        ? availableCredit
        : 0;
    final subtotal     = (periodicAmount + oneTimeAmount).toInt();
    final totalAmount  = (subtotal - creditToApply).clamp(0, double.maxFinite).toInt();
    final totalMonths  = billingFrequency.months * _selectedMultiplier;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BackHeader(
          title: 'Confirm Details',
          onBack: () => setState(() { _errorMessage = null; _currentStep = 0; }),
        ),
         SizedBox(height: 20),

        // ── Receipt card ─────────────────────────────────────
        _ReceiptCard(
          rows: [
            _ReceiptRowData('Duration', _getDurationLabel(_selectedMultiplier)),
            if (widget.unitMultiplier > 1) _ReceiptRowData('Unit Size', '${widget.unitMultiplier} Residents'),
            _ReceiptRowData('Periodic Dues', _currencyFormat.format(periodicAmount)),
            if (includeOneTimeBill) _ReceiptRowData('One-Time Bill', _currencyFormat.format(oneTimeAmount)),
            if (creditToApply > 0) _ReceiptRowData('Plan Transition Credit', '−${_currencyFormat.format(creditToApply)}'),
          ],
          totalLabel: 'Total Payment',
          totalValue: _currencyFormat.format(totalAmount),
        ),

        if (_errorMessage != null) ...[
           SizedBox(height: 14),
          _ErrorBanner(message: _errorMessage!),
        ],
         SizedBox(height: 24),

        _SheetButton(
          label: 'Confirm & Pay Now',
          onPressed: () async {
            setState(() => _currentStep = 2);
            try {
              final controller = ref.read(paymentControllerProvider.notifier);
              final success = await controller.payDues(
                context: context,
                amount: totalAmount,   // net amount after credit deduction
                frequencyMonths: totalMonths,
                includesOneTimeBill: includeOneTimeBill,
              );
              if (mounted) {
                if (success == true) {
                  final ref       = controller.lastPaymentReference ?? 'REF_NOT_FOUND';
                  final paidAt    = controller.lastPaymentCompletedAt ?? DateTime.now();
                  final monthLabel = '$totalMonths Month${totalMonths > 1 ? 's' : ''}';
                  final desc = includeOneTimeBill
                      ? 'Estate Dues — $monthLabel + One-Time Bill'
                      : 'Estate Dues — $monthLabel';
                  Navigator.pop(context); // Close the dues sheet first

                  // Show the receipt sheet
                  PaymentReceiptSheet.show(
                    context,
                    paymentType:       'Estate Dues',
                    amountPaid:        totalAmount,
                    reference:         ref,
                    completedAt:       paidAt,
                    description:       desc,
                    periodDescription: monthLabel,
                  );
                } else {
                  setState(() { _errorMessage = controller.error ?? 'Payment failed. Please try again.'; _currentStep = 1; });
                }
              }
            } catch (e) {
              if (mounted) setState(() { _errorMessage = 'An error occurred: $e'; _currentStep = 1; });
            }
          },
        ),
      ],
    );
  }

  // ── Step 2: Processing ────────────────────────────────────────────────────
  Widget _buildProcessingStep() =>  _ProcessingStep();

  // ── Step 3: Success ───────────────────────────────────────────────────────
  Widget _buildSuccessStep() =>  _SuccessStep(message: 'Closing details…');

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _getDurationLabel(int multiplier) {
    final billingFrequency = widget.plan?.hasDues == true ? widget.plan!.duesFrequency : widget.config.billingFrequency;
    final totalMonths = billingFrequency.months * multiplier;
    if (totalMonths < 12) return '$totalMonths Month${totalMonths > 1 ? 's' : ''}';
    final years = totalMonths ~/ 12;
    final rem   = totalMonths % 12;
    if (rem == 0) return '$years Year${years > 1 ? 's' : ''}';
    return '$years Year${years > 1 ? 's' : ''}, $rem Month${rem > 1 ? 's' : ''}';
  }
}

// ── Shared sub-widgets (used by all three sheets) ──────────────────────────────

class _SheetHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onClose;
   const _SheetHeader({required this.title, required this.subtitle, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,    style:  TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.5)),
            Text(subtitle, style:  TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w500)),
          ],
        ),
        GestureDetector(
          onTap: onClose,
          child: Container(
            width: 34, height: 34,
            decoration: BoxDecoration(color: AppColors.bgBase, shape: BoxShape.circle, border: Border.all(color: AppColors.border)),
            child:  Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _BackHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
   const _BackHeader({required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onBack,
          child: Container(
            width: 34, height: 34,
            decoration: BoxDecoration(color: AppColors.bgBase, shape: BoxShape.circle, border: Border.all(color: AppColors.border)),
            child:  Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: AppColors.textSecondary),
          ),
        ),
         SizedBox(width: 12),
        Text(title, style:  TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
      ],
    );
  }
}

class _DurationDropdown extends StatelessWidget {
  final int value;
  final String Function(int) getDurationLabel;
  final ValueChanged<int> onChanged;
   const _DurationDropdown({required this.value, required this.getDurationLabel, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:  EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: value,
          icon:  Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.teal),
          isExpanded: true,
          borderRadius: BorderRadius.circular(14),
          items: [1, 2, 3, 4, 6, 8, 12, 18, 24, 36].map((m) {
            return DropdownMenuItem<int>(
              value: m,
              child: Row(
                children: [
                  Container(
                    padding:  EdgeInsets.all(6),
                    decoration: BoxDecoration(color: AppColors.tealLight, shape: BoxShape.circle),
                    child:  Icon(Icons.calendar_month_rounded, size: 14, color: AppColors.teal),
                  ),
                   SizedBox(width: 12),
                  Text(getDurationLabel(m), style:  TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary, fontSize: 14)),
                ],
              ),
            );
          }).toList(),
          onChanged: (v) { if (v != null) onChanged(v); },
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String label;
  final String value;
   const _InfoBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:  EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accent.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.1), shape: BoxShape.circle),
            child:  Icon(Icons.info_outline_rounded, size: 16, color: AppColors.accent),
          ),
           SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style:  TextStyle(fontSize: 11, color: AppColors.accent, fontWeight: FontWeight.w500)),
              Text(value, style: TextStyle(fontSize: 13, color: AppColors.accent, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReceiptRowData {
  final String label;
  final String value;
   _ReceiptRowData(this.label, this.value);
}

class _ReceiptCard extends StatelessWidget {
  final List<_ReceiptRowData> rows;
  final String totalLabel;
  final String totalValue;
   const _ReceiptCard({required this.rows, required this.totalLabel, required this.totalValue});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:  EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          ...rows.expand((r) => [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(r.label, style:  TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                Text(r.value, style:  TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
              ],
            ),
            Padding(
              padding:  EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, thickness: 1, color: AppColors.border),
            ),
          ]),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(totalLabel, style:  TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              Text(totalValue, style:  TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.teal)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
   const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:  EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.statusErrorLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.statusError.withOpacity(0.2)),
      ),
      child: Row(
        children: [
           Icon(Icons.error_rounded, size: 18, color: AppColors.statusError),
           SizedBox(width: 10),
          Expanded(child: Text(message, style:  TextStyle(color: AppColors.statusError, fontSize: 12, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  final String label;
  final IconData? trailingIcon;
  final VoidCallback onPressed;
   const _SheetButton({required this.label, this.trailingIcon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.teal,
          foregroundColor: Colors.white,


          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style:  TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            if (trailingIcon != null) ...[
               SizedBox(width: 8),
              Icon(trailingIcon, size: 18),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProcessingStep extends StatelessWidget {
   const _ProcessingStep();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 280,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(width: 72, height: 72, child: CircularProgressIndicator(color: AppColors.teal.withOpacity(0.15), strokeWidth: 3)),
              SizedBox(width: 72, height: 72, child: CircularProgressIndicator(color: AppColors.teal, strokeWidth: 3, strokeCap: StrokeCap.round)),
               Icon(Icons.lock_outline_rounded, color: AppColors.teal, size: 22),
            ],
          ),
           SizedBox(height: 28),
           Text('Securely Processing…', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
           SizedBox(height: 6),
           Text('Please verify the transaction on your device', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _SuccessStep extends StatelessWidget {
  final String message;
   const _SuccessStep({required this.message});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 280,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(color: AppColors.statusSuccess.withOpacity(0.1), shape: BoxShape.circle),
            child:  Icon(Icons.check_rounded, size: 40, color: AppColors.statusSuccess),
          ),
           SizedBox(height: 20),
           Text('Payment Successful!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
           SizedBox(height: 6),
          Text(message, style:  TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
