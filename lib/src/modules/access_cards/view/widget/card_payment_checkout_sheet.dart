import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/access_card_request.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/controller/access_cards_controller.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/payment_receipt_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class CardPaymentCheckoutSheet extends ConsumerStatefulWidget {
  final AccessCardRequest request;
  final int amount;

  const CardPaymentCheckoutSheet({
    super.key,
    required this.request,
    required this.amount,
  });

  static Future<void> show(
    BuildContext context, {
    required AccessCardRequest request,
    required int amount,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CardPaymentCheckoutSheet(
        request: request,
        amount: amount,
      ),
    );
  }

  @override
  ConsumerState<CardPaymentCheckoutSheet> createState() =>
      _CardPaymentCheckoutSheetState();
}

class _CardPaymentCheckoutSheetState
    extends ConsumerState<CardPaymentCheckoutSheet> {
  bool _isPaying = false;

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final formattedPrice = currencyFormat.format(widget.amount);
    final user = ref.watch(userProvider).user.value;
    final controller = ref.watch(accessCardsControllerProvider);
    final isLoading = controller.isLoading || _isPaying;

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.bgBase,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
              20, 16, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 48,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Header title
                Text(
                  'CARD PAYMENT CHECKOUT',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.rf,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Review and complete your payment',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 9.rf,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),

                // Summary Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                ),
                                child: Icon(Icons.credit_card_rounded,
                                    color: AppColors.primary, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Access Card Request',
                                    style: TextStyle(
                                      fontSize: 12.rf,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Cardholder: ${widget.request.targetName}',
                                    style: TextStyle(
                                      fontSize: 9.5.rf,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(height: 1, color: Color(0xFFE2E8F0)),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Payable',
                            style: TextStyle(
                              fontSize: 11.rf,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            formattedPrice,
                            style: TextStyle(
                              fontSize: 16.rf,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Breakdown Details Box
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _CheckoutDetailRow(
                        label: 'Resident',
                        value: user?.name ?? 'Resident',
                      ),
                      const SizedBox(height: 10),
                      const _CheckoutDetailRow(
                        label: 'Item',
                        value: 'NFC Access Card',
                      ),
                      const SizedBox(height: 10),
                      const _CheckoutDetailRow(
                        label: 'Payment Gateway',
                        value: 'Paystack (Secure)',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Submit / Checkout Button
                AppButton.solid(
                  text: 'Proceed to Paystack ($formattedPrice)',
                  icon: isLoading
                      ? null
                      : const Icon(Icons.lock_outline_rounded,
                          color: Colors.white, size: 18),
                  isLoading: isLoading,
                  onPressed: isLoading
                      ? null
                      : () async {
                          setState(() => _isPaying = true);
                          try {
                            final result = await controller.payForCard(
                              context: context,
                              request: widget.request,
                              amount: widget.amount,
                            );

                            if (result.success && context.mounted) {
                              Navigator.pop(context); // Close checkout sheet

                              // Display receipt sheet with animated checkmark
                              PaymentReceiptSheet.show(
                                context,
                                paymentType: 'Access Card Processing Fee',
                                amountPaid: result.amount > 0 ? result.amount : widget.amount,
                                reference: result.reference ??
                                    'CARD_${DateTime.now().millisecondsSinceEpoch}',
                                completedAt: DateTime.now(),
                                description:
                                    'Physical access card processing fee for ${widget.request.targetName}',
                                periodDescription: 'Access Card',
                                billId: widget.request.billId,
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _isPaying = false);
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckoutDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _CheckoutDetailRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5.rf,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 9.5.rf,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
