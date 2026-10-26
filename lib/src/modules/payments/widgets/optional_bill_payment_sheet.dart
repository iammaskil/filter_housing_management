import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/controller/payment_controller.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/payment_receipt_sheet.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/payment_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';

// ── Widget ─────────────────────────────────────────────────────────────────────

class OptionalBillPaymentSheet extends ConsumerStatefulWidget {
  final OneTimeBill bill;
  final int unitMultiplier;

   const OptionalBillPaymentSheet({
    super.key,
    required this.bill,
    this.unitMultiplier = 1,
  });

  @override
  ConsumerState<OptionalBillPaymentSheet> createState() =>
      _OptionalBillPaymentSheetState();
}

class _OptionalBillPaymentSheetState
    extends ConsumerState<OptionalBillPaymentSheet> {
  // Steps: 0 = Review, 1 = Confirm, 2 = Processing
  // Step 3 (success) removed — receipt sheet handles success UI.
  int _currentStep = 0;
  String? _errorMessage;

  final _currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 540,
              maxHeight: MediaQuery.sizeOf(context).height * 0.9,
            ),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 300),
              alignment: Alignment.bottomCenter,
              curve: Curves.easeInOut,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: _buildCurrentStep(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStep(BuildContext context) {
    switch (_currentStep) {
      case 0:  return _buildReviewStep(context);
      case 1:  return _buildConfirmStep(context);
      case 2:  return  PaymentProcessingStep();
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
         PaymentDragHandle(),

        // ── Header ───────────────────────────────────────────
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
             Text(
              'Review Payment',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.bgBase,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child:  Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
         SizedBox(height: 28),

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
               SizedBox(height: 6),
              Text(
                _currencyFormat.format(totalAmount),
                style:  TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: AppColors.teal,
                  letterSpacing: -1,
                  height: 1.0,
                ),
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
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.tealLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child:  Icon(
                  Icons.receipt_long_rounded,
                  size: 20,
                  color: AppColors.teal,
                ),
              ),
               SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.bill.title,
                      style:  TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (widget.bill.description != null) ...[
                       SizedBox(height: 4),
                      Text(
                        widget.bill.description!,
                        style:  TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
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

        PaymentSheetButton(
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
         PaymentDragHandle(),

        PaymentBackHeader(
          title: 'Confirm Payment',
          onBack: () => setState(() {
            _errorMessage = null;
            _currentStep  = 0;
          }),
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
              _InfoRow(
                label: 'Bill Title',
                value: widget.bill.title,
                icon: Icons.description_outlined,
              ),
              if (widget.unitMultiplier > 1) ...[
                 Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(
                      height: 1, thickness: 1, color: AppColors.border),
                ),
                _InfoRow(
                  label: 'Active Unit Size',
                  value: '${widget.unitMultiplier} Residents',
                  icon: Icons.group_outlined,
                ),
              ],
               Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child:
                    Divider(height: 1, thickness: 1, color: AppColors.border),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   Text(
                    'Total Payment',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    _currencyFormat.format(totalAmount),
                    style:  TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppColors.teal,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        if (_errorMessage != null) ...[
           SizedBox(height: 14),
          PaymentErrorBanner(message: _errorMessage!),
        ],
         SizedBox(height: 24),

        PaymentSheetButton(
          label: 'Confirm & Pay Now',
          onPressed: () => _processPayment(context, totalAmount: totalAmount),
        ),
        SizedBox(height: MediaQuery.of(context).viewPadding.bottom),
      ],
    );
  }

  // ── Payment logic ─────────────────────────────────────────────────────────

  Future<void> _processPayment(
    BuildContext context, {
    required int totalAmount,
  }) async {
    setState(() {
      _currentStep  = 2;
      _errorMessage = null;
    });

    try {
      final controller = ref.read(paymentControllerProvider.notifier);
      final success = await controller.payBill(
        widget.bill.billId,
        context: context,
        amount: totalAmount,
        billTitle: widget.bill.title,
      );

      if (!mounted) return;

      if (success == true) {
        if (widget.bill.isAccessCard) {
          try {
            final eId = ref.read(userProvider).user.value?.estateId;
            if (eId != null) {
              final reqSnap = await FirebaseFirestore.instance
                  .collection(FP.cardRequests(eId))
                  .where('bill_id', isEqualTo: widget.bill.billId)
                  .get();
              for (final doc in reqSnap.docs) {
                await doc.reference.update({
                  'status': 'paid',
                  'payment_status': 'paid',
                  'expires_at': null,
                });
              }
            }
          } catch (_) {}
        }

        final payRef     = controller.lastPaymentReference ?? 'REF_NOT_FOUND';
        final paidAt     = controller.lastPaymentCompletedAt ?? DateTime.now();
        final desc       = widget.bill.description != null && widget.bill.description!.isNotEmpty
            ? '${widget.bill.title} — ${widget.bill.description}'
            : widget.bill.title;
        Navigator.pop(context); // close bill sheet
        PaymentReceiptSheet.show(
          context,
          paymentType:       widget.bill.title,
          amountPaid:        totalAmount,
          reference:         payRef,
          completedAt:       paidAt,
          description:       desc,
          periodDescription: 'One-Time Bill',
          billId:            widget.bill.billId,
        );
      } else {
        setState(() {
          _errorMessage =
              controller.error ?? 'Payment failed. Please try again.';
          _currentStep = 1;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'An error occurred: $e';
          _currentStep  = 1;
        });
      }
    }
  }
}

// ── Local sub-widget (bill-specific, not shared) ───────────────────────────────

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

   const _InfoRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.tealLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: AppColors.teal),
        ),
         SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style:  TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            style:  TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}