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

    // Try to find the request across all available providers
    if (isNewRequest) {
      request = null;
    } else if (requestId != null) {
      final allMyRequests = allRequestsAsync.value ?? [];
      final allPending = pendingMemberRequestsAsync.value ?? [];
      final myPersonalRequests = myCurrentRequestsAsync.value ?? [];

      final combined = [...allMyRequests, ...allPending, ...myPersonalRequests];
      try {
        request = combined.firstWhere((r) => r.id == requestId);
      } catch (e) {
        request = null;
      }
    } else {
      // If no ID passed, try to find the active one, or use null
      // This happens if they tap a list item that has no card yet.
      final defaultCard = ref.watch(cardRequestForTargetProvider(targetId));
      if (defaultCard != null) {
        request = defaultCard;
      } else if (!isPrincipalViewing && targetId == myCurrentUserId) {
        // If I am a member viewing myself, check my own requests
        final myPersonalRequests = myCurrentRequestsAsync.value ?? [];
        if (myPersonalRequests.isNotEmpty) {
          // Find most advanced request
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

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: Text('Card Details',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.sp)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
      ),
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
                  isActive),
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
  ) {
    // 1. No card at all -> Request
    if (request == null || request.status == CardRequestStatus.rejected) {
      final isSelf = currentUserId == targetId;
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: controller.isLoading
              ? null
              : () => _showRequestDialog(context, ref, controller, isSelf),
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
                  : () => _confirmApprove(context, ref, controller, request.id),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: EdgeInsets.symmetric(vertical: 1.5.h),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: Text('Approve & Pay',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 12.sp)),
            ),
          ),
        ],
      );
    }

    // 3. Pending Payment (Principal needs to pay)
    if (isPendingPayment && isPrincipalViewing) {
      return Container(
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
                Text('₦5,000',
                    style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E293B))),
              ],
            ),
            SizedBox(height: 3.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: controller.isLoading
                    ? null
                    : () =>
                        _confirmPayment(context, ref, controller, request.id),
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
          ],
        ),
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
                        context, ref, controller, currentUserId == targetId),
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
      AccessCardsController controller, bool isSelf) {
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
              : 'A card fee of ₦5,000 will be generated.',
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

  void _confirmApprove(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Approve Request',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp)),
        content: Text(
            'Approve card for $targetName? A fee of ₦5,000 will be generated.',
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
      AccessCardsController controller, String requestId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Confirm Payment',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp)),
        content: Text('Pay ₦5,000 for this card?',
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
      default:
        return Colors.grey.shade400;
    }
  }
}
