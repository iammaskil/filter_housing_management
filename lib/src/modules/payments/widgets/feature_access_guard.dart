import 'package:filter_housing_management_app/src/modules/payments/widgets/live_countdown_badge.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';

// ════════════════════════════════════════════════════════════════════════════
//  FeatureAccessGuard
// ════════════════════════════════════════════════════════════════════════════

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
    required this.isMember,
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

  /// Whether the current user is a member (not a sub-tenant)
  final bool isMember;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusType = ref.watch(paymentStatusTypeProvider);
    final isRestricted = ref.watch(isPaymentRestrictedProvider);
    final isInGrace = ref.watch(isInGracePeriodProvider);
    final paymentStatus = ref.watch(myPaymentStatusProvider);
    final closestGraceEndDate = ref.watch(closestGraceEndDateProvider);
    final estateState = ref.watch(estateProvider);
    final isAutomatedPayments = estateState.estate.valueOrNull?.isAutomatedPayments ?? true;

    // If payment status is not yet loaded, show loading state
    if (statusType == null) {
      return Center(
        child: SizedBox(
          width: 6.w,
          height: 6.w,
          child: CircularProgressIndicator(
              color: AppColors.teal, strokeWidth: 2.5),
        ),
      );
    }

    // Check if feature access is completely blocked
    if (!PaymentAccessControl.canAccessFeature(feature, statusType)) {
      return _buildRestrictedView(context, statusType, isAutomatedPayments);
    }

    // Check if feature is read-only
    final isReadOnly =
        PaymentAccessControl.isFeatureReadOnly(feature, statusType);

    // Build the main widget with optional overlays
    return Column(
      children: [
        // Warning banner for grace period
        if (showWarningBanner && isInGrace)
          _buildGracePeriodBanner(context, paymentStatus.value, closestGraceEndDate, isAutomatedPayments),

        // Warning banner for restricted status
        if (showWarningBanner && isRestricted) _buildRestrictedBanner(context, isAutomatedPayments),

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

  // ── Full restricted view ──────────────────────────────────────────────────

  Widget _buildRestrictedView(BuildContext context, PaymentStatusType status, bool isAutomatedPayments) {
    return Container(
      color: AppColors.bgBase,
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Lock icon bubble
              Container(
                width: 22.w,
                height: 22.w,
                decoration: BoxDecoration(
                  color: AppColors.statusErrorLight,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.statusError.withOpacity(0.18), width: 2),
                ),
                child: Icon(Icons.lock_outline_rounded,
                    size: 10.w, color: AppColors.statusError),
              ),
              SizedBox(height: 2.5.h),

              Text(
                'Feature Restricted',
                style: TextStyle(
                  fontSize: 17.rf,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 1.h),
              Text(
                restrictedMessage ??
                    PaymentAccessControl.getStatusMessage(status, isAutomatedPayments: isAutomatedPayments),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5.rf,
                  color: AppColors.textSecondary,
                  height: 1.55,
                ),
              ),
              SizedBox(height: 3.h),

              // Info card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(4.w),
                decoration: BoxDecoration(
                  color: AppColors.amberLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.amber.withOpacity(0.32)),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Column(
                  children: [
                    Container(
                      width: 10.w,
                      height: 10.w,
                      decoration: BoxDecoration(
                        color: AppColors.amber.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.info_outline_rounded,
                          size: 4.8.w, color: AppColors.amber),
                    ),
                    SizedBox(height: 1.2.h),
                    Text(
                      isAutomatedPayments
                          ? (isMember
                              ? 'Please ask the principal member to complete their outstanding payments to regain access.'
                              : 'Please complete your outstanding payments to regain access.')
                          : 'Please contact the estate management to resolve your restricted access.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.rf,
                        color: Color(0xFF92400E),
                        fontWeight: FontWeight.w500,
                        height: 1.5,
                      ),
                    ),
                    SizedBox(height: 2.h),

                    // Pay Now CTA — matches system 6.5.h teal-gradient button pattern,
                    // amber-coloured here to reinforce the payment urgency.
                    if (!isMember && isAutomatedPayments)
                      GestureDetector(
                        onTap: () => context.push('/payments'),
                        child: Container(
                          width: double.infinity,
                          height: 6.5.h,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: BorderRadius.circular(13),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.amber.withOpacity(0.35),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              'Pay Now',
                              style: TextStyle(
                                fontSize: 15.rf,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Grace period banner ───────────────────────────────────────────────────

  Widget _buildGracePeriodBanner(
      BuildContext context, ResidentPaymentStatus? status, DateTime? closestGraceEndDate, bool isAutomatedPayments) {
    final daysRemaining = closestGraceEndDate != null
        ? closestGraceEndDate.difference(DateTime.now()).inDays
        : null;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(4.w, 1.h, 4.w, 0),
      padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.5.h),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(1.5.w),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.warning_amber_rounded, color: const Color(0xFFD97706), size: 5.w),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isAutomatedPayments
                      ? (!isMember
                          ? 'Payment Overdue. '
                            '${daysRemaining != null && daysRemaining > 0 ? '$daysRemaining days left' : 'Impending'} '
                            'before features are locked.'
                          : 'Overdue payment. Remind the principal member to pay.')
                      : 'Access pending restriction. Contact the estate manager.',
                  style: TextStyle(
                    fontSize: 12.5.rf,
                    color: const Color(0xFF92400E),
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                if (daysRemaining == 0 && closestGraceEndDate != null && isAutomatedPayments) ...[
                  SizedBox(height: 0.8.h),
                  LiveCountdownBadge(
                    targetDate: closestGraceEndDate,
                    badgeColor: const Color(0xFFD97706),
                    backgroundColor: const Color(0xFFF59E0B).withOpacity(0.1),
                    prefix: 'Restriction in ',
                    isCompact: true,
                  ),
                ],
              ],
            ),
          ),
          if (!isMember && isAutomatedPayments) ...[
            SizedBox(width: 2.w),
            GestureDetector(
              onTap: () => context.push('/payments'),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.h),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF59E0B).withOpacity(0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  'Pay Now',
                  style: TextStyle(
                    fontSize: 11.5.rf,
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Restricted banner ─────────────────────────────────────────────────────

  Widget _buildRestrictedBanner(BuildContext context, bool isAutomatedPayments) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(4.w, 1.h, 4.w, 0),
      padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.5.h),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFEF2F2), Color(0xFFFEE2E2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFECACA), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEF4444).withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(1.5.w),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.lock_outline_rounded, color: const Color(0xFFDC2626), size: 4.5.w),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Text(
              isAutomatedPayments
                  ? (!isMember
                      ? 'Feature restricted due to overdue payments.'
                      : 'Feature restricted. Ask principal member to pay.')
                  : 'Feature restricted. Contact estate manager.',
              style: TextStyle(
                fontSize: 12.rf,
                color: const Color(0xFF991B1B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (isAutomatedPayments && !isMember) ...[
            SizedBox(width: 2.w),
            GestureDetector(
              onTap: () => context.push('/payments'),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.8.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Pay Now',
                  style: TextStyle(
                    fontSize: 12.rf,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Read-only overlay ─────────────────────────────────────────────────────

  Widget _buildReadOnlyOverlay(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: false,
        child: Container(
          color: Colors.black.withValues(alpha: 0.5),
          // Pill floats at the top — less intrusive than dead-centre.
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              margin: EdgeInsets.only(top: 2.h),
              padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 0.9.h),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.subtleShadow,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.visibility_outlined,
                      size: 3.5.w, color: AppColors.textMuted),
                  SizedBox(width: 1.5.w),
                  Text(
                    'View Only Mode',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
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

// ════════════════════════════════════════════════════════════════════════════
//  PaymentStatusBadge
// ════════════════════════════════════════════════════════════════════════════

/// A simple wrapper widget to show payment status inline.
class PaymentStatusBadge extends ConsumerWidget {
  const PaymentStatusBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusType = ref.watch(paymentStatusTypeProvider);
    final estateState = ref.watch(estateProvider);
    final isAutomatedPayments = estateState.estate.valueOrNull?.isAutomatedPayments ?? true;

    if (statusType == null || statusType == PaymentStatusType.active) {
      return const SizedBox.shrink();
    }

    final isRestricted = statusType == PaymentStatusType.restricted;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.7.h),
      decoration: BoxDecoration(
        color: isRestricted ? AppColors.statusErrorLight : AppColors.amberLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isRestricted
              ? AppColors.statusError.withOpacity(0.28)
              : AppColors.amber.withOpacity(0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isRestricted ? Icons.warning_rounded : Icons.access_time_rounded,
            size: 3.5.w,
            color: isRestricted ? AppColors.statusError : AppColors.amber,
          ),
          SizedBox(width: 1.5.w),
          Text(
            isRestricted ? (isAutomatedPayments ? 'Payment Overdue' : 'Restricted') : 'Grace Period',
            style: TextStyle(
              fontSize: 9.5.sp,
              fontWeight: FontWeight.w700,
              color: isRestricted ? AppColors.statusError : AppColors.amber,
            ),
          ),
        ],
      ),
    );
  }
}
