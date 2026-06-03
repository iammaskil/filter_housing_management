import 'dart:async';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/access_card_request.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/controller/access_cards_controller.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/repository/access_cards_repository.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/state/access_cards_state.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/view/widget/dependent_schedule_screen.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';

import 'access_card_visual.dart';

class CardDetailScreen extends ConsumerWidget {
  final String targetId;
  final String targetName;
  final String targetType; // 'principal', 'member', 'dependent'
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
    // Watch all cards to find this specific one, or just watch the specific one if we had a provider for it.
    // We will use the allCardRequestsForTargetProvider once created. For now, we use a custom provider or filter here.
    final allRequestsAsync = ref.watch(cardRequestsProvider);
    AccessCardRequest? request;

    // We also need pending member requests if targetType == 'member' and it's a principal viewing
    final pendingMemberRequestsAsync = ref.watch(memberPendingRequestsProvider);
    final myCurrentRequestsAsync = ref.watch(myCardRequestStatusProvider);
    final myCurrentUserId = ref.watch(userProvider).user.value?.uid;
    final isPrincipalViewing =
        ref.watch(userProvider).user.value?.isPrincipal ?? false;
    final isAutomatedPayments = ref.watch(estateProvider).estate.valueOrNull?.isAutomatedPayments ?? true;

    // Try to find the request across all available providers
    if (isNewRequest) {
      request = null;
    } else if (requestId != null) {
      final allMyRequests = allRequestsAsync.value ?? [];
      final allPending = pendingMemberRequestsAsync.value ?? [];
      final myPersonalRequests = myCurrentRequestsAsync.value ?? [];

      final combined = [...allMyRequests, ...allPending, ...myPersonalRequests];
      try {
        final found = combined.firstWhere((r) => r.id == requestId);
        // Treat expired/cancelled requests as "no request"
        request = found.status == CardRequestStatus.expired ? null : found;
      } catch (e) {
        request = null;
      }
    }

    // If no request found yet (no requestId, expired, or not found),
    // fall back to the live provider so new requests appear immediately.
    if (!isNewRequest && request == null) {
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
            CardRequestStatus.pendingApproval: 1,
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
    final isActive = request?.isActive ?? true;

    final controller = ref.watch(accessCardsControllerProvider);
    final inventory = ref.watch(cardInventoryProvider).value;
    final cardPriceLabel = (inventory != null && inventory.isActive)
        ? '₦${NumberFormat('#,###').format(inventory.cardPrice)}'
        : '₦5,000';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: CustomAppBar(title: 'Card Details', subtitle: targetName),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Screen Note
              ScreenNote(
                text:
                    'View and manage your access card details. Track the status of your card request and payment information.',
                icon: Icons.nfc_outlined,
                backgroundColor: AppColors.primary.withOpacity(0.1),
                iconColor: AppColors.primary,
              ),
              SizedBox(height: 2.h),

              // 1. The Card Visual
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
              SizedBox(height: 4.h),

              // 2. Status Information Section
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(5.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status',
                      style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey.shade500),
                    ),
                    SizedBox(height: 1.h),
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _getStatusColor(
                                request?.status, isBlocked, isBlacklisted),
                          ),
                        ),
                        SizedBox(width: 2.w),
                        Text(
                          _getStatusText(
                              request?.status, isBlocked, isBlacklisted),
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    if (request != null) ...[
                      SizedBox(height: 2.5.h),
                      Text(
                        'Requested On',
                        style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey.shade500),
                      ),
                      SizedBox(height: 0.5.h),
                      Text(
                        '${request.createdAt.day}/${request.createdAt.month}/${request.createdAt.year}',
                        style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1E293B)),
                      ),
                    ],
                  ],
                ),
              ),

              // 2b. Request Timeline
              if (request != null && !isBlacklisted) ...[
                SizedBox(height: 2.5.h),
                _RequestTimeline(request: request),
              ],

              SizedBox(height: 4.h),

              // 3. Action Area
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
                  isActive,
                  cardPriceLabel,
                  isAutomatedPayments),
              SizedBox(height: 4.h),
            ],
          ),
        ),
      ),
    );
  }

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
    bool isActive,
    String cardPriceLabel,
    bool isAutomatedPayments,
  ) {
    // 1. No card at all -> Request (blocked when inventory not set up)
    if (request == null || request.status == CardRequestStatus.rejected || request.status == CardRequestStatus.expired) {
      final isSelf = currentUserId == targetId;
      final inv = ref.watch(cardInventoryProvider).value;
      final canRequest = inv != null && inv.isActive && !inv.isSoldOut;

      if (!canRequest) {
        return Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.5.h),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Icon(Icons.credit_card_off_rounded,
                  color: Colors.grey.shade400, size: 20),
              SizedBox(width: 3.w),
              Expanded(
                child: Text(
                  inv == null
                      ? 'Cards not yet available'
                      : (inv.availableCards == 0
                          ? 'All cards claimed — register interest on the cards screen to get notified.'
                          : 'Closed — you will be notified when opened.'),
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: Colors.grey.shade500,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        );
      }

      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: controller.isLoading
              ? null
              : () => _showRequestDialog(context, ref, controller, isSelf, cardPriceLabel),
          icon: const Icon(Icons.add_card_rounded),
          label: Padding(
            padding: EdgeInsets.symmetric(vertical: 1.5.h),
            child: Text(
              'Request This Card',
              style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w700),
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
        ),
      );
    }

    // 2. Pending Approval (Principal viewing member's request)
    if (isPendingApproval && isPrincipalViewing && targetType == 'member') {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: controller.isLoading
                  ? null
                  : () => _confirmReject(context, ref, controller, request.id),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFEF4444),
                side: const BorderSide(color: Color(0xFFFCA5A5)),
                padding: EdgeInsets.symmetric(vertical: 1.5.h),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: Text('Reject',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 12.sp)),
            ),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: ElevatedButton(
              onPressed: controller.isLoading
                  ? null
                  : () => _confirmApprove(context, ref, controller, request.id, cardPriceLabel),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: EdgeInsets.symmetric(vertical: 1.5.h),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(isAutomatedPayments ? 'Approve & Pay' : 'Approve',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 12.sp)),
            ),
          ),
        ],
      );
    }

    // 3. Pending Payment (Principal needs to pay)
    if (isPendingPayment && isPrincipalViewing) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Countdown banner when inventory window is active
          if (request.expiresAt != null) ...[
            _CardExpiryCountdown(expiresAt: request.expiresAt!),
            SizedBox(height: 2.h),
          ],
          Container(
        padding: EdgeInsets.all(5.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: const Color(0xFFF59E0B).withOpacity(0.3), width: 2),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Card Processing Fee',
                    style: TextStyle(
                        fontSize: 12.sp, color: Colors.grey.shade600)),
                Text(cardPriceLabel,
                    style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E293B))),
              ],
            ),
            SizedBox(height: 3.h),
            if (isAutomatedPayments) SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: controller.isLoading
                    ? null
                    : () =>
                        _confirmPayment(context, ref, controller, request.id, cardPriceLabel),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 1.5.h),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: controller.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text('Pay Now',
                        style: TextStyle(
                            fontSize: 12.5.sp, fontWeight: FontWeight.w700)),
              ),
            ),
            if (!isAutomatedPayments) SizedBox(
              width: double.infinity,
              child: Container(
                padding: EdgeInsets.all(3.w),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.shade700, size: 20),
                    SizedBox(width: 3.w),
                    Expanded(
                      child: Text(
                        'Please settle the processing fee offline with the estate management to proceed.',
                        style: TextStyle(color: Colors.blue.shade900, fontSize: 11.sp),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
          ),
          SizedBox(height: 1.5.h),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: controller.isLoading
                  ? null
                  : () => _confirmCancelRequest(
                      context, ref, controller, request.id),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: Text(
                'Cancel Request',
                style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
              ),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFEF4444),
                padding: EdgeInsets.symmetric(vertical: 1.2.h),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      );
    }

    // 4. Paid / Awaiting Issue
    if (isPaid || isPendingPayment && !isPrincipalViewing) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(5.w),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(Icons.hourglass_top_rounded,
                color: Colors.blue.shade700, size: 3.h),
            SizedBox(width: 3.w),
            Expanded(
              child: Text(
                'Your card request is being processed. You will be notified when it is ready for collection.',
                style: TextStyle(
                    color: Colors.blue.shade900, fontSize: 11.sp, height: 1.4),
              ),
            ),
          ],
        ),
      );
    }

    // 5. Issued Card Actions
    if (isIssued) {
      // Member restrictions: cannot unblock if blocked by principal or not in unit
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
      if (isBlacklisted) {
        blockLabel = 'Card is permanently blacklisted';
      } else if (!isPrincipalViewing &&
          isBlocked &&
          primaryBlockReason == 'no_longer_in_unit')
        blockLabel = 'Not allowed - not in unit';
      else if (!isPrincipalViewing &&
          isBlocked &&
          primaryBlockReason == 'principal_blacklist')
        blockLabel = 'Not allowed - blocked by principal';
      else if (!isPrincipalViewing &&
          isBlocked &&
          primaryBlockReason == 'member_restriction')
        blockLabel = 'Not allowed - restricted by principal';

      return Column(
        children: [
          Container(
            padding: EdgeInsets.all(4.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Card Access',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.sp,
                            color: const Color(0xFF1E293B))),
                    SizedBox(height: 0.5.h),
                    Text(blockLabel,
                        style: TextStyle(
                            color: isBlocked
                                ? AppColors.error
                                : AppColors.statusSuccess,
                            fontSize: 11.sp)),
                  ],
                ),
                isPrincipalViewing
                    ? Transform.scale(
                        scale: 0.9,
                        child: CupertinoSwitch(
                          value: !isBlocked,
                          activeTrackColor: const Color(0xFF10B981),
                          onChanged: canToggleBlock && !isBlacklisted
                              ? (value) {
                                  controller.toggleCardBlock(
                                      requestId: request.id,
                                      block: !value,
                                      role: isPrincipalViewing
                                          ? 'principal'
                                          : 'member');
                                }
                              : null,
                        ),
                      )
                    : const SizedBox.shrink(),
              ],
            ),
          ),
          SizedBox(height: 2.h),
          if (isPrincipalViewing && !isBlacklisted) ...[
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: controller.isLoading
                    ? null
                    : () => _confirmBlacklistCard(
                        context, ref, controller, request.id),
                icon: const Icon(Icons.block_flipped),
                label: Padding(
                  padding: EdgeInsets.symmetric(vertical: 1.5.h),
                  child: Text('Blacklist Card Permanently',
                      style: TextStyle(
                          fontSize: 12.sp, fontWeight: FontWeight.w700)),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.grey.shade800,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            SizedBox(height: 1.h),
          ],
          // if (isPrincipalViewing)
          //   SizedBox(
          //     width: double.infinity,
          //     child: TextButton.icon(
          //       onPressed: controller.isLoading
          //           ? null
          //           : () => _confirmDeleteCard(
          //               context, ref, controller, request.id),
          //       icon: const Icon(Icons.delete_outline),
          //       label: Padding(
          //         padding: EdgeInsets.symmetric(vertical: 1.5.h),
          //         child: Text('Delete Card',
          //             style: TextStyle(
          //                 fontSize: 12.sp, fontWeight: FontWeight.w700)),
          //       ),
          //       style: TextButton.styleFrom(
          //         foregroundColor: const Color(0xFFEF4444),
          //         backgroundColor: const Color(0xFFFEF2F2),
          //         shape: RoundedRectangleBorder(
          //             borderRadius: BorderRadius.circular(16)),
          //       ),
          //     ),
          //   ),
          if (isBlocked &&
              (!isPrincipalViewing || targetType == 'principal')) ...[
            SizedBox(height: 2.h),
            // If card is blocked/lost, they might want to request a new one
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: controller.isLoading
                    ? null
                    : () => _showRequestDialog(
                        context, ref, controller, currentUserId == targetId, cardPriceLabel),
                icon: const Icon(Icons.refresh_rounded),
                label: Padding(
                  padding: EdgeInsets.symmetric(vertical: 1.5.h),
                  child: Text(
                    'Request Replacement Card',
                    style: TextStyle(
                        fontSize: 12.5.sp, fontWeight: FontWeight.w700),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
              ),
            ),
          ]
        ],
      );
    }

    return const SizedBox.shrink();
  }

  // Dialogs

  void _showRequestDialog(BuildContext context, WidgetRef ref,
      AccessCardsController controller, bool isSelf, String cardPriceLabel) {
    // Dependents get the schedule prompt first
    if (targetType == 'dependent') {
      _showDependentSchedulePrompt(context, ref, controller);
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Request Access Card',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp)),
        content: Text(
          isSelf && targetType == 'member'
              ? 'Your principal will be notified to approve this request.'
              : 'A card fee of $cardPriceLabel will be generated.',
          style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style: TextStyle(
                    color: Colors.grey.shade500, fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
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
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0),
            child: const Text('Confirm',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  /// Shows a rich prompt dialog asking the principal if they want to set
  /// access hours for this dependent's card before requesting it.
  void _showDependentSchedulePrompt(
    BuildContext context,
    WidgetRef ref,
    AccessCardsController controller,
  ) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Icon ──
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.navyMid],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Icon(Icons.schedule_rounded,
                    color: Colors.white, size: 32),
              ),
              const SizedBox(height: 16),
              Text(
                'Set access hours?',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Limit when ${targetName}\'s card is active — perfect for staff shifts, school schedules, or specific visit windows.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  // ── Skip ──
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        Navigator.pop(ctx);
                        await controller.requestAccessCard(
                          targetId: targetId,
                          targetName: targetName,
                          targetType: targetType,
                        );
                      },
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.bgBase,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Center(
                          child: Text(
                            'Skip',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // ── Set Hours ──
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        Navigator.pop(ctx);
                        if (!context.mounted) return;

                        // Open the schedule picker
                        final schedule =
                            await Navigator.of(context).push<DependentSchedule>(
                          MaterialPageRoute(
                            fullscreenDialog: true,
                            builder: (_) => DependentScheduleScreen(
                              dependentName: targetName,
                            ),
                          ),
                        );

                        if (!context.mounted) return;

                        // If user went back without applying, abort the request
                        if (schedule == null) return;

                        // Request the card now that schedule has been confirmed
                        await controller.requestAccessCard(
                          targetId: targetId,
                          targetName: targetName,
                          targetType: targetType,
                        );

                        // Save the schedule if it's not a "remove" sentinel
                        if (context.mounted) {
                          final isDisabling = schedule.allowedDays.isEmpty &&
                              schedule.startTime == '00:00';
                          if (!isDisabling) {
                            final repo =
                                ref.read(accessCardsRepositoryProvider);
                            await repo.updateDependentSchedule(
                              dependentId: targetId,
                              scheduleEnabled: true,
                              allowedDays: schedule.allowedDays,
                              startTime: schedule.startTime,
                              endTime: schedule.endTime,
                            );
                          }
                        }
                      },
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary,
                              AppColors.tealDark,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Set Hours',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 6),
                            Icon(Icons.arrow_forward_rounded,
                                color: Colors.white, size: 16),
                          ],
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

  void _confirmApprove(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId, String cardPriceLabel) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Approve Request',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp)),
        content: Text(
            'Approve card for $targetName? A fee of $cardPriceLabel will be generated.',
            style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              controller.approveCardRequest(requestId);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                elevation: 0),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  void _confirmReject(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Reject Request',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp)),
        content: Text('Delete this request from $targetName?',
            style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              controller.rejectCardRequest(requestId);
              context.pop(); // Go back to list
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                elevation: 0),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  void _confirmPayment(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId, String cardPriceLabel) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Confirm Payment',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp)),
        content: Text('Pay $cardPriceLabel for this card?',
            style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await controller.payForCard(requestId);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0),
            child: const Text('Pay Now'),
          ),
        ],
      ),
    );
  }

  void _confirmCancelRequest(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Cancel Card Request',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp)),
        content: Text(
            'Cancel this request? Your reserved slot will be released and the unpaid bill will be removed.',
            style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Keep Request',
                  style: TextStyle(
                      color: Colors.grey.shade500,
                      fontWeight: FontWeight.w600))),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success =
                  await controller.cancelCardRequest(requestId);
              if (success && context.mounted) {
                context.pop();
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                elevation: 0),
            child: const Text('Cancel Request',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCard(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Request',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp)),
        content: Text(
            'Completely remove this card request and its data? Action cannot be undone.',
            style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await controller.deleteCardRequest(requestId);
              if (context.mounted) {
                context.pop();
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                elevation: 0),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _confirmBlacklistCard(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Blacklist Card',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp)),
        content: Text(
            'Permanently blacklist this card? It will no longer work, cannot be unblocked, and a new one must be requested if needed later.',
            style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await controller.blacklistCard(requestId);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey.shade800,
                foregroundColor: Colors.white,
                elevation: 0),
            child: const Text('Blacklist'),
          ),
        ],
      ),
    );
  }

  // Helpers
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
        return 'Processing / Awaiting Issue';
      case CardRequestStatus.issued:
        return 'Active';
      case CardRequestStatus.rejected:
        return 'Rejected';
      case CardRequestStatus.expired:
        return 'Slot Expired';
      default:
        return 'Unknown';
    }
  }

  Color _getStatusColor(String? status, bool isBlocked, bool isBlacklisted) {
    if (status == null) return Colors.grey.shade400;
    if (isBlacklisted) return Colors.grey.shade800;
    if (isBlocked) return const Color(0xFFEF4444);
    switch (status) {
      case CardRequestStatus.pendingApproval:
        return const Color(0xFFF59E0B);
      case CardRequestStatus.pendingPayment:
        return const Color(0xFFF59E0B);
      case CardRequestStatus.paid:
        return const Color(0xFF3B82F6);
      case CardRequestStatus.issued:
        return const Color(0xFF10B981);
      case CardRequestStatus.rejected:
        return const Color(0xFFEF4444);
      case CardRequestStatus.expired:
        return Colors.grey.shade500;
      default:
        return Colors.grey.shade400;
    }
  }
}

// ── Card Expiry Countdown Banner ─────────────────────────────────────────────

/// Shows a live countdown until the 2-hour payment window closes.
/// Only rendered when [expiresAt] is non-null (inventory system is active).
class _CardExpiryCountdown extends StatefulWidget {
  final DateTime expiresAt;

  const _CardExpiryCountdown({required this.expiresAt});

  @override
  State<_CardExpiryCountdown> createState() => _CardExpiryCountdownState();
}

class _CardExpiryCountdownState extends State<_CardExpiryCountdown> {
  late Timer _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final diff = widget.expiresAt.difference(DateTime.now());
    if (mounted) setState(() => _remaining = diff.isNegative ? Duration.zero : diff);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isUrgent = _remaining.inMinutes < 30;
    final isExpired = _remaining == Duration.zero &&
        widget.expiresAt.isBefore(DateTime.now());

    final hours   = _remaining.inHours;
    final minutes = _remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = _remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    final label   = isExpired
        ? 'Slot expired'
        : hours > 0
            ? '${hours}h ${minutes}m ${seconds}s'
            : '${minutes}m ${seconds}s';

    final color = isExpired
        ? Colors.red.shade700
        : isUrgent
            ? Colors.orange.shade700
            : AppColors.primary;
    final bgColor = isExpired
        ? Colors.red.shade50
        : isUrgent
            ? Colors.orange.shade50
            : Colors.blue.shade50;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(isExpired ? Icons.timer_off_outlined : Icons.timer_outlined,
              color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(color: color, fontSize: 12),
                children: [
                  TextSpan(
                    text: isExpired
                        ? 'Your slot has been released. '
                        : 'Pay within ',
                  ),
                  if (!isExpired)
                    TextSpan(
                      text: label,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  if (!isExpired)
                    const TextSpan(text: ' or your slot will be released.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Request Timeline ─────────────────────────────────────────────────────────

class _RequestTimeline extends StatelessWidget {
  final AccessCardRequest request;
  const _RequestTimeline({required this.request});

  @override
  Widget build(BuildContext context) {
    final steps = <_TimelineStep>[
      _TimelineStep(
        label: 'Requested',
        icon: Icons.description_outlined,
        isCompleted: true, // always completed if request exists
        isActive: request.status == CardRequestStatus.pendingApproval,
      ),
      _TimelineStep(
        label: 'Payment',
        icon: Icons.payment_outlined,
        isCompleted: request.status == CardRequestStatus.paid ||
            request.status == CardRequestStatus.issued,
        isActive: request.status == CardRequestStatus.pendingPayment,
      ),
      _TimelineStep(
        label: 'Processing',
        icon: Icons.hourglass_top_rounded,
        isCompleted: request.status == CardRequestStatus.issued,
        isActive: request.status == CardRequestStatus.paid,
      ),
      _TimelineStep(
        label: 'Issued',
        icon: Icons.verified_outlined,
        isCompleted: request.status == CardRequestStatus.issued,
        isActive: false,
      ),
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Progress',
            style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade500),
          ),
          SizedBox(height: 2.h),
          Row(
            children: [
              for (int i = 0; i < steps.length; i++) ...[
                Expanded(child: _buildStep(steps[i])),
                if (i < steps.length - 1) _buildConnector(steps[i].isCompleted),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep(_TimelineStep step) {
    final Color color;
    if (step.isCompleted) {
      color = const Color(0xFF10B981);
    } else if (step.isActive) {
      color = const Color(0xFF3B82F6);
    } else {
      color = Colors.grey.shade300;
    }

    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: step.isCompleted
                ? color
                : color.withOpacity(step.isActive ? 0.12 : 0.08),
            border: step.isActive
                ? Border.all(color: color, width: 2)
                : null,
          ),
          child: Icon(
            step.isCompleted ? Icons.check_rounded : step.icon,
            size: 16,
            color: step.isCompleted
                ? Colors.white
                : step.isActive
                    ? color
                    : Colors.grey.shade400,
          ),
        ),
        SizedBox(height: 0.6.h),
        Text(
          step.label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 8.5.sp,
            fontWeight: step.isCompleted || step.isActive
                ? FontWeight.w700
                : FontWeight.w500,
            color: step.isCompleted || step.isActive
                ? color
                : Colors.grey.shade400,
          ),
        ),
      ],
    );
  }

  Widget _buildConnector(bool filled) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 18),
        color: filled ? const Color(0xFF10B981) : Colors.grey.shade200,
      ),
    );
  }
}

class _TimelineStep {
  final String label;
  final IconData icon;
  final bool isCompleted;
  final bool isActive;

  const _TimelineStep({
    required this.label,
    required this.icon,
    required this.isCompleted,
    required this.isActive,
  });
}
