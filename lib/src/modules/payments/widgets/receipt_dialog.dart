import 'package:filter_housing_management_app/src/common/model/payment_transaction.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// ── Design Tokens ──────────────────────────────────────────────────────────────

class _DS {
  static const bgBase        = Color(0xFFF7F8FC);
  static const surface       = Colors.white;
  static const teal          = Color(0xFF2FB9B1);
  static const tealDark      = Color(0xFF26A69A);
  static const navy          = Color(0xFF0D1B2A);
  static const textPrimary   = Color(0xFF0D1B2A);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted     = Color(0xFFADB8C7);
  static const border        = Color(0xFFE8EDF4);
  static const statusSuccess = Color(0xFF059669);
  static const statusPending = Color(0xFFF59E0B);
  static const statusFailed  = Color(0xFFDC2626);
}

// ── Dialog ─────────────────────────────────────────────────────────────────────

class ReceiptDialog extends StatelessWidget {
  final PaymentTransaction transaction;

  const ReceiptDialog({super.key, required this.transaction});

  static Future<void> show(BuildContext context, PaymentTransaction transaction) {
    return showDialog(
      context: context,
      builder: (_) => ReceiptDialog(transaction: transaction),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat     = DateFormat('MMM d, yyyy  h:mm a');

    final statusColor = _statusColor(transaction.status);
    final statusLabel = transaction.status.name.toUpperCase();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Container(
        decoration: BoxDecoration(
          color: _DS.surface,
          borderRadius: BorderRadius.circular(20),

        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Header ────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_DS.teal, _DS.tealDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                children: [
                  // Watermark icon
                  Positioned(
                    right: -12, bottom: -12,
                    child: Icon(Icons.receipt_long_rounded, size: 80, color: Colors.white.withOpacity(0.07)),
                  ),
                  Column(
                    children: [
                      Container(
                        width: 52, height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withOpacity(0.3)),
                        ),
                        child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 26),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Payment Receipt',
                        style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 1.5),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        currencyFormat.format(transaction.amount),
                        style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Receipt rows ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Column(
                children: [
                  _ReceiptRow(label: 'Type',        value: _typeLabel(transaction.type)),
                  _ReceiptRow(label: 'Description', value: transaction.description.isNotEmpty
                      ? transaction.description : transaction.type.name),
                  if (transaction.billId != null) _ReceiptRow(label: 'Bill ID', value: transaction.billId!, mono: true),
                  _ReceiptRow(label: 'Period',      value: transaction.periodDescription.isNotEmpty
                      ? transaction.periodDescription : 'One-Time'),
                  _ReceiptRow(label: 'Date',        value: dateFormat.format(transaction.paymentDate)),
                  _ReceiptRow(label: 'Channel',     value: transaction.paymentMethod),
                  _ReceiptRow(label: 'Reference',   value: transaction.reference, mono: true),
                  _ReceiptRow(
                    label: 'Status',
                    value: statusLabel,
                    valueColor: statusColor,
                    isLast: true,
                    pill: true,
                    pillColor: statusColor,
                  ),
                ],
              ),
            ),

            // ── Close button ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: _DS.bgBase,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _DS.border),
                  ),
                  child: const Center(
                    child: Text(
                      'Close',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _DS.textSecondary),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(PaymentTransactionStatus status) {
    switch (status) {
      case PaymentTransactionStatus.success: return _DS.statusSuccess;
      case PaymentTransactionStatus.pending: return _DS.statusPending;
      case PaymentTransactionStatus.failed:  return _DS.statusFailed;
    }
  }

  String _typeLabel(PaymentTransactionType type) {
    switch (type) {
      case PaymentTransactionType.dues:        return 'Estate Dues';
      case PaymentTransactionType.rent:        return 'Rent';
      case PaymentTransactionType.oneTimeBill: return 'Optional Bill';
      case PaymentTransactionType.other:       return 'Payment';
    }
  }
}

// ── Receipt Row ────────────────────────────────────────────────────────────────

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool mono;
  final bool isLast;
  final bool pill;
  final Color? pillColor;

  const _ReceiptRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.mono = false,
    this.isLast = false,
    this.pill = false,
    this.pillColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 13, color: _DS.textMuted, fontWeight: FontWeight.w500)),
              const SizedBox(width: 16),
              Expanded(
                child: pill
                    ? Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: (pillColor ?? _DS.teal).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: (pillColor ?? _DS.teal).withOpacity(0.25)),
                          ),
                          child: Text(
                            value,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: pillColor ?? _DS.teal, letterSpacing: 0.5),
                          ),
                        ),
                      )
                    : Text(
                        value,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: valueColor ?? _DS.textPrimary,
                          fontFamily: mono ? 'monospace' : null,
                        ),
                      ),
              ),
            ],
          ),
        ),
        if (!isLast) Divider(height: 1, thickness: 1, color: _DS.border),
      ],
    );
  }
}