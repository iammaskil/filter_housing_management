import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/resident_rent_config.dart';
import 'package:filter_housing_management_app/src/modules/payments/controller/payment_controller.dart';
// Shared design tokens & sub-widgets are defined in dues_payment_card.dart
// and re-used here via the same file's private classes.
// If splitting files, extract _DS + shared widgets to a payment_sheet_widgets.dart.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';



// ── Widget ─────────────────────────────────────────────────────────────────────

class RentPaymentCard extends ConsumerStatefulWidget {
  final ResidentRentConfig config;
   RentPaymentCard({super.key, required this.config});

  @override
  ConsumerState<RentPaymentCard> createState() => _RentPaymentCardState();
}

class _RentPaymentCardState extends ConsumerState<RentPaymentCard> {
  int _selectedMultiplier = 1;
  int _step = 0;
  String? _error;

  final _currencyFmt = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
  final _dateFmt     = DateFormat('MMM d, yyyy');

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
            boxShadow: [
              BoxShadow(color: AppColors.navy.withOpacity(0.10), blurRadius: 24, offset:  Offset(0, 8)),
              BoxShadow(color: AppColors.navy.withOpacity(0.04), blurRadius: 6,  offset:  Offset(0, 2)),
            ],
          ),
          padding:  EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: _buildCurrentStep(context),
        ),
      ),
    );
  }

  Widget _buildCurrentStep(BuildContext context) {
    switch (_step) {
      case 0: return _buildReviewStep(context);
      case 1: return _buildConfirmStep(context);
      case 2: return _buildProcessingStep();
      case 3: return _buildSuccessStep();
      default: return  SizedBox.shrink();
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
        _SheetHeader(title: 'Make Payment', subtitle: 'Step 1 of 2', onClose: () => Navigator.pop(context)),
         SizedBox(height: 28),

        // ── Hero amount ──────────────────────────────────────
        Center(
          child: Column(
            children: [
               Text('Total Amount', style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600, letterSpacing: 1)),
               SizedBox(height: 6),
              Text(
                _currencyFmt.format(totalAmount),
                style:  TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: AppColors.teal, letterSpacing: -1),
              ),
            ],
          ),
        ),
         SizedBox(height: 24),

        // ── Breakdown mini-card ──────────────────────────────
        _ReceiptCard(
          rows: [
            _ReceiptRowData('Rent Amount', _currencyFmt.format(config.rentAmount)),
            _ReceiptRowData('Frequency',   _frequencyLabel(config.billingFrequency)),
            _ReceiptRowData('Due Date',    _dateFmt.format(config.nextRentDueDate)),
          ],
          showTotal: false,
        ),
         SizedBox(height: 20),

        // ── Duration selector ────────────────────────────────
         Text('Payment Duration', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
         SizedBox(height: 8),
        _DurationDropdown(
          value: _selectedMultiplier,
          getDurationLabel: _getDurationLabel,
          onChanged: (v) => setState(() => _selectedMultiplier = v),
        ),
         SizedBox(height: 16),

        // ── New due date info ────────────────────────────────
        _InfoBox(
          label: 'New Due Date',
          value: _dateFmt.format(DateTime(
            config.nextRentDueDate.year,
            config.nextRentDueDate.month + totalMonths,
            config.nextRentDueDate.day,
          )),
        ),
         SizedBox(height: 24),

        _SheetButton(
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
        _BackHeader(
          title: 'Confirm Details',
          onBack: () => setState(() { _error = null; _step = 0; }),
        ),
         SizedBox(height: 20),

        _ReceiptCard(
          rows: [
            _ReceiptRowData('Duration', _getDurationLabel(_selectedMultiplier)),
            _ReceiptRowData('Rent',     _currencyFmt.format(totalAmount)),
          ],
          totalLabel: 'Total Payment',
          totalValue: _currencyFmt.format(totalAmount),
        ),

        if (_error != null) ...[
           SizedBox(height: 14),
          _ErrorBanner(message: _error!),
        ],
         SizedBox(height: 24),

        _SheetButton(
          label: 'Confirm & Pay Now',
          onPressed: _processPayment,
        ),
      ],
    );
  }

  // ── Step 2 & 3 ────────────────────────────────────────────────────────────
  Widget _buildProcessingStep() =>  _ProcessingStep();
  Widget _buildSuccessStep()    =>  _SuccessStep(message: 'Closing details…');

  // ── Payment logic ─────────────────────────────────────────────────────────

  Future<void> _processPayment() async {
    setState(() { _step = 2; _error = null; });
    try {
      final controller  = ref.read(paymentControllerProvider.notifier);
      final totalAmount = widget.config.rentAmount * _selectedMultiplier;
      final totalMonths = widget.config.billingFrequency.months * _selectedMultiplier;
      final success     = await controller.payRent(amount: totalAmount, frequencyMonths: totalMonths);
      if (mounted) {
        if (success) {
          setState(() => _step = 3);
          Future.delayed( Duration(seconds: 2), () { if (mounted) Navigator.pop(context); });
        } else {
          setState(() { _step = 1; _error = controller.error ?? 'Payment failed. Please try again.'; });
        }
      }
    } catch (e) {
      if (mounted) setState(() { _step = 1; _error = 'An error occurred: $e'; });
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
    if (totalMonths < 12) return '$totalMonths Month${totalMonths > 1 ? 's' : ''}';
    final years = totalMonths ~/ 12;
    final rem   = totalMonths % 12;
    if (rem == 0) return '$years Year${years > 1 ? 's' : ''}';
    return '$years Year${years > 1 ? 's' : ''}, $rem Month${rem > 1 ? 's' : ''}';
  }
}

// ── Shared sub-widgets ─────────────────────────────────────────────────────────

class _SheetHeader extends StatelessWidget {
  final String title, subtitle;
  final VoidCallback onClose;
   _SheetHeader({required this.title, required this.subtitle, required this.onClose});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,    style:  TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.5)),
        Text(subtitle, style:  TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w500)),
      ]),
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

class _BackHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
   _BackHeader({required this.title, required this.onBack});
  @override
  Widget build(BuildContext context) => Row(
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

class _DurationDropdown extends StatelessWidget {
  final int value;
  final String Function(int) getDurationLabel;
  final ValueChanged<int> onChanged;
   _DurationDropdown({required this.value, required this.getDurationLabel, required this.onChanged});
  @override
  Widget build(BuildContext context) => Container(
    padding:  EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    decoration: BoxDecoration(color: AppColors.bgBase, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<int>(
        value: value,
        icon:  Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.teal),
        isExpanded: true,
        borderRadius: BorderRadius.circular(14),
        items: [1, 2, 3, 4, 6, 8, 12, 18, 24, 36].map((m) => DropdownMenuItem<int>(
          value: m,
          child: Row(children: [
            Container(padding:  EdgeInsets.all(6), decoration:  BoxDecoration(color: AppColors.tealLight, shape: BoxShape.circle), child:  Icon(Icons.calendar_month_rounded, size: 14, color: AppColors.teal)),
             SizedBox(width: 12),
            Text(getDurationLabel(m), style:  TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary, fontSize: 14)),
          ]),
        )).toList(),
        onChanged: (v) { if (v != null) onChanged(v); },
      ),
    ),
  );
}

class _InfoBox extends StatelessWidget {
  final String label, value;
   _InfoBox({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Container(
    padding:  EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.accentLight, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.accent.withOpacity(0.2))),
    child: Row(children: [
      Container(width: 32, height: 32, decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.1), shape: BoxShape.circle), child:  Icon(Icons.info_outline_rounded, size: 16, color: AppColors.accent)),
       SizedBox(width: 12),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style:  TextStyle(fontSize: 11, color: AppColors.accent, fontWeight: FontWeight.w500)),
        Text(value, style:  TextStyle(fontSize: 13, color: AppColors.accent, fontWeight: FontWeight.w700)),
      ]),
    ]),
  );
}

class _ReceiptRowData {
  final String label, value;
   _ReceiptRowData(this.label, this.value);
}

class _ReceiptCard extends StatelessWidget {
  final List<_ReceiptRowData> rows;
  final bool showTotal;
  final String? totalLabel, totalValue;
   _ReceiptCard({required this.rows, this.showTotal = true, this.totalLabel, this.totalValue});
  @override
  Widget build(BuildContext context) => Container(
    padding:  EdgeInsets.all(18),
    decoration: BoxDecoration(color: AppColors.bgBase, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
    child: Column(
      children: [
        ...rows.expand((r) => [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(r.label, style:  TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
            Text(r.value, style:  TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          ]),
          if (r != rows.last || showTotal) Padding(
            padding:  EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, thickness: 1, color: AppColors.border),
          ),
        ]),
        if (showTotal && totalLabel != null && totalValue != null)
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(totalLabel!, style:  TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            Text(totalValue!, style:  TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.teal)),
          ]),
      ],
    ),
  );
}

class _ErrorBanner extends StatelessWidget {
  final String message;
   _ErrorBanner({required this.message});
  @override
  Widget build(BuildContext context) => Container(
    padding:  EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.statusErrorLight, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.statusError.withOpacity(0.2))),
    child: Row(children: [
       Icon(Icons.error_rounded, size: 18, color: AppColors.statusError),
       SizedBox(width: 10),
      Expanded(child: Text(message, style:  TextStyle(color: AppColors.statusError, fontSize: 12, fontWeight: FontWeight.w500))),
    ]),
  );
}

class _SheetButton extends StatelessWidget {
  final String label;
  final IconData? trailingIcon;
  final VoidCallback onPressed;
   _SheetButton({required this.label, this.trailingIcon, required this.onPressed});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity, height: 54,
    child: ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.teal, foregroundColor: Colors.white,
        elevation: 6, shadowColor: AppColors.teal.withOpacity(0.35),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(label, style:  TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        if (trailingIcon != null) ...[ SizedBox(width: 8), Icon(trailingIcon, size: 18)],
      ]),
    ),
  );
}

class _ProcessingStep extends StatelessWidget {
   _ProcessingStep();
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 280,
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Stack(alignment: Alignment.center, children: [
        SizedBox(width: 72, height: 72, child: CircularProgressIndicator(color: AppColors.teal.withOpacity(0.15), strokeWidth: 3)),
        SizedBox(width: 72, height: 72, child: CircularProgressIndicator(color: AppColors.teal, strokeWidth: 3, strokeCap: StrokeCap.round)),
         Icon(Icons.lock_outline_rounded, color: AppColors.teal, size: 22),
      ]),
       SizedBox(height: 28),
       Text('Securely Processing…', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
       SizedBox(height: 6),
       Text('Please verify the transaction on your device', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
    ]),
  );
}

class _SuccessStep extends StatelessWidget {
  final String message;
   _SuccessStep({required this.message});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 280,
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        width: 80, height: 80,
        decoration: BoxDecoration(color: AppColors.statusSuccess.withOpacity(0.1), shape: BoxShape.circle),
        child:  Icon(Icons.check_rounded, size: 40, color: AppColors.statusSuccess),
      ),
       SizedBox(height: 20),
       Text('Payment Successful!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
       SizedBox(height: 6),
      Text(message, style:  TextStyle(fontSize: 13, color: AppColors.textSecondary)),
    ]),
  );
}
