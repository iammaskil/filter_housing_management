import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/resident_rent_config.dart';
import 'package:filter_housing_management_app/src/modules/payments/controller/payment_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Bottom-sheet for confirming rent payment — simplified version of
/// DuesPaymentCard (no multiplier; rent is a fixed per-cycle amount).
class RentPaymentCard extends ConsumerStatefulWidget {
  final ResidentRentConfig config;

  const RentPaymentCard({super.key, required this.config});

  @override
  ConsumerState<RentPaymentCard> createState() => _RentPaymentCardState();
}

class _RentPaymentCardState extends ConsumerState<RentPaymentCard> {
  int _selectedMultiplier = 1;

  // Steps: 0 = Review, 1 = Confirm, 2 = Processing, 3 = Success
  int _step = 0;
  String? _error;

  static const _brandColor = Color(0xFF2FB9B1);
  final BorderRadius _cardRadius = BorderRadius.circular(20);

  final _currencyFmt = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
  final _dateFmt = DateFormat('MMM d, yyyy');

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
    switch (_step) {
      case 0:
        return _buildReviewStep(context);
      case 1:
        return _buildConfirmStep(context);
      case 2:
        return _buildProcessingStep();
      case 3:
        return _buildSuccessStep(context);
      default:
        return const SizedBox.shrink();
    }
  }

  // ── Step 0: Review ──
  Widget _buildReviewStep(BuildContext context) {
    final config = widget.config;
    final frequencyLabel = _frequencyLabel(config.billingFrequency);

    final totalAmount = config.rentAmount * _selectedMultiplier;
    final totalMonths = config.billingFrequency.months * _selectedMultiplier;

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
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _currencyFmt.format(totalAmount),
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: _brandColor,
                  letterSpacing: -1,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 32),

        // Payment Breakdown Details
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              _receiptRow(
                'Rent Amount',
                _currencyFmt.format(config.rentAmount),
                isBold: false,
              ),
              const SizedBox(height: 12),
              _receiptRow('Frequency', frequencyLabel, isBold: false),
              const SizedBox(height: 12),
              _receiptRow('Due Date', _dateFmt.format(config.nextRentDueDate),
                  isBold: false),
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
              icon: const Icon(Icons.keyboard_arrow_down, color: _brandColor),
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
                          color: _brandColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.calendar_month,
                            size: 16, color: _brandColor),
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
                      'New Due Date',
                      style:
                          TextStyle(fontSize: 12, color: Colors.blue.shade900),
                    ),
                    Text(
                      _dateFmt.format(DateTime(
                        config.nextRentDueDate.year,
                        config.nextRentDueDate.month + totalMonths,
                        config.nextRentDueDate.day,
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

        const SizedBox(height: 32),

        // Proceed button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: () => setState(() => _step = 1),
            style: ElevatedButton.styleFrom(
              backgroundColor: _brandColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Text(
                  'Review Payment',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Step 1: Confirm ──
  Widget _buildConfirmStep(BuildContext context) {
    final config = widget.config;
    final totalAmount = config.rentAmount * _selectedMultiplier;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Navigation Header
        Row(
          children: [
            InkWell(
              onTap: () {
                if (_error != null) {
                  setState(() {
                    _error = null;
                    _step = 0;
                  });
                } else {
                  setState(() => _step = 0);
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
              _receiptRow('Duration', _getDurationLabel(_selectedMultiplier),
                  isBold: false),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              _receiptRow('Rent', _currencyFmt.format(totalAmount),
                  isBold: false),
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
                    _currencyFmt.format(totalAmount),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      color: _brandColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        if (_error != null) ...[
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
                    _error!,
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

        // Confirm button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: () => _processPayment(),
            style: ElevatedButton.styleFrom(
              backgroundColor: _brandColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text('Confirm & Pay Now',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  // ── Step 2: Processing ──
  Widget _buildProcessingStep() {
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
                  color: _brandColor.withOpacity(0.2),
                  strokeWidth: 4,
                ),
              ),
              const SizedBox(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  color: _brandColor,
                  strokeWidth: 4,
                  strokeCap: StrokeCap.round,
                  value: null,
                ),
              ),
              const Icon(Icons.lock_outline, color: _brandColor, size: 24),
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

  // ── Step 3: Success ──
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
          const Text('Payment Successful!',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            'Closing details...',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          ),
        ],
      ),
    );
  }

  // ── Payment logic ──
  Future<void> _processPayment() async {
    setState(() {
      _step = 2;
      _error = null;
    });

    try {
      final controller = ref.read(paymentControllerProvider.notifier);
      final totalAmount = widget.config.rentAmount * _selectedMultiplier;
      final totalMonths =
          widget.config.billingFrequency.months * _selectedMultiplier;

      final success = await controller.payRent(
        amount: totalAmount,
        frequencyMonths: totalMonths,
      );

      if (success) {
        if (mounted) {
          setState(() => _step = 3);
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) Navigator.pop(context);
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _step = 1;
            _error = controller.error ?? 'Payment failed. Please try again.';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _step = 1;
          _error = 'An error occurred: $e';
        });
      }
    }
  }

  // ── UI helpers ──
  Widget _receiptRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w500)),
        Text(value,
            style: TextStyle(
                fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
                fontSize: isBold ? 18 : 14,
                color: const Color(0xFF1A1A2E))),
      ],
    );
  }

  String _frequencyLabel(BillingFrequency freq) {
    switch (freq) {
      case BillingFrequency.monthly:
        return 'Monthly';
      case BillingFrequency.biMonthly:
        return 'Bi-Monthly';
      case BillingFrequency.quarterly:
        return 'Quarterly';
      case BillingFrequency.semiAnnually:
        return 'Semi-Annual';
      case BillingFrequency.annually:
        return 'Annual';
    }
  }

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
