import 'dart:math' as math;

import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/common/model/resident_billing_doc.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/live_countdown_badge.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

// ════════════════════════════════════════════════════════════════════════════
//  Tokens
// ════════════════════════════════════════════════════════════════════════════

const Color _ink = Color(0xFF0F172A);
const double _radius = 16;

// ════════════════════════════════════════════════════════════════════════════
//  FeatureAccessGuard
// ════════════════════════════════════════════════════════════════════════════

/// Guards a feature based on payment status.
///
/// - Active: child rendered untouched.
/// - Grace: child untouched + a slim, expandable notice pinned to the top.
/// - Restricted (and feature is read-only): child stays visible and
///   scrollable, taps are swallowed, and a bottom dock explains why. Tapping
///   locked content haptically nudges the dock instead of silently failing.
class FeatureAccessGuard extends ConsumerStatefulWidget {
  const FeatureAccessGuard({
    super.key,
    required this.feature,
    required this.child,
    this.showWarningBanner = true,
    this.bannerAtTop = false,
    this.restrictedMessage,
    this.gracePeriodMessage,
    required this.isMember,
  });

  final FeatureName feature;
  final Widget child;
  final bool showWarningBanner;
  final bool bannerAtTop;

  /// Overrides the detail line in the restricted dock.
  final String? restrictedMessage;

  /// Overrides the detail line in the grace notice.
  final String? gracePeriodMessage;

  /// Whether the current user is a member (not the principal/payer).
  final bool isMember;

  @override
  ConsumerState<FeatureAccessGuard> createState() => _FeatureAccessGuardState();
}

class _FeatureAccessGuardState extends ConsumerState<FeatureAccessGuard> {
  final _dockKey = GlobalKey<_RestrictedDockState>();

  @override
  Widget build(BuildContext context) {
    final statusType = ref.watch(paymentStatusTypeProvider);
    final isRestricted = ref.watch(isPaymentRestrictedProvider);
    final isInGrace = ref.watch(isInGracePeriodProvider);
    final closestGraceEndDate = ref.watch(closestGraceEndDateProvider);
    final isAutomated =
        ref.watch(estateProvider).estate.valueOrNull?.isAutomatedPayments ??
            true;
    final liveUser = ref.watch(unitUserStreamProvider).value ??
        ref.watch(userProvider).user.value;
    final isRestrictedByPrincipal =
        liveUser?.isRestrictedByPrincipal ?? false;

    // Status not loaded yet: show content, block interaction.
    if (statusType == null) {
      return IgnorePointer(child: widget.child);
    }

    final isReadOnly =
        PaymentAccessControl.isFeatureReadOnly(widget.feature, statusType);
    final isSuspended = statusType == PaymentStatusType.suspended;
    final canPay = isAutomated && !widget.isMember && !isSuspended;
    void goPay() => context.push('/payments');

    final showTopGrace =
        widget.showWarningBanner && isInGrace && widget.bannerAtTop;
    final showBottomGrace =
        widget.showWarningBanner && isInGrace && !widget.bannerAtTop;

    Widget content = widget.child;
    if (showTopGrace) {
      content = Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: _GraceNotice(
                title: PaymentAccessControl.getGraceTitle(
                    isAutomated, widget.isMember, _daysLeft(closestGraceEndDate)),
                detail: widget.gracePeriodMessage ??
                    PaymentAccessControl.getGraceDetail(
                        isAutomated, widget.isMember),
                countdownTo: _showCountdown(isAutomated, closestGraceEndDate)
                    ? closestGraceEndDate
                    : null,
                onPay: canPay ? goPay : null,
              ),
            ),
          ),
          Expanded(child: widget.child),
        ],
      );
    }

    return SizedBox.expand(
      child: Stack(
        children: [
          content,

          // Blocks all touches (taps, swipes, scrolls) and nudges the dock.
          if (isReadOnly)
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (_) {
                  HapticFeedback.heavyImpact();
                  _dockKey.currentState?.nudge();
                },
                child: const AbsorbPointer(),
              ),
            ),

          if (showBottomGrace)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: _GraceNotice(
                    title: PaymentAccessControl.getGraceTitle(isAutomated,
                        widget.isMember, _daysLeft(closestGraceEndDate)),
                    detail: widget.gracePeriodMessage ??
                        PaymentAccessControl.getGraceDetail(
                            isAutomated, widget.isMember),
                    countdownTo: _showCountdown(isAutomated, closestGraceEndDate)
                        ? closestGraceEndDate
                        : null,
                    onPay: canPay ? goPay : null,
                  ),
                ),
              ),
            ),

        if (widget.showWarningBanner && isRestricted && isReadOnly)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: _RestrictedDock(
                  key: _dockKey,
                  isSuspended: isSuspended,
                  title: PaymentAccessControl.getRestrictedTitle(
                    isAutomated,
                    widget.isMember,
                    isRestrictedByPrincipal: isRestrictedByPrincipal,
                    status: statusType,
                  ),
                  detail: widget.restrictedMessage ??
                      PaymentAccessControl.getRestrictedDetail(
                        isAutomated,
                        widget.isMember,
                        isRestrictedByPrincipal: isRestrictedByPrincipal,
                        status: statusType,
                      ),
                  onPay: canPay ? goPay : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  int? _daysLeft(DateTime? end) => end?.difference(DateTime.now()).inDays;

  bool _showCountdown(bool isAutomated, DateTime? end) =>
      isAutomated && end != null && _daysLeft(end) == 0;
}

// ════════════════════════════════════════════════════════════════════════════
//  Grace notice — slim strip, tap to expand
// ════════════════════════════════════════════════════════════════════════════

class _GraceNotice extends StatefulWidget {
  const _GraceNotice({
    required this.title,
    required this.detail,
    this.countdownTo,
    this.onPay,
  });

  final String title;
  final String detail;
  final DateTime? countdownTo;
  final VoidCallback? onPay;

  @override
  State<_GraceNotice> createState() => _GraceNoticeState();
}

class _GraceNoticeState extends State<_GraceNotice> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.subtleShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(_radius),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _open = !_open);
          },
          child: AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      _PulseDot(color: AppColors.amber),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleRegular.copyWith(color: _ink, letterSpacing: -0.1),
                        ),
                      ),
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
                        duration: const Duration(milliseconds: 220),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  if (_open) ...[
                    Padding(
                      padding: const EdgeInsets.only(left: 26, right: 4, top: 6),
                      child: Text(
                        widget.detail,
                        style: AppTextStyles.subtitleRegular.copyWith(height: 1.4),
                      ),
                    ),
                    if (widget.countdownTo != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 26, top: 10),
                        child: LiveCountdownBadge(
                          targetDate: widget.countdownTo!,
                          badgeColor: AppColors.amber,
                          backgroundColor: AppColors.amberLight,
                          prefix: 'Restriction in ',
                          isCompact: true,
                        ),
                      ),
                    if (widget.onPay != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 26, right: 4, top: 12),
                        child: _PrimaryButton(label: 'Pay now', onTap: widget.onPay!),
                      ),
                  ],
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
//  Restricted dock — bottom-anchored, shakes when locked content is tapped
// ════════════════════════════════════════════════════════════════════════════

class _RestrictedDock extends StatefulWidget {
  const _RestrictedDock({
    super.key,
    required this.title,
    required this.detail,
    this.isSuspended = false,
    this.onPay,
  });

  final String title;
  final String detail;
  final bool isSuspended;
  final VoidCallback? onPay;

  @override
  State<_RestrictedDock> createState() => _RestrictedDockState();
}

class _RestrictedDockState extends State<_RestrictedDock>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  )..forward();

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  void nudge() => _shake.forward(from: 0);

  @override
  void dispose() {
    _enter.dispose();
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_enter, _shake]),
      child: _card(),
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_enter.value);
        final dx = math.sin(_shake.value * math.pi * 6) * 7 * (1 - _shake.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(dx, (1 - t) * 24),
            child: child,
          ),
        );
      },
    );
  }

  Widget _card() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: widget.isSuspended
                      ? Colors.orange.shade50
                      : AppColors.statusErrorLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  widget.isSuspended
                      ? Icons.hourglass_top_rounded
                      : Icons.lock_outline_rounded,
                  size: 20,
                  color: widget.isSuspended
                      ? Colors.orange.shade700
                      : AppColors.statusError,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: AppTextStyles.titleRegular.copyWith(color: _ink, letterSpacing: -0.2),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.detail,
                      style: AppTextStyles.subtitleRegular.copyWith(height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (widget.onPay != null) ...[
            const SizedBox(height: 12),
            _PrimaryButton(label: 'Pay overdue bills', onTap: widget.onPay!),
          ],
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  Shared bits
// ════════════════════════════════════════════════════════════════════════════

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _ink,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          width: double.infinity,
          height: 44,
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTextStyles.titleRegular.copyWith(color: Colors.white, letterSpacing: -0.1),
          ),
        ),
      ),
    );
  }
}

/// Solid dot with a slow expanding halo. The only ambient motion in the guard.
class _PulseDot extends StatefulWidget {
  const _PulseDot({required this.color});

  final Color color;

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return SizedBox(
      width: 16,
      height: 16,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (!reduce)
            AnimatedBuilder(
              animation: _c,
              builder: (_, __) => Container(
                width: 8 + 8 * _c.value,
                height: 8 + 8 * _c.value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: 0.35 * (1 - _c.value)),
                ),
              ),
            ),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  PaymentStatusBadge
// ════════════════════════════════════════════════════════════════════════════

/// Compact inline status chip. Hidden when payments are active.
class PaymentStatusBadge extends ConsumerWidget {
  const PaymentStatusBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusType = ref.watch(paymentStatusTypeProvider);
    final isAutomated =
        ref.watch(estateProvider).estate.valueOrNull?.isAutomatedPayments ??
            true;

    if (statusType == null || statusType == PaymentStatusType.active) {
      return const SizedBox.shrink();
    }

    final isRestricted = statusType == PaymentStatusType.restricted;
    final accent = isRestricted ? AppColors.statusError : AppColors.amber;
    final tint = isRestricted ? AppColors.statusErrorLight : AppColors.amberLight;

    return Container(
      padding: const EdgeInsets.fromLTRB(9, 5, 11, 5),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
          ),
          const SizedBox(width: 6),
          Text(
            isRestricted
                ? (isAutomated ? 'Payment overdue' : 'Restricted')
                : 'Grace period',
            style: AppTextStyles.subtitleRegular.copyWith(color: _ink, letterSpacing: -0.1),
          ),
        ],
      ),
    );
  }
}