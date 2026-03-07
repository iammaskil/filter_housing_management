import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/modules/payments/controller/payment_controller.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class DuesPaymentCard extends ConsumerStatefulWidget {
  final EstatePaymentConfig config;
  final ResidentPaymentStatus? status;
  final PaymentStatusType? computedStatus;
  final int unitMultiplier;

  const DuesPaymentCard({
    super.key,
    required this.config,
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

  // UI Constants
  final Color _primaryColor = const Color(0xFF2FB9B1);
  final BorderRadius _cardRadius = BorderRadius.circular(20);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16, // Added side padding for floating card effect
        right: 16,
        top: 16,
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 300),
        alignment: Alignment.topCenter,
        curve: Curves.easeInOut,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: _cardRadius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: _buildCurrentStep(context),
        ),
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
        return _buildProcessingStep(context);
      case 3:
        return _buildSuccessStep(context);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildConfigureStep(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat = DateFormat('MMM d, yyyy');

    // Logic remains exactly the same
    final includeOneTimeBill = widget.config.oneTimeBillEnabled &&
        widget.status != null &&
        !widget.status!.oneTimeBillPaid;

    final periodicAmount =
        widget.config.duesAmount * _selectedMultiplier * widget.unitMultiplier;
    final oneTimeAmount =
        includeOneTimeBill ? widget.config.oneTimeBillAmount : 0;
    final totalAmount = periodicAmount + oneTimeAmount;

    final totalMonths =
        widget.config.billingFrequency.months * _selectedMultiplier;

    final actualStatus = widget.computedStatus ?? widget.status?.status;
    final needsPayment = actualStatus == PaymentStatusType.grace ||
        actualStatus == PaymentStatusType.restricted;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Make Payment',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  'Step 1 of 2',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 20),
              ),
              color: Colors.grey.shade700,
            )
          ],
        ),
        const SizedBox(height: 32),

        // Amount Display (Hero)
        Center(
          child: Column(
            children: [
              Text(
                'Total Amount',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  // uppercase: true,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                currencyFormat.format(totalAmount),
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: _primaryColor,
                  letterSpacing: -1,
                ),
              ),
              if (includeOneTimeBill) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.orange.shade100),
                  ),
                  child: Text(
                    '+ One-Time Bill Included',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.orange.shade800,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 32),

        // Duration Selector (Styled as Input Field)
        const Text(
          "Payment Duration",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedMultiplier,
              icon: Icon(Icons.keyboard_arrow_down, color: _primaryColor),
              isExpanded: true,
              borderRadius: BorderRadius.circular(16),
              items: [1, 2, 3, 4, 6, 8, 12, 18, 24, 36].map((multiplier) {
                return DropdownMenuItem<int>(
                  value: multiplier,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: _primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.calendar_month,
                            size: 16, color: _primaryColor),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _getDurationLabel(multiplier),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedMultiplier = value;
                  });
                }
              },
            ),
          ),
        ),

        // Info Card
        if (widget.status != null) ...[
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50.withOpacity(0.3),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.blue.shade50),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 20, color: Colors.blue.shade700),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'New Expiry Date',
                        style: TextStyle(
                            fontSize: 12, color: Colors.blue.shade900),
                      ),
                      Text(
                        dateFormat.format(DateTime(
                          widget.status!.nextDueDate.year,
                          widget.status!.nextDueDate.month + totalMonths,
                          widget.status!.nextDueDate.day,
                        )),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 32),

        // Primary Button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: () {
              setState(() {
                _currentStep = 1;
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  needsPayment ? 'Review & Pay' : 'Review Payment',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, size: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmStep(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);

    // Logic remains exactly the same
    final includeOneTimeBill = widget.config.oneTimeBillEnabled &&
        widget.status != null &&
        !widget.status!.oneTimeBillPaid;
    final periodicAmount =
        widget.config.duesAmount * _selectedMultiplier * widget.unitMultiplier;
    final oneTimeAmount =
        includeOneTimeBill ? widget.config.oneTimeBillAmount : 0;
    final totalAmount = periodicAmount + oneTimeAmount;
    final totalMonths =
        widget.config.billingFrequency.months * _selectedMultiplier;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Navigation Header
        Row(
          children: [
            InkWell(
              onTap: () {
                if (_errorMessage != null) {
                  setState(() {
                    _errorMessage = null;
                    _currentStep = 0;
                  });
                } else {
                  setState(() => _currentStep = 0);
                }
              },
              borderRadius: BorderRadius.circular(50),
              child: Container(
                padding: const EdgeInsets.all(8),
                child: const Icon(Icons.arrow_back, size: 24),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Confirm Details',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Receipt Card
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              _buildReceiptRow(
                  'Duration', _getDurationLabel(_selectedMultiplier),
                  isBold: true),
              if (widget.unitMultiplier > 1) ...[
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                _buildReceiptRow(
                    'Unit Size', '${widget.unitMultiplier} Residents'),
              ],
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              _buildReceiptRow(
                  'Periodic Dues', currencyFormat.format(periodicAmount)),
              if (includeOneTimeBill) ...[
                const SizedBox(height: 12),
                _buildReceiptRow(
                    'One-Time Bill', currencyFormat.format(oneTimeAmount)),
              ],
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Payment',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    currencyFormat.format(totalAmount),
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      color: _primaryColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Error Feedback
        if (_errorMessage != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.shade100),
            ),
            child: Row(
              children: [
                Icon(Icons.error_rounded, size: 20, color: Colors.red.shade700),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                        color: Colors.red.shade900,
                        fontSize: 13,
                        fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 32),

        // Action Button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: () async {
              setState(() => _currentStep = 2); // Processing

              try {
                final controller = ref.read(paymentControllerProvider.notifier);

                final success = await controller.payDues(
                  amount: totalAmount,
                  frequencyMonths: totalMonths,
                  includesOneTimeBill: includeOneTimeBill,
                );

                if (success == true) {
                  if (mounted) {
                    setState(() => _currentStep = 3); // Success
                    Future.delayed(const Duration(seconds: 2), () {
                      if (mounted) Navigator.pop(context);
                    });
                  }
                } else {
                  if (mounted) {
                    setState(() {
                      _errorMessage = 'Payment failed. Please try again.';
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
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              'Confirm & Pay Now',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProcessingStep(BuildContext context) {
    return SizedBox(
      height: 300,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  color: _primaryColor.withOpacity(0.2),
                  strokeWidth: 4,
                ),
              ),
              SizedBox(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  color: _primaryColor,
                  strokeWidth: 4,
                  strokeCap: StrokeCap.round,
                  value: null, // Indeterminate
                ),
              ),
              Icon(Icons.lock_outline, color: _primaryColor, size: 24),
            ],
          ),
          const SizedBox(height: 32),
          const Text(
            'Securely Processing...',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Please verify the transaction on your device',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessStep(BuildContext context) {
    return SizedBox(
      height: 300,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_rounded,
                size: 60, color: Colors.green.shade600),
          ),
          const SizedBox(height: 24),
          const Text(
            'Payment Successful!',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Closing details...',
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  // Helper Widget for Receipt
  Widget _buildReceiptRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 14,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            fontSize: 14,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  // Helper Logic (Unchanged)
  String _getDurationLabel(int multiplier) {
    final frequency = widget.config.billingFrequency;
    final totalMonths = frequency.months * multiplier;

    if (totalMonths < 12) {
      return '$totalMonths Month${totalMonths > 1 ? 's' : ''}';
    } else {
      final years = totalMonths ~/ 12;
      final remainingMonths = totalMonths % 12;
      if (remainingMonths == 0) {
        return '$years Year${years > 1 ? 's' : ''}';
      }
      return '$years Year${years > 1 ? 's' : ''}, $remainingMonths Month${remainingMonths > 1 ? 's' : ''}';
    }
  }
}
