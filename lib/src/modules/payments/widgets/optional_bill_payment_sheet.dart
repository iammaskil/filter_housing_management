import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/modules/payments/controller/payment_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';



// ── Widget ─────────────────────────────────────────────────────────────────────

class OptionalBillPaymentSheet extends ConsumerStatefulWidget {
  final OneTimeBill bill;
  final int unitMultiplier;

   OptionalBillPaymentSheet({
    super.key,
    required this.bill,
    this.unitMultiplier = 1,
  });

  @override
  ConsumerState<OptionalBillPaymentSheet> createState() => _OptionalBillPaymentSheetState();
}

class _OptionalBillPaymentSheetState extends ConsumerState<OptionalBillPaymentSheet> {
  int _currentStep = 0; // 0: Review, 1: Confirm, 2: Processing, 3: Success
  String? _errorMessage;

  final _currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: AnimatedSize(
        duration:  Duration(milliseconds: 300),
        alignment: Alignment.topCenter,
        curve: Curves.easeInOut,
        child: Container(
          width: double.infinity,
          decoration:  BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding:  EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: _buildCurrentStep(context),
        ),
      ),
    );
  }

  Widget _buildCurrentStep(BuildContext context) {
    switch (_currentStep) {
      case 0: return _buildReviewStep(context);
      case 1: return _buildConfirmStep(context);
      case 2: return _buildProcessingStep();
      case 3: return _buildSuccessStep();
      default: return  SizedBox.shrink();
    }
  }

  // ── Step 0: Review ────────────────────────────────────────────────────────

  Widget _buildReviewStep(BuildContext context) {
    final totalAmount = widget.bill.amount * widget.unitMultiplier;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Drag handle
        Center(child: Container(width: 36, height: 4, margin:  EdgeInsets.only(bottom: 18), decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),

        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
             Text('Review Payment', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.5)),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 34, height: 34,
                decoration: BoxDecoration(color: AppColors.bgBase, shape: BoxShape.circle, border: Border.all(color: AppColors.border)),
                child:  Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
         SizedBox(height: 28),

        // ── Hero amount ──────────────────────────────────────
        Center(
          child: Column(
            children: [
               Text('Total Amount', style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600, letterSpacing: 1)),
               SizedBox(height: 6),
              Text(
                _currencyFormat.format(totalAmount),
                style:  TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: AppColors.teal, letterSpacing: -1, height: 1.0),
              ),
            ],
          ),
        ),
         SizedBox(height: 24),

        // ── Bill detail card ─────────────────────────────────
        Container(
          padding:  EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.bgBase,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(color: AppColors.tealLight, borderRadius: BorderRadius.circular(10)),
                child:  Icon(Icons.receipt_long_rounded, size: 20, color: AppColors.teal),
              ),
               SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.bill.title, style:  TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    if (widget.bill.description != null) ...[
                       SizedBox(height: 4),
                      Text(
                        widget.bill.description!,
                        style:  TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
         SizedBox(height: 24),

        _SheetButton(
          label: 'Continue to Pay',
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: () => setState(() => _currentStep = 1),
        ),
        SizedBox(height: MediaQuery.of(context).viewPadding.bottom),
      ],
    );
  }

  // ── Step 1: Confirm ───────────────────────────────────────────────────────

  Widget _buildConfirmStep(BuildContext context) {
    final totalAmount = widget.bill.amount * widget.unitMultiplier;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(child: Container(width: 36, height: 4, margin:  EdgeInsets.only(bottom: 18), decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),

        // Header with back
        _BackHeader(
          title: 'Confirm Payment',
          onBack: () => setState(() { _errorMessage = null; _currentStep = 0; }),
        ),
         SizedBox(height: 20),

        // ── Receipt card ─────────────────────────────────────
        Container(
          padding:  EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.bgBase,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              _InfoRow(label: 'Bill Title', value: widget.bill.title,  icon: Icons.description_outlined),
              if (widget.unitMultiplier > 1) ...[
                Padding(padding:  EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, thickness: 1, color: AppColors.border)),
                _InfoRow(label: 'Active Unit Size', value: '${widget.unitMultiplier} Residents', icon: Icons.group_outlined),
              ],
              Padding(padding:  EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, thickness: 1, color: AppColors.border)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   Text('Total Payment', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                  Text(_currencyFormat.format(totalAmount), style:  TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.teal)),
                ],
              ),
            ],
          ),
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
              final success    = await controller.payBill(widget.bill.billId, amount: totalAmount);
              if (mounted) {
                if (success == true) {
                  setState(() => _currentStep = 3);
                  Future.delayed( Duration(seconds: 3), () { if (mounted) Navigator.pop(context); });
                } else {
                  setState(() { _errorMessage = 'Payment failed. Please try again.'; _currentStep = 1; });
                }
              }
            } catch (e) {
              if (mounted) setState(() { _errorMessage = 'An error occurred: $e'; _currentStep = 1; });
            }
          },
        ),
        SizedBox(height: MediaQuery.of(context).viewPadding.bottom),
      ],
    );
  }

  // ── Step 2 & 3 ────────────────────────────────────────────────────────────
  Widget _buildProcessingStep() =>  _ProcessingStep();
  Widget _buildSuccessStep()    =>  _SuccessStep(message: 'Redirecting…');
}

// ── Shared sub-widgets ─────────────────────────────────────────────────────────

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

class _InfoRow extends StatelessWidget {
  final String label, value;
  final IconData icon;
   _InfoRow({required this.label, required this.value, required this.icon});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 34, height: 34,
        decoration: BoxDecoration(color: AppColors.tealLight, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 16, color: AppColors.teal),
      ),
       SizedBox(width: 12),
      Expanded(child: Text(label, style:  TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w500))),
      Flexible(child: Text(value, style:  TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary), textAlign: TextAlign.end, overflow: TextOverflow.ellipsis)),
    ],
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
       Text('Processing Payment…', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
       SizedBox(height: 6),
       Text('Please do not close this screen', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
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
