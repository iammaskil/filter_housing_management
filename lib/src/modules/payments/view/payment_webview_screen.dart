import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

/// Hosts the Paystack authorization URL in a WebView and pops with:
///   • `true`  — payment completed successfully
///   • `false` — user cancelled or payment failed
///
/// URL-sniffing logic mirrors Paystack's standard redirect pattern:
///   Success : ?trxref=<ref>&reference=<ref>  (both params present)
///   Close   : https://standard.paystack.co/close  (user tapped ✕ on Paystack UI)
class PaymentWebViewScreen extends StatefulWidget {
  final String authorizationUrl;
  final String reference;
  final int amount;

  const PaymentWebViewScreen({
    super.key,
    required this.authorizationUrl,
    required this.reference,
    required this.amount,
  });

  @override
  State<PaymentWebViewScreen> createState() => _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends State<PaymentWebViewScreen> {
  late final WebViewController _controller;

  /// Tri-state: null = loading, false = loaded/error, true = complete
  bool _pageLoading = true;
  bool _didComplete = false; // guard: only pop once

  // ── Init ──────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: _onNavigate,
          onUrlChange: (c) => _onNavigate(c.url ?? ''),
          onPageFinished: (_) {
            if (mounted) setState(() => _pageLoading = false);
          },
          onWebResourceError: (_) {
            if (mounted) setState(() => _pageLoading = false);
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.authorizationUrl));
  }

  // ── URL detection ─────────────────────────────────────────────────────────

  void _onNavigate(String url) {
    if (_didComplete) return;

    final uri = Uri.tryParse(url);
    if (uri == null) return;

    final isSuccess = _isSuccessUrl(uri);
    final isCancel  = _isCancelUrl(uri);

    if (isSuccess) {
      _didComplete = true;
      // Small delay so user sees the page briefly before popping
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) Navigator.pop(context, true);
      });
    } else if (isCancel) {
      _didComplete = true;
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) Navigator.pop(context, false);
      });
    }
  }

  /// Paystack success redirect carries both `trxref` AND `reference` params.
  bool _isSuccessUrl(Uri uri) {
    final hasRef   = uri.queryParameters.containsKey('reference');
    final hasTrx   = uri.queryParameters.containsKey('trxref');
    final matchRef = uri.queryParameters['reference'] == widget.reference ||
                     uri.queryParameters['trxref']    == widget.reference;
    // Also cover custom callback URLs
    final pathSuccess = uri.path.contains('payment-success') ||
                        uri.path.contains('payment/success')  ||
                        uri.path.contains('callback');
    return (hasRef && hasTrx && matchRef) || pathSuccess;
  }

  /// Paystack close URL or custom cancel paths.
  bool _isCancelUrl(Uri uri) {
    return uri.host == 'standard.paystack.co' && uri.path == '/close' ||
           uri.path.contains('payment-cancel')  ||
           uri.path.contains('cancel_action');
  }

  // ── Back / cancel guard ───────────────────────────────────────────────────

  Future<bool> _onWillPop() async {
    if (_didComplete) return true;

    final leave = await showDialog<bool>(
      context: context,
      builder: (_) => _CancelDialog(amount: widget.amount),
    );

    if (leave == true) {
      _didComplete = true;
      Navigator.pop(context, false);
      return false; // WillPopScope already handled
    }
    return false;
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: AppColors.bgBase,
        appBar: _PaymentAppBar(
          amount: widget.amount,
          onClose: () => _onWillPop(),
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_pageLoading) const _LoadingOverlay(),
          ],
        ),
      ),
    );
  }
}

// ── AppBar ─────────────────────────────────────────────────────────────────────

class _PaymentAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int amount;
  final VoidCallback onClose;

  const _PaymentAppBar({required this.amount, required this.onClose});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final formatted = '₦${_formatAmount(amount)}';

    return Container(
      height: preferredSize.height + MediaQuery.of(context).padding.top,
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            // ── Lock badge ───────────────────────────────────
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.tealLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.lock_rounded, color: AppColors.teal, size: 20),
            ),
            const SizedBox(width: 12),

            // ── Labels ──────────────────────────────────────
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Secure Payment',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: AppColors.teal,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$formatted · Paystack',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Close ────────────────────────────────────────
            GestureDetector(
              onTap: onClose,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.bgBase,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatAmount(int n) {
    if (n >= 1000000) {
      return '${(n / 1000000).toStringAsFixed(n % 1000000 == 0 ? 0 : 1)}M';
    }
    if (n >= 1000) {
      final s = n.toString();
      // insert comma
      final buf = StringBuffer();
      for (int i = 0; i < s.length; i++) {
        if ((s.length - i) % 3 == 0 && i != 0) buf.write(',');
        buf.write(s[i]);
      }
      return buf.toString();
    }
    return n.toString();
  }
}

// ── Loading overlay ────────────────────────────────────────────────────────────

class _LoadingOverlay extends StatelessWidget {
  const _LoadingOverlay();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bgBase,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: CircularProgressIndicator(
                    color: AppColors.teal.withOpacity(0.15),
                    strokeWidth: 3,
                  ),
                ),
                SizedBox(
                  width: 64,
                  height: 64,
                  child: CircularProgressIndicator(
                    color: AppColors.teal,
                    strokeWidth: 3,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Icon(Icons.lock_outline_rounded,
                    color: AppColors.teal, size: 20),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Loading secure payment…',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Powered by Paystack',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Cancel confirmation dialog ─────────────────────────────────────────────────

class _CancelDialog extends StatelessWidget {
  final int amount;
  const _CancelDialog({required this.amount});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Icon ──────────────────────────────────────────
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.statusErrorLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.payment_rounded,
                color: AppColors.statusError,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),

            // ── Copy ──────────────────────────────────────────
            Text(
              'Cancel Payment?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your payment of ₦$amount has not been processed yet. Are you sure you want to leave?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),

            // ── Buttons ───────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      'Stay',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.statusError,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Leave',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}