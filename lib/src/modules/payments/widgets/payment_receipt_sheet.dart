// ── payment_receipt_sheet.dart ──────────────────────────────────────────────
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class PaymentReceiptSheet extends StatefulWidget {
  final String paymentType;
  final int amountPaid;
  final String reference;
  final DateTime completedAt;
  final VoidCallback? onDone;
  final String? description;
  final String? periodDescription;
  final String? billId;

  const PaymentReceiptSheet({
    super.key,
    required this.paymentType,
    required this.amountPaid,
    required this.reference,
    required this.completedAt,
    this.description,
    this.periodDescription,
    this.billId,
    this.onDone,
  });

  static Future<void> show(
    BuildContext context, {
    required String paymentType,
    required int amountPaid,
    required String reference,
    required DateTime completedAt,
    String? description,
    String? periodDescription,
    String? billId,
    VoidCallback? onDone,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => PaymentReceiptSheet(
        paymentType: paymentType,
        amountPaid: amountPaid,
        reference: reference,
        completedAt: completedAt,
        description: description,
        periodDescription: periodDescription,
        billId: billId,
        onDone: onDone,
      ),
    );
  }

  @override
  State<PaymentReceiptSheet> createState() => _PaymentReceiptSheetState();
}

class _PaymentReceiptSheetState extends State<PaymentReceiptSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _checkController;
  late Animation<double> _checkScale;
  late Animation<double> _checkOpacity;

  final _currency = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
  final _dateTimeFormat = DateFormat('MMM d, yyyy · h:mm a');

  @override
  void initState() {
    super.initState();
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _checkScale = CurvedAnimation(parent: _checkController, curve: Curves.elasticOut);
    _checkOpacity = CurvedAnimation(parent: _checkController, curve: Curves.easeIn);

    Future.delayed(const Duration(milliseconds: 250), () {
      if (mounted) _checkController.forward();
    });
  }

  @override
  void dispose() {
    _checkController.dispose();
    super.dispose();
  }

  void _close() {
    Navigator.of(context).pop();
    widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.9;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.bgBase,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewPadding.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Handle ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),

              // ── Animated checkmark ───────────────────────────────
              const SizedBox(height: 22),
              ScaleTransition(
                scale: _checkScale,
                child: FadeTransition(
                  opacity: _checkOpacity,
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF00C48C).withValues(alpha: 0.12),
                      border: Border.all(
                        color: const Color(0xFF00C48C).withValues(alpha: 0.3),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Color(0xFF00C48C),
                      size: 42,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Headline ─────────────────────────────────────────
              Text(
                'Payment Successful',
                style: TextStyle(
                  fontSize: 21.rf,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                widget.paymentType,
                style: TextStyle(
                  fontSize: 12.5.rf,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 26),

              // ── Receipt card ─────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _ReceiptCard(
                  amountPaid: _currency.format(widget.amountPaid),
                  reference: widget.reference,
                  dateTime: _dateTimeFormat.format(widget.completedAt),
                  paymentType: widget.paymentType,
                  description: widget.description,
                  periodDescription: widget.periodDescription,
                  billId: widget.billId,
                ),
              ),
              const SizedBox(height: 26),

              // ── Done button ───────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _DoneButton(onPressed: _close),
              ),
              const SizedBox(height: 10),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  'Your account will reflect this payment shortly.',
                  style: TextStyle(
                    fontSize: 11.rf,
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Receipt Card ───────────────────────────────────────────────────────────────

class _ReceiptCard extends StatelessWidget {
  final String amountPaid;
  final String reference;
  final String dateTime;
  final String paymentType;
  final String? description;
  final String? periodDescription;
  final String? billId;

  const _ReceiptCard({
    required this.amountPaid,
    required this.reference,
    required this.dateTime,
    required this.paymentType,
    this.description,
    this.periodDescription,
    this.billId,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // ── Amount hero (solid tint, no gradient/shadow)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 22),
            color: AppColors.tealLight,
            child: Column(
              children: [
                Text(
                  'AMOUNT PAID',
                  style: TextStyle(
                    fontSize: 10.5.rf,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    amountPaid,
                    style: TextStyle(
                      fontSize: 34.rf,
                      fontWeight: FontWeight.w900,
                      color: AppColors.teal,
                      letterSpacing: -1,
                    ),
                  ),
                ),
              ],
            ),
          ),

          _DashedDivider(color: AppColors.border),

          // ── Details
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _ReceiptRow(label: 'Payment Type', value: paymentType),
                if (description != null && description!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _ReceiptRow(label: 'Description', value: description!),
                ],
                if (periodDescription != null && periodDescription!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _ReceiptRow(label: 'Period', value: periodDescription!),
                ],
                const SizedBox(height: 12),
                _ReceiptRow(label: 'Date & Time', value: dateTime),
                const SizedBox(height: 12),
                _ReceiptRow(label: 'Channel', value: 'Paystack'),
                const SizedBox(height: 12),
                _ReceiptRow(
                  label: 'Reference',
                  value: reference.toUpperCase(),
                  trailing: IconButton(
                    icon: Icon(Icons.copy_rounded, size: 16, color: AppColors.textMuted),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: reference));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Reference copied to clipboard'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                if (billId != null) ...[
                  const SizedBox(height: 12),
                  _ReceiptRow(label: 'Bill ID', value: billId!),
                ],
                const SizedBox(height: 12),
                _ReceiptRow(
                  label: 'Status',
                  value: 'Successful',
                  valueStyle: TextStyle(
                    fontSize: 12.5.rf,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF00C48C),
                  ),
                  trailing: const Icon(Icons.verified_rounded, size: 16, color: Color(0xFF00C48C)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle? valueStyle;
  final Widget? trailing;

  const _ReceiptRow({
    required this.label,
    required this.value,
    this.valueStyle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5.rf,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: valueStyle ??
                TextStyle(
                  fontSize: 11.rf,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 6),
          trailing!,
        ],
      ],
    );
  }
}

class _DashedDivider extends StatelessWidget {
  final Color color;
  const _DashedDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, 1),
      painter: _DashedPainter(color: color),
    );
  }
}

class _DashedPainter extends CustomPainter {
  final Color color;
  _DashedPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    double x = 0;
    const dashWidth = 8.0;
    const gap = 5.0;

    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dashWidth, 0), paint);
      x += dashWidth + gap;
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) => old.color != color;
}

class _DoneButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _DoneButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return AppButton.solid(
      text: 'Done',
      height: 54,
      onPressed: onPressed,
    );
  }
}