import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/access_card_request.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/controller/access_cards_controller.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/state/access_cards_state.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';

import 'access_card_visual.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class CardDetailScreen extends ConsumerWidget {
  final String targetId;
  final String targetName;
  final String targetType;
  final String? imageUrl;
  final String? requestId;
  final bool isNewRequest;

  const CardDetailScreen({
    super.key,
    required this.targetId,
    required this.targetName,
    required this.targetType,
    this.imageUrl,
    this.requestId,
    this.isNewRequest = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allRequestsAsync = ref.watch(cardRequestsProvider);
    final pendingMemberRequestsAsync = ref.watch(memberPendingRequestsProvider);
    final myCurrentRequestsAsync = ref.watch(myCardRequestStatusProvider);
    final myCurrentUserId = ref.watch(userProvider).user.value?.uid;
    final isPrincipalViewing =
        ref.watch(userProvider).user.value?.isPrincipal ?? false;

    AccessCardRequest? request;

    if (isNewRequest) {
      request = null;
    } else if (requestId != null) {
      final allMyRequests = allRequestsAsync.value ?? [];
      final allPending = pendingMemberRequestsAsync.value ?? [];
      final myPersonalRequests = myCurrentRequestsAsync.value ?? [];
      final combined = [...allMyRequests, ...allPending, ...myPersonalRequests];
      try {
        request = combined.firstWhere((r) => r.id == requestId);
      } catch (_) {
        request = null;
      }
    } else {
      final defaultCard = ref.watch(cardRequestForTargetProvider(targetId));
      if (defaultCard != null) {
        request = defaultCard;
      } else if (!isPrincipalViewing && targetId == myCurrentUserId) {
        final myPersonalRequests = myCurrentRequestsAsync.value ?? [];
        if (myPersonalRequests.isNotEmpty) {
          final priority = {
            CardRequestStatus.issued: 4,
            CardRequestStatus.paid: 3,
            CardRequestStatus.pendingPayment: 2,
            CardRequestStatus.pendingApproval: 1
          };
          myPersonalRequests.sort((a, b) =>
              (priority[b.status] ?? 0).compareTo(priority[a.status] ?? 0));
          request = myPersonalRequests.first;
        }
      }
    }

    final isIssued = request?.status == CardRequestStatus.issued;
    final isPendingPayment =
        request?.status == CardRequestStatus.pendingPayment;
    final isPaid = request?.status == CardRequestStatus.paid;
    final isPendingApproval =
        request?.status == CardRequestStatus.pendingApproval;
    final isBlacklisted = request?.isBlacklisted ?? false;
    final isBlocked =
        isBlacklisted || (isIssued && !(request?.isActive ?? true));
    final primaryBlockReason = request?.primaryBlockReason;

    final controller = ref.watch(accessCardsControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
          title: 'CARD DETAILS', subtitle: 'Access Card Management'),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Info Banner ───────────────────────────────
              ScreenNote(
                icon: Icons.nfc_outlined,
                iconColor: AppColors.primary,
                backgroundColor: AppColors.primaryLight,
                text:
                    'View and manage access card details. Track the status of your card request and payment information.',
              ),
              SizedBox(height: 2.5.h),

              // ── Card Visual ───────────────────────────────
              Hero(
                tag: 'card_visual_${request?.id ?? targetId}',
                child: AccessCardVisual(
                  request: request,
                  targetName: targetName,
                  targetType: targetType,
                  imageUrl: imageUrl,
                  isBlocked: isBlocked,
                ),
              ),
              SizedBox(height: 3.h),

              // ── Status Panel ──────────────────────────────
              _StatusPanel(
                  request: request,
                  isBlocked: isBlocked,
                  isBlacklisted: isBlacklisted),
              SizedBox(height: 3.h),

              // ── Action Area ───────────────────────────────
              _buildActionArea(
                context,
                ref,
                controller,
                request,
                isIssued,
                isPendingPayment,
                isPaid,
                isPendingApproval,
                isBlocked,
                isBlacklisted,
                primaryBlockReason,
                isPrincipalViewing,
                myCurrentUserId,
              ),

              SizedBox(height: 5.h),
            ],
          ),
        ),
      ),
    );
  }

  // ── Action Area ─────────────────────────────────────────────────────────────

  Widget _buildActionArea(
    BuildContext context,
    WidgetRef ref,
    AccessCardsController controller,
    AccessCardRequest? request,
    bool isIssued,
    bool isPendingPayment,
    bool isPaid,
    bool isPendingApproval,
    bool isBlocked,
    bool isBlacklisted,
    String? primaryBlockReason,
    bool isPrincipalViewing,
    String? currentUserId,
  ) {
    // 1. No card → Request
    if (request == null || request.status == CardRequestStatus.rejected) {
      final isSelf = currentUserId == targetId;
      return _PrimaryButton(
        color: AppColors.primary,
        label: 'Request This Card',
        icon: Icons.add_card_rounded,
        isLoading: controller.isLoading,
        onPressed: () => _showRequestDialog(context, ref, controller, isSelf),
      );
    }

    // 2. Pending Approval — principal reviewing member
    if (isPendingApproval && isPrincipalViewing && targetType == 'member') {
      return Row(
        children: [
          Expanded(
            child: _OutlineButton(
              label: 'Reject',
              color: AppColors.statusBlocked,
              borderColor: const Color(0xFFFCA5A5),
              isLoading: controller.isLoading,
              onPressed: () =>
                  _confirmReject(context, ref, controller, request.id),
            ),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: _PrimaryButton(
              label: 'Approve',
              icon: Icons.check_rounded,
              color: AppColors.statusActive,
              isLoading: controller.isLoading,
              onPressed: () =>
                  _confirmApprove(context, ref, controller, request.id),
            ),
          ),
        ],
      );
    }

    // 3. Pending Payment — principal pays
    if (isPendingPayment && isPrincipalViewing) {
      return _PaymentCard(
        isLoading: controller.isLoading,
        onPay: () => _confirmPayment(context, ref, controller, request.id),
      );
    }

    // 4. Paid / awaiting issue
    if (isPaid || (isPendingPayment && !isPrincipalViewing)) {
      return _InfoBox(
        icon: Icons.hourglass_top_rounded,
        color: AppColors.statusProcessing,
        message:
            'Your card request is being processed. You will be notified when it is ready for collection.',
      );
    }

    // 5. Issued card actions
    if (isIssued) {
      final isPrincipalRestricted =
          primaryBlockReason == 'principal_blacklist' ||
              primaryBlockReason == 'member_restriction';
      final isSystemBlocked = primaryBlockReason == 'no_longer_in_unit';
      final canToggleBlock = isPrincipalViewing ||
          (!isPrincipalViewing &&
              !isPrincipalRestricted &&
              !isSystemBlocked &&
              !isBlacklisted);

      String blockLabel = isBlocked ? 'Card is blocked' : 'Card is active';
      if (isBlacklisted)
        blockLabel = 'Card is permanently blacklisted';
      else if (!isPrincipalViewing &&
          isBlocked &&
          primaryBlockReason == 'no_longer_in_unit')
        blockLabel = 'Not allowed — not in unit';
      else if (!isPrincipalViewing &&
          isBlocked &&
          primaryBlockReason == 'principal_blacklist')
        blockLabel = 'Not allowed — blocked by principal';
      else if (!isPrincipalViewing &&
          isBlocked &&
          primaryBlockReason == 'member_restriction')
        blockLabel = 'Not allowed — restricted by principal';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Toggle Row
          _ToggleCard(
            label: 'Card Access',
            sublabel: blockLabel,
            value: !isBlocked,
            canToggle: canToggleBlock && !isBlacklisted,
            onChanged: (value) => controller.toggleCardBlock(
              requestId: request.id,
              block: !value,
              role: isPrincipalViewing ? 'principal' : 'member',
            ),
          ),

          if (isPrincipalViewing && !isBlacklisted) ...[
            SizedBox(height: 2.h),
            _DangerButton(
              label: 'Blacklist Card Permanently',
              icon: Icons.block_flipped,
              backgroundColor: const Color(0xFF1E293B),
              foregroundColor: Colors.white,
              isLoading: controller.isLoading,
              onPressed: () =>
                  _confirmBlacklistCard(context, ref, controller, request.id),
            ),
          ],

          if (isPrincipalViewing) ...[
            SizedBox(height: 1.5.h),
            _DangerButton(
              label: 'Delete Request & Data',
              icon: Icons.delete_outline_rounded,
              backgroundColor: const Color(0xFFFEF2F2),
              foregroundColor: AppColors.statusBlocked,
              isLoading: controller.isLoading,
              onPressed: () =>
                  _confirmDeleteCard(context, ref, controller, request.id),
            ),
          ],

          if (isBlocked &&
              (!isPrincipalViewing || targetType == 'principal')) ...[
            SizedBox(height: 2.h),
            _PrimaryButton(
              label: 'Request Replacement Card',
              color: AppColors.primary,
              icon: Icons.refresh_rounded,
              isLoading: controller.isLoading,
              onPressed: () => _showRequestDialog(
                  context, ref, controller, currentUserId == targetId),
            ),
          ],
        ],
      );
    }

    return const SizedBox.shrink();
  }

  // ── Dialogs ──────────────────────────────────────────────────────────────────

  void _showRequestDialog(BuildContext context, WidgetRef ref,
      AccessCardsController controller, bool isSelf) {
    _showStyledDialog(
      context: context,
      title: 'Request Access Card',
      message: isSelf && targetType == 'member'
          ? 'Your principal will be notified to approve this request.'
          : 'A card fee of ₦5,000 will be generated.',
      confirmLabel: 'Confirm',
      confirmColor: AppColors.primary,
      onConfirm: () async {
        if (targetType == 'principal') {
          await controller.requestMyCard();
        } else if (isSelf && targetType == 'member') {
          await controller.memberRequestCard();
        } else {
          await controller.requestAccessCard(
              targetId: targetId,
              targetName: targetName,
              targetType: targetType);
        }
      },
    );
  }

  void _confirmApprove(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    _showStyledDialog(
      context: context,
      title: 'Approve Request',
      message:
          'Approve card for $targetName? A fee of ₦5,000 will be generated.',
      confirmLabel: 'Approve',
      confirmColor: AppColors.statusActive,
      onConfirm: () => controller.approveCardRequest(requestId),
    );
  }

  void _confirmReject(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    _showStyledDialog(
      context: context,
      title: 'Reject Request',
      message: 'Delete this request from $targetName?',
      confirmLabel: 'Reject',
      confirmColor: AppColors.statusBlocked,
      onConfirm: () {
        controller.rejectCardRequest(requestId);
        context.pop();
      },
    );
  }

  void _confirmPayment(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    _showStyledDialog(
      context: context,
      title: 'Confirm Payment',
      message: 'Pay ₦5,000 processing fee for this card?',
      confirmLabel: 'Pay Now',
      confirmColor: AppColors.primary,
      onConfirm: () async => await controller.payForCard(requestId),
    );
  }

  void _confirmDeleteCard(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    _showStyledDialog(
      context: context,
      title: 'Delete Request',
      message:
          'Completely remove this card request and its data? This action cannot be undone.',
      confirmLabel: 'Delete',
      confirmColor: AppColors.statusBlocked,
      onConfirm: () async {
        await controller.deleteCardRequest(requestId);
        if (context.mounted) context.pop();
      },
    );
  }

  void _confirmBlacklistCard(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    _showStyledDialog(
      context: context,
      title: 'Blacklist Card',
      message:
          'Permanently blacklist this card? It cannot be unblocked and a new one must be requested if needed.',
      confirmLabel: 'Blacklist',
      confirmColor: const Color(0xFF1E293B),
      onConfirm: () async => await controller.blacklistCard(requestId),
    );
  }

  void _showStyledDialog({
    required BuildContext context,
    required String title,
    required String message,
    required String confirmLabel,
    required Color confirmColor,
    required VoidCallback onConfirm,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: EdgeInsets.all(5.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.sp,
                      color: AppColors.textPrimary)),
              SizedBox(height: 1.5.h),
              Text(message,
                  style: TextStyle(
                      fontSize: 11.sp, color: AppColors.textSecondary, height: 1.5)),
              SizedBox(height: 3.h),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Container(
                        height: 5.5.h,
                        decoration: BoxDecoration(
                          color: AppColors.bgBase,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Center(
                          child: Text('Cancel',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11.sp,
                                  color: AppColors.textSecondary)),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 3.w),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.pop(ctx);
                        onConfirm();
                      },
                      child: Container(
                        height: 5.5.h,
                        decoration: BoxDecoration(
                          color: confirmColor,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                                color: confirmColor.withOpacity(0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 4))
                          ],
                        ),
                        child: Center(
                          child: Text(confirmLabel,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.sp,
                                  color: Colors.white)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  String _getStatusText(String? status, bool isBlocked, bool isBlacklisted) {
    if (status == null) return 'No Card Requested';
    if (isBlacklisted) return 'Blacklisted';
    if (isBlocked) return 'Deactivated';
    switch (status) {
      case CardRequestStatus.pendingApproval:
        return 'Pending Approval';
      case CardRequestStatus.pendingPayment:
        return 'Awaiting Payment';
      case CardRequestStatus.paid:
        return 'Processing';
      case CardRequestStatus.issued:
        return 'Active';
      case CardRequestStatus.rejected:
        return 'Rejected';
      default:
        return 'Unknown';
    }
  }

  Color _getStatusColor(String? status, bool isBlocked, bool isBlacklisted) {
    if (status == null) return AppColors.textMuted;
    if (isBlacklisted) return const Color(0xFF1E293B);
    if (isBlocked) return AppColors.statusBlocked;
    switch (status) {
      case CardRequestStatus.pendingApproval:
      case CardRequestStatus.pendingPayment:
        return AppColors.statusPending;
      case CardRequestStatus.paid:
        return AppColors.statusProcessing;
      case CardRequestStatus.issued:
        return AppColors.statusActive;
      case CardRequestStatus.rejected:
        return AppColors.statusBlocked;
      default:
        return AppColors.textMuted;
    }
  }
}

// ── Subwidgets ─────────────────────────────────────────────────────────────────

class _StatusPanel extends StatelessWidget {
  final AccessCardRequest? request;
  final bool isBlocked;
  final bool isBlacklisted;
  const _StatusPanel(
      {required this.request,
      required this.isBlocked,
      required this.isBlacklisted});

  String get _statusText {
    if (request == null) return 'No Card Requested';
    if (isBlacklisted) return 'Blacklisted';
    if (isBlocked) return 'Deactivated';
    switch (request!.status) {
      case CardRequestStatus.pendingApproval:
        return 'Pending Approval';
      case CardRequestStatus.pendingPayment:
        return 'Awaiting Payment';
      case CardRequestStatus.paid:
        return 'Processing';
      case CardRequestStatus.issued:
        return 'Active';
      case CardRequestStatus.rejected:
        return 'Rejected';
      default:
        return 'Unknown';
    }
  }

  Color get _statusColor {
    if (request == null) return AppColors.textMuted;
    if (isBlacklisted) return const Color(0xFF1E293B);
    if (isBlocked) return AppColors.statusBlocked;
    switch (request!.status) {
      case CardRequestStatus.pendingApproval:
      case CardRequestStatus.pendingPayment:
        return AppColors.statusPending;
      case CardRequestStatus.paid:
        return AppColors.statusProcessing;
      case CardRequestStatus.issued:
        return AppColors.statusActive;
      case CardRequestStatus.rejected:
        return AppColors.statusBlocked;
      default:
        return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(4.5.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.subtleShadow,
      ),
      child: Row(
        children: [
          // Status block
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Status',
                    style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                        letterSpacing: 0.5)),
                SizedBox(height: 0.8.h),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle, color: _statusColor),
                    ),
                    SizedBox(width: 2.w),
                    Text(_statusText,
                        style: TextStyle(
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                  ],
                ),
              ],
            ),
          ),

          // Divider
          if (request != null) ...[
            Container(width: 1, height: 6.h, color: AppColors.border),
            SizedBox(width: 4.w),

            // Date block
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Requested',
                    style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                        letterSpacing: 0.5)),
                SizedBox(height: 0.8.h),
                Text(
                  '${request!.createdAt.day}/${request!.createdAt.month}/${request!.createdAt.year}',
                  style: TextStyle(
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _PrimaryButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 6.5.h,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          disabledBackgroundColor: color.withOpacity(0.5),
          elevation: 6,
          shadowColor: color.withOpacity(0.3),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: isLoading
            ? SizedBox(
                width: 5.w,
                height: 5.w,
                child: const CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 4.5.w),
                  SizedBox(width: 2.w),
                  Text(label,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.sp,
                          letterSpacing: 0.2)),
                ],
              ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final String label;
  final Color color;
  final Color borderColor;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _OutlineButton({
    required this.label,
    required this.color,
    required this.borderColor,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 6.5.h,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: borderColor, width: 1.5),
          backgroundColor: color.withOpacity(0.05),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(label,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.sp)),
      ),
    );
  }
}

class _DangerButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _DangerButton({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 6.h,
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : onPressed,
        icon: Icon(icon, size: 4.w),
        label: Text(label,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11.sp)),
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onPay;
  const _PaymentCard({required this.isLoading, required this.onPay});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.5.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: AppColors.statusPending.withOpacity(0.3), width: 1.5),
        boxShadow: AppColors.subtleShadow,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Processing Fee',
                      style: TextStyle(
                          fontSize: 10.sp,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500)),
                  SizedBox(height: 0.3.h),
                  Text('₦5,000',
                      style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.5)),
                ],
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.6.h),
                decoration: BoxDecoration(
                  color: AppColors.statusPending.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.statusPending.withOpacity(0.3)),
                ),
                child: Text('Due',
                    style: TextStyle(
                        color: AppColors.statusPending,
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          SizedBox(height: 2.5.h),
          _PrimaryButton(
              label: 'Pay Now',
              color: AppColors.primary,
              icon: Icons.payment_rounded,
              isLoading: isLoading,
              onPressed: onPay),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;
  const _InfoBox(
      {required this.icon, required this.color, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 9.w,
            height: 9.w,
            decoration: BoxDecoration(
                color: color.withOpacity(0.12), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 4.5.w),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Text(message,
                style: TextStyle(
                    color: color,
                    fontSize: 11.sp,
                    height: 1.5,
                    fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

class _ToggleCard extends StatelessWidget {
  final String label;
  final String sublabel;
  final bool value;
  final bool canToggle;
  final ValueChanged<bool> onChanged;

  const _ToggleCard({
    required this.label,
    required this.sublabel,
    required this.value,
    required this.canToggle,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.8.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: value ? AppColors.statusActive.withOpacity(0.3) : AppColors.border),
        boxShadow: AppColors.subtleShadow,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.sp,
                      color: AppColors.textPrimary)),
              SizedBox(height: 0.3.h),
              Text(sublabel,
                  style: TextStyle(
                      color: value ? AppColors.statusActive : AppColors.statusBlocked,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w500)),
            ],
          ),
          Transform.scale(
            scale: 0.9,
            child: CupertinoSwitch(
              value: value,
              activeColor: AppColors.statusActive,
              onChanged: canToggle ? onChanged : null,
            ),
          ),
        ],
      ),
    );
  }
}

