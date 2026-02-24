import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// A widget that guards feature access based on payment status.
///
/// Wraps a child widget and either:
/// - Shows the child normally if access is allowed
/// - Shows the child with a read-only overlay if feature is read-only
/// - Shows an access-restricted message if feature is blocked
class FeatureAccessGuard extends ConsumerWidget {
  const FeatureAccessGuard({
    super.key,
    required this.feature,
    required this.child,
    this.showWarningBanner = true,
    this.restrictedMessage,
    this.gracePeriodMessage,
  });

  /// The feature being accessed
  final FeatureName feature;

  /// The child widget to display if access is allowed
  final Widget child;

  /// Whether to show a warning banner for grace period
  final bool showWarningBanner;

  /// Custom message to show when restricted
  final String? restrictedMessage;

  /// Custom message to show during grace period
  final String? gracePeriodMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusType = ref.watch(paymentStatusTypeProvider);
    final isRestricted = ref.watch(isPaymentRestrictedProvider);
    final isInGrace = ref.watch(isInGracePeriodProvider);
    final paymentStatus = ref.watch(myPaymentStatusProvider);

    // If payment status is not yet loaded, show loading state
    if (statusType == null) {
      return const Center(child: CircularProgressIndicator());
    }

    // Check if feature access is completely blocked
    if (!PaymentAccessControl.canAccessFeature(feature, statusType)) {
      return _buildRestrictedView(context, statusType);
    }

    // Check if feature is read-only
    final isReadOnly =
        PaymentAccessControl.isFeatureReadOnly(feature, statusType);

    // Build the main widget with optional overlays
    return Column(
      children: [
        // Warning banner for grace period
        if (showWarningBanner && isInGrace)
          _buildGracePeriodBanner(context, paymentStatus.value),

        // Warning banner for restricted status
        if (showWarningBanner && isRestricted) _buildRestrictedBanner(context),

        // Main content
        Expanded(
          child: Stack(
            children: [
              child,
              if (isReadOnly) _buildReadOnlyOverlay(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRestrictedView(BuildContext context, PaymentStatusType status) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_outline,
              size: 80,
              color: Colors.red.shade300,
            ),
            const SizedBox(height: 24),
            Text(
              'Feature Restricted',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade700,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              restrictedMessage ??
                  PaymentAccessControl.getStatusMessage(status),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.grey.shade700,
                  ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Column(
                children: [
                  const Icon(Icons.info_outline, color: Colors.orange),
                  const SizedBox(height: 8),
                  Text(
                    'Please complete your outstanding payments to regain access.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.orange.shade900,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        // Navigate to payments screen
                        context.push('/payments');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange.shade700,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Pay Now'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGracePeriodBanner(
      BuildContext context, ResidentPaymentStatus? status) {
    final daysRemaining = status?.graceEndDate != null
        ? status!.graceEndDate!.difference(DateTime.now()).inDays
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Colors.amber.shade100,
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.amber.shade800),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              gracePeriodMessage ??
                  'Your payment is overdue. ${daysRemaining != null ? '$daysRemaining days' : 'Limited time'} remaining before feature restrictions apply.',
              style: TextStyle(
                color: Colors.amber.shade900,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestrictedBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.red.shade100,
      child: Row(
        children: [
          Icon(Icons.block, color: Colors.red.shade800, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Features restricted due to payment.',
              style: TextStyle(
                color: Colors.red.shade900,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => context.push('/payments'),
            style: TextButton.styleFrom(
              backgroundColor: Colors.red.shade50,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Pay Now',
              style: TextStyle(
                color: Colors.red.shade800,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyOverlay(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: false,
        child: Container(
          color: Colors.black.withOpacity(0.05),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.visibility, size: 16, color: Colors.grey),
                  SizedBox(width: 8),
                  Text(
                    'View Only Mode',
                    style: TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A simple wrapper widget to show payment status inline.
class PaymentStatusBadge extends ConsumerWidget {
  const PaymentStatusBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusType = ref.watch(paymentStatusTypeProvider);

    if (statusType == null || statusType == PaymentStatusType.active) {
      return const SizedBox.shrink();
    }

    final isRestricted = statusType == PaymentStatusType.restricted;
    final color = isRestricted ? Colors.red : Colors.amber;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isRestricted ? Icons.warning : Icons.access_time,
            size: 16,
            color: color.shade700,
          ),
          const SizedBox(width: 6),
          Text(
            isRestricted ? 'Payment Overdue' : 'Grace Period',
            style: TextStyle(
              color: color.shade700,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
