import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'dart:async';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/access_card_request.dart';
import 'package:filter_housing_management_app/src/common/model/dependent.dart';

import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/controller/access_cards_controller.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/state/access_cards_state.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/view/widget/dependent_schedule_screen.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import 'access_card_visual.dart';
import 'card_payment_checkout_sheet.dart';

// ── Design tokens (matches the app-wide system: navy/teal accents, ──
// ── #F4F7FB body, white #E8EDF4-bordered cards, no shadows/elevation) ──
const _kBorderColor = Color(0xFFE8EDF4);
const _kTextPrimary = Color(0xFF1E293B);
const _kAmber = Color(0xFFF59E0B);
const _kBlue = Color(0xFF3B82F6);
const _kGreen = Color(0xFF10B981);
const _kRed = Color(0xFFEF4444);

class CardDetailScreen extends ConsumerStatefulWidget {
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
  ConsumerState<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends ConsumerState<CardDetailScreen> {
  String? _selectedCardId;
  PageController? _carouselController;
  bool _isPageControllerInitialized = false;

  @override
  void initState() {
    super.initState();
    _selectedCardId = widget.requestId;
  }

  @override
  void dispose() {
    _carouselController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final targetId = widget.targetId;
    final targetName = widget.targetName;
    final targetType = widget.targetType;
    final imageUrl = widget.imageUrl;
    final isNewRequest = widget.isNewRequest;

    final allRequestsAsync = ref.watch(cardRequestsProvider);
    final pendingMemberRequestsAsync = ref.watch(memberPendingRequestsProvider);
    final myCurrentRequestsAsync = ref.watch(myCardRequestStatusProvider);
    final myCurrentUserId = ref.watch(userProvider).user.value?.uid;
    final isPrincipalViewing =
        ref.watch(userProvider).user.value?.isPrincipal ?? false;
    final isAutomatedPayments = ref.watch(estateProvider).estate.valueOrNull?.isAutomatedPayments ?? true;

    // Gather all matching card requests for this target
    final allMyRequests = allRequestsAsync.value ?? [];
    final allPending = pendingMemberRequestsAsync.value ?? [];
    final myPersonalRequests = myCurrentRequestsAsync.value ?? [];
    final combined = [...allMyRequests, ...allPending, ...myPersonalRequests];

    final targetCardsMap = <String, AccessCardRequest>{};
    for (final r in combined) {
      if (r.targetId == targetId && r.status != CardRequestStatus.expired) {
        targetCardsMap[r.id] = r;
      }
    }
    final targetCards = targetCardsMap.values.toList();

    // Cards for the carousel (all active cards — non-blacklisted, non-rejected, non-expired)
    // Processing/pending cards show blurred, matching principal's carousel behaviour
    final carouselCards = targetCards
        .where((r) =>
            !r.isBlacklisted &&
            r.status != CardRequestStatus.rejected &&
            r.status != CardRequestStatus.expired)
        .toList();

    AccessCardRequest? request;
    if (!isNewRequest) {
      if (_selectedCardId != null && targetCardsMap.containsKey(_selectedCardId)) {
        request = targetCardsMap[_selectedCardId];
      } else if (targetCards.isNotEmpty) {
        request = targetCards.first;
      }
    }

    // If no request found via map and no selection set, fallback to target provider
    if (!isNewRequest && request == null) {
      final defaultCard = ref.watch(cardRequestForTargetProvider(targetId));
      if (defaultCard != null) {
        request = defaultCard;
      } else if (!isPrincipalViewing && targetId == myCurrentUserId) {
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

    // Initialize carousel controller to start on the selected card's page index
    if (!_isPageControllerInitialized && carouselCards.isNotEmpty) {
      int initialIndex = 0;
      final selectedId = request?.id ?? _selectedCardId;
      if (selectedId != null) {
        final idx = carouselCards.indexWhere((c) => c.id == selectedId);
        if (idx != -1) {
          initialIndex = idx;
        }
      }
      _carouselController = PageController(
        viewportFraction: 0.92,
        initialPage: initialIndex,
      );
      _isPageControllerInitialized = true;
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
    final cardPriceLabel = inventory != null
        ? '₦${NumberFormat('#,###').format(inventory.cardPrice)}'
        : '₦5,000';

    // Show progress timeline ONLY for cards actively in processing
    final isProcessingState = request != null &&
        !isBlocked &&
        !isBlacklisted &&
        (request.status == CardRequestStatus.pendingApproval ||
            request.status == CardRequestStatus.pendingPayment ||
            request.status == CardRequestStatus.paid);

    final targetNonBlacklistedCount = targetCards
        .where((r) =>
            !r.isBlacklisted &&
            r.status != CardRequestStatus.expired &&
            r.status != CardRequestStatus.rejected)
        .length;
    final isTargetMaxedOut = targetNonBlacklistedCount >= 3;
    final canShowAddButton = targetNonBlacklistedCount > 0 && !isBlacklisted;

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
        title: (myCurrentUserId == widget.targetId) ? 'MY ACCESS CARDS' : 'Card Details',
        subtitle: (myCurrentUserId == widget.targetId) ? 'Digital & Physical Cards' : targetName,
        action: canShowAddButton
            ? [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                    ),
                    tooltip: isTargetMaxedOut
                        ? 'Maxed Out (3/3 Cards)'
                        : 'Request New Card',
                    onPressed: () {
                      if (isTargetMaxedOut) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Maximum card limit reached (3/3 cards) for ${widget.targetName}.',
                            ),
                            backgroundColor: Colors.grey.shade900,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      } else {
                        _showRequestCardModalBottomSheet(
                          context,
                          ref,
                          controller,
                          myCurrentUserId == widget.targetId,
                          cardPriceLabel,
                        );
                      }
                    },
                  ),
                ),
              ]
            : null,
      ),
      body: SafeArea(
        child: FeatureAccessGuard(
          feature: FeatureName.accessCards,
          isMember: ref.read(isMemberProvider),
          child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Single Visual for Blacklisted Card OR Carousel for Active Cards
                  if (isBlacklisted && request != null) ...[
                    Hero(
                      tag: 'card_visual_${request.id}',
                      child: AccessCardVisual(
                        request: request,
                        targetName: targetName,
                        targetType: targetType,
                        imageUrl: imageUrl,
                        isBlocked: true,
                      ),
                    ),
                    const SizedBox(height: 24),
                  ] else if (carouselCards.isNotEmpty && _carouselController != null) ...[
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cardWidth = constraints.maxWidth;
                        final cardHeight = cardWidth / 1.586;
                        return SizedBox(
                          height: cardHeight,
                          child: PageView.builder(
                            controller: _carouselController!,
                            itemCount: carouselCards.length,
                            onPageChanged: (index) {
                              setState(() {
                                _selectedCardId = carouselCards[index].id;
                              });
                            },
                            itemBuilder: (context, index) {
                              final card = carouselCards[index];
                              final cardBlocked = card.isBlacklisted ||
                                  (card.status == CardRequestStatus.issued &&
                                      !card.isActive);
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: Hero(
                                  tag: 'card_visual_${card.id}',
                                  child: AccessCardVisual(
                                    request: card,
                                    targetName: targetName,
                                    targetType: targetType,
                                    imageUrl: imageUrl,
                                    isBlocked: cardBlocked,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                    if (carouselCards.length > 1) ...[
                      const SizedBox(height: 12),
                      Center(
                        child: SmoothPageIndicator(
                          controller: _carouselController!,
                          count: carouselCards.length,
                          effect: ExpandingDotsEffect(
                            activeDotColor: AppColors.primary,
                            dotColor: AppColors.border,
                            dotHeight: 5,
                            dotWidth: 5,
                            expansionFactor: 3.5,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],

                  // 2. Status hero card
                  _StatusCard(
                    statusText: _getStatusText(request?.status, isBlocked, isBlacklisted),
                    statusColor: _getStatusColor(request?.status, isBlocked, isBlacklisted),
                    statusIcon: _getStatusIcon(request?.status, isBlocked, isBlacklisted),
                    requestedOn: request?.createdAt,
                  ),

                  // 2b. Blacklisted Callout Notice
                  if (isBlacklisted) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Color(0xFFFEE2E2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.block_rounded,
                                color: Color(0xFFDC2626), size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Card Revoked & Blacklisted',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11.rf,
                                    color: const Color(0xFF991B1B),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'This access card has been permanently prohibited and cannot be reactivated.',
                                  style: TextStyle(
                                    fontSize: 9.rf,
                                    color: const Color(0xFFB91C1C),
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // 2c. Request Timeline (Only rendered on active processing cards)
                  if (isProcessingState) ...[
                    const SizedBox(height: 16),
                    _RequestTimeline(request: request),
                  ],

                  const SizedBox(height: 24),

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
                      isAutomatedPayments,
                      isTargetMaxedOut,
                      targetNonBlacklistedCount),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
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
    bool isTargetMaxedOut,
    int targetNonBlacklistedCount,
  ) {
    // 0. Blacklisted card -> Delete Card Record (Principal only)
    if (isBlacklisted && request != null) {
      if (!isPrincipalViewing) return const SizedBox.shrink();
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: controller.isLoading
                  ? null
                  : () => _confirmDeleteCard(
                      context, ref, controller, request.id),
              icon: const Icon(Icons.delete_outline_rounded),
              label: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Delete Card Record',
                  style: TextStyle(
                    fontSize: 12.rf,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFEF4444),
                backgroundColor: const Color(0xFFFEF2F2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // 1. No card at all -> Request (blocked when inventory not set up)
    if (request == null || request.status == CardRequestStatus.rejected || request.status == CardRequestStatus.expired) {
      final isSelf = currentUserId == widget.targetId;
      final inv = ref.watch(cardInventoryProvider).value;
      final canRequest = inv != null && inv.isActive && !inv.isSoldOut;

      if (!canRequest) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.grey.shade100,
                ),
                child: Icon(Icons.credit_card_off_rounded,
                    color: Colors.grey.shade400, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  inv == null || inv.availableCards == 0
                      ? 'No access cards currently available for your estate. Please contact estate management for assistance.'
                      : (!inv.isActive
                          ? 'Card requests are currently closed by estate management.'
                          : 'No cards currently available.'),
                  style: TextStyle(
                    fontSize: 11.rf,
                    color: Colors.grey.shade500,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        );
      }

      return AppButton.solid(
        text: 'Request This Card',
        icon: const Icon(Icons.add_card_rounded, color: Colors.white, size: 18),
        isLoading: controller.isLoading,
        onPressed: controller.isLoading
            ? null
            : () => _showRequestDialog(context, ref, controller, isSelf, cardPriceLabel),
      );
    }

    // 2. Pending Approval (Principal viewing member's request)
    if (isPendingApproval && isPrincipalViewing && widget.targetType == 'member') {
      return Row(
        children: [
          Expanded(
            child: AppButton.outline(
              text: 'Reject',
              textColor: _kRed,
              borderColor: const Color(0xFFFCA5A5),
              onPressed: controller.isLoading
                  ? null
                  : () => _confirmReject(context, ref, controller, request.id),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AppButton.solid(
              text: isAutomatedPayments ? 'Approve & Pay' : 'Approve',
              backgroundColor: _kGreen,
              onPressed: controller.isLoading
                  ? null
                  : () => _confirmApprove(context, ref, controller, request.id, cardPriceLabel),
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
            _CardExpiryCountdown(
              expiresAt: request.expiresAt!,
              isAutomatedPayments: isAutomatedPayments,
            ),
            const SizedBox(height: 16),
          ],
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _kAmber.withValues(alpha: 0.35), width: 1.4),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.receipt_long_rounded,
                            color: _kAmber, size: 18),
                        const SizedBox(width: 8),
                        Text('Card Processing Fee',
                            style: TextStyle(
                                fontSize: 12.rf, color: Colors.grey.shade600)),
                      ],
                    ),
                    Text(cardPriceLabel,
                        style: TextStyle(
                            fontSize: 16.rf,
                            fontWeight: FontWeight.w800,
                            color: _kTextPrimary)),
                  ],
                ),
                const SizedBox(height: 20),
                if (isAutomatedPayments)
                  AppButton.solid(
                    text: 'Pay Now',
                    isLoading: controller.isLoading,
                    onPressed: controller.isLoading
                        ? null
                        : () =>
                            _confirmPayment(context, ref, controller, request, cardPriceLabel),
                  ),
                if (!isAutomatedPayments)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Color(0xFFDCFCE7),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.storefront_rounded,
                                  color: Color(0xFF15803D), size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Office Collection & Payment',
                                    style: TextStyle(
                                      fontSize: 12.rf,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF166534),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Card reserved for office pickup',
                                    style: TextStyle(
                                      fontSize: 10.rf,
                                      color: const Color(0xFF15803D),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Please ensure estate management is available before visiting the office to complete payment and collect your card.',
                          style: TextStyle(
                            fontSize: 11.rf,
                            color: const Color(0xFF14532D),
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: controller.isLoading
                  ? null
                  : () => _confirmCancelRequest(
                      context, ref, controller, request.id),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: Text(
                'Cancel Request',
                style: TextStyle(fontSize: 12.rf, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _kRed,
                side: const BorderSide(color: Color(0xFFFCA5A5)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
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
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _kBlue.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kBlue.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _kBlue.withValues(alpha: 0.12),
              ),
              child: const Icon(Icons.hourglass_top_rounded,
                  color: _kBlue, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Your card request is being processed. You will be notified when it is ready for collection.',
                style: TextStyle(
                    color: const Color(0xFF1E3A8A), fontSize: 11.rf, height: 1.4),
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
          primaryBlockReason == 'no_longer_in_unit') {
        blockLabel = 'Not allowed - not in unit';
      } else if (!isPrincipalViewing &&
          isBlocked &&
          primaryBlockReason == 'principal_blacklist') {
        blockLabel = 'Not allowed - blocked by principal';
      } else if (!isPrincipalViewing &&
          isBlocked &&
          primaryBlockReason == 'member_restriction') {
        blockLabel = 'Not allowed - restricted by principal';
      }

      return Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _kBorderColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (isBlocked ? AppColors.error : AppColors.statusSuccess)
                            .withValues(alpha: 0.1),
                      ),
                      child: Icon(
                        isBlocked ? Icons.lock_rounded : Icons.lock_open_rounded,
                        size: 18,
                        color: isBlocked ? AppColors.error : AppColors.statusSuccess,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Card Access',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.rf,
                                color: _kTextPrimary)),
                        const SizedBox(height: 4),
                        Text(blockLabel,
                            style: TextStyle(
                                color: isBlocked
                                    ? AppColors.error
                                    : AppColors.statusSuccess,
                                fontSize: 11.rf)),
                      ],
                    ),
                  ],
                ),
                isPrincipalViewing
                    ? Transform.scale(
                        scale: 0.9,
                        child: CupertinoSwitch(
                          value: !isBlocked,
                          activeTrackColor: _kGreen,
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
          const SizedBox(height: 16),
          if (isPrincipalViewing && !isBlacklisted) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: controller.isLoading
                    ? null
                    : () => _confirmBlacklistCard(
                        context, ref, controller, request.id),
                icon: const Icon(Icons.block_flipped, size: 18),
                label: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('Blacklist Card Permanently',
                      style: TextStyle(
                          fontSize: 12.rf, fontWeight: FontWeight.w700)),
                ),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.grey.shade800,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],

          if ((isBlocked || isBlacklisted) && isPrincipalViewing) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: controller.isLoading
                    ? null
                    : () => _confirmDeleteCard(
                        context, ref, controller, request.id),
                icon: const Icon(Icons.delete_outline_rounded),
                label: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text('Delete Card Record',
                      style: TextStyle(
                          fontSize: 12.rf, fontWeight: FontWeight.w700)),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFEF4444),
                  backgroundColor: const Color(0xFFFEF2F2),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ],
        ],
      );
    }

    return const SizedBox.shrink();
  }

  // Dialogs

  void _showRequestDialog(BuildContext context, WidgetRef ref,
      AccessCardsController controller, bool isSelf, String cardPriceLabel) {
    _showRequestCardModalBottomSheet(context, ref, controller, isSelf, cardPriceLabel);
  }

  void _showRequestCardModalBottomSheet(
    BuildContext context,
    WidgetRef ref,
    AccessCardsController controller,
    bool isSelf,
    String cardPriceLabel,
  ) {
    if (widget.targetType == 'dependent') {
      final dependents = ref.read(dependentsProvider).value ?? [];
      final dependent = dependents.cast<Dependent?>().firstWhere(
            (d) => d?.id == widget.targetId,
            orElse: () => null,
          );
      final hasHoursSet = dependent != null &&
          dependent.scheduleEnabled &&
          dependent.startTime != null &&
          dependent.endTime != null &&
          dependent.startTime!.isNotEmpty &&
          dependent.endTime!.isNotEmpty;

      if (!hasHoursSet) {
        _showDependentSchedulePrompt(context, ref, controller, cardPriceLabel);
        return;
      }
    }

    _showCardRequestBottomSheetDirect(
        context, ref, controller, isSelf, cardPriceLabel);
  }

  void _showCardRequestBottomSheetDirect(
    BuildContext context,
    WidgetRef ref,
    AccessCardsController controller,
    bool isSelf,
    String cardPriceLabel,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CardRequestModalContent(
        targetName: widget.targetName,
        targetType: widget.targetType,
        imageUrl: widget.imageUrl,
        cardPriceLabel: cardPriceLabel,
        isSelf: isSelf,
        controller: controller,
        onConfirm: () async {
          if (widget.targetType == 'principal') {
            await controller.requestMyCard();
          } else if (isSelf && widget.targetType == 'member') {
            await controller.memberRequestCard();
          } else {
            await controller.requestAccessCard(
              targetId: widget.targetId,
              targetName: widget.targetName,
              targetType: widget.targetType,
            );
          }
        },
      ),
    );
  }

  /// Shows a rich prompt dialog asking the principal if they want to set
  /// access hours for this dependent's card before requesting it.
  void _showDependentSchedulePrompt(
    BuildContext context,
    WidgetRef ref,
    AccessCardsController controller,
    String cardPriceLabel,
  ) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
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
                    fontSize: 17.rf,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Limit when ${widget.targetName}\'s card is active — perfect for staff shifts, school schedules, or specific visit windows.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.rf,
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
                        onTap: () {
                          Navigator.pop(ctx);
                          showDialog(
                            context: context,
                            builder: (confirmCtx) => ManagerActionConfirmDialog(
                              title: 'PROCEED WITHOUT SCHEDULE?',
                              subtitle: 'Dependent Access Card',
                              description:
                                  'Do you want to proceed without setting hours?',
                              confirmText: 'Yes',
                              cancelText: 'No',
                              onConfirm: () async {
                                _showCardRequestBottomSheetDirect(
                                  context,
                                  ref,
                                  controller,
                                  false,
                                  cardPriceLabel,
                                );
                              },
                            ),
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
                                fontSize: 13.rf,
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
                                dependentName: widget.targetName,
                                onSave: (sched) async {
                                  final isDisabling = sched.allowedDays.isEmpty &&
                                      sched.startTime == '00:00';
                                  if (!isDisabling) {
                                    await controller.updateDependentSchedule(
                                      dependentId: widget.targetId,
                                      scheduleEnabled: true,
                                      allowedDays: sched.allowedDays,
                                      startTime: sched.startTime,
                                      endTime: sched.endTime,
                                    );
                                  }
                                },
                              ),
                            ),
                          );

                          if (!context.mounted) return;

                          // If user went back without applying, abort the request
                          if (schedule == null) return;

                          // Open card preview modal sheet now that schedule has been set and saved
                          _showCardRequestBottomSheetDirect(
                            context,
                            ref,
                            controller,
                            false,
                            cardPriceLabel,
                          );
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
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Set Hours',
                                style: TextStyle(
                                  fontSize: 13.rf,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.arrow_forward_rounded,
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
      ),
    );
  }

  void _confirmApprove(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId, String cardPriceLabel) {
    showDialog(
      context: context,
      builder: (ctx) => ManagerActionConfirmDialog(
        title: 'APPROVE REQUEST',
        subtitle: 'Approve Card Request',
        description: 'Approve card for ${widget.targetName}? A fee of $cardPriceLabel will be generated.',
        confirmText: 'Approve',
        cancelText: 'Cancel',
        onConfirm: () => controller.approveCardRequest(requestId),
      ),
    );
  }

  void _confirmReject(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    showDialog(
      context: context,
      builder: (ctx) => ManagerActionConfirmDialog(
        title: 'REJECT REQUEST',
        subtitle: 'Reject Card Request',
        description: 'Delete this request from ${widget.targetName}?',
        confirmText: 'Reject',
        cancelText: 'Cancel',
        isDelete: true,
        onConfirm: () {
          controller.rejectCardRequest(requestId);
          context.pop(); // Go back to list
        },
      ),
    );
  }

  void _confirmPayment(BuildContext context, WidgetRef ref,
      AccessCardsController controller, AccessCardRequest request, String cardPriceLabel) {
    final inventory = ref.read(cardInventoryProvider).value;
    final amount = inventory?.cardPrice ?? 5000;
    CardPaymentCheckoutSheet.show(
      context,
      request: request,
      amount: amount,
    );
  }

  void _confirmCancelRequest(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    showDialog(
      context: context,
      builder: (ctx) => ManagerActionConfirmDialog(
        title: 'CANCEL REQUEST',
        subtitle: 'Cancel Card Request',
        description:
            'Cancel this request? Your reserved slot will be released and the unpaid bill will be removed.',
        confirmText: 'Cancel Request',
        cancelText: 'Keep Request',
        isDelete: true,
        onConfirm: () async {
          final success = await controller.cancelCardRequest(requestId);
          if (success && context.mounted) {
            context.pop();
          }
        },
      ),
    );
  }

  void _confirmDeleteCard(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    showDialog(
      context: context,
      builder: (ctx) => ManagerActionConfirmDialog(
        title: 'DELETE CARD RECORD',
        subtitle: 'Delete Card Record',
        description:
            'Completely remove this card record? An audit log with full card details will be saved for system administrators.',
        confirmText: 'Delete',
        cancelText: 'Cancel',
        isDelete: true,
        onConfirm: () async {
          await controller.deleteCardRequest(requestId);
          if (context.mounted) {
            context.pop();
          }
        },
      ),
    );
  }

  void _confirmBlacklistCard(BuildContext context, WidgetRef ref,
      AccessCardsController controller, String requestId) {
    showDialog(
      context: context,
      builder: (ctx) => ManagerActionConfirmDialog(
        title: 'BLACKLIST CARD',
        subtitle: 'Blacklist Access Card',
        description:
            'Permanently blacklist this card? It will no longer work, cannot be unblocked, and a new one must be requested if needed later.',
        confirmText: 'Blacklist',
        cancelText: 'Cancel',
        isDelete: true,
        onConfirm: () async {
          await controller.blacklistCard(requestId);
          if (context.mounted) {
            context.pop();
          }
        },
      ),
    );
  }

  // Helpers
  String _getStatusText(String? status, bool isBlocked, bool isBlacklisted) {
    if (status == null) return 'No Card Requested';
    if (isBlacklisted) return 'Blacklisted - Card Revoked';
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
    if (isBlacklisted) return const Color(0xFFDC2626);
    if (isBlocked) return _kRed;
    switch (status) {
      case CardRequestStatus.pendingApproval:
        return _kAmber;
      case CardRequestStatus.pendingPayment:
        return _kAmber;
      case CardRequestStatus.paid:
        return _kBlue;
      case CardRequestStatus.issued:
        return _kGreen;
      case CardRequestStatus.rejected:
        return _kRed;
      case CardRequestStatus.expired:
        return Colors.grey.shade500;
      default:
        return Colors.grey.shade400;
    }
  }

  IconData _getStatusIcon(String? status, bool isBlocked, bool isBlacklisted) {
    if (status == null) return Icons.credit_card_off_rounded;
    if (isBlacklisted) return Icons.block_rounded;
    if (isBlocked) return Icons.lock_rounded;
    switch (status) {
      case CardRequestStatus.pendingApproval:
        return Icons.hourglass_top_rounded;
      case CardRequestStatus.pendingPayment:
        return Icons.payments_rounded;
      case CardRequestStatus.paid:
        return Icons.autorenew_rounded;
      case CardRequestStatus.issued:
        return Icons.verified_rounded;
      case CardRequestStatus.rejected:
        return Icons.cancel_rounded;
      case CardRequestStatus.expired:
        return Icons.timer_off_rounded;
      default:
        return Icons.help_outline_rounded;
    }
  }
}

// ── Status Hero Card ─────────────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  final String statusText;
  final Color statusColor;
  final IconData statusIcon;
  final DateTime? requestedOn;

  const _StatusCard({
    required this.statusText,
    required this.statusColor,
    required this.statusIcon,
    required this.requestedOn,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kBorderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: statusColor.withValues(alpha: 0.12),
            ),
            child: Icon(statusIcon, color: statusColor, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'STATUS',
                  style: TextStyle(
                    fontSize: 10.rf,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade500,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 15.rf,
                    fontWeight: FontWeight.w800,
                    color: _kTextPrimary,
                  ),
                ),
                if (requestedOn != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Requested ${DateFormat('d MMM yyyy').format(requestedOn!)}',
                    style: TextStyle(
                      fontSize: 11.rf,
                      color: Colors.grey.shade500,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Card Expiry Countdown Banner ─────────────────────────────────────────────

/// Shows a live countdown until the 2-hour payment window closes.
/// Only rendered when [expiresAt] is non-null (inventory system is active).
class _CardExpiryCountdown extends StatefulWidget {
  final DateTime expiresAt;
  final bool isAutomatedPayments;

  const _CardExpiryCountdown({
    required this.expiresAt,
    this.isAutomatedPayments = true,
  });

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
    final isUrgent = widget.isAutomatedPayments
        ? _remaining.inMinutes < 30
        : _remaining.inHours < 6;
    final isExpired = _remaining == Duration.zero &&
        widget.expiresAt.isBefore(DateTime.now());

    final hours   = _remaining.inHours;
    final minutes = _remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = _remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    final label   = isExpired
        ? (widget.isAutomatedPayments ? 'Slot expired' : 'Reservation expired')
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.14),
            ),
            child: Icon(isExpired ? Icons.timer_off_outlined : Icons.timer_outlined,
                color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(color: color, fontSize: 12),
                children: [
                  TextSpan(
                    text: isExpired
                        ? (widget.isAutomatedPayments
                            ? 'Your slot has been released. '
                            : 'Your card reservation has expired. ')
                        : (widget.isAutomatedPayments
                            ? 'Pay within '
                            : 'Collect within '),
                  ),
                  if (!isExpired)
                    TextSpan(
                      text: label,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  if (!isExpired)
                    TextSpan(
                      text: widget.isAutomatedPayments
                          ? ' or your slot will be released.'
                          : ' or your card reservation will be released.',
                    ),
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
    int currentStep = 1;
    String statusTitle = 'Request Submitted';
    String statusDesc = 'Your request has been recorded and submitted.';

    if (request.status == CardRequestStatus.pendingApproval) {
      currentStep = 1;
      statusTitle = 'Awaiting Household Approval';
      statusDesc =
          'Your request requires approval by the principal resident before fee settlement.';
    } else if (request.status == CardRequestStatus.pendingPayment) {
      currentStep = 2;
      statusTitle = 'Awaiting Fee Settlement';
      statusDesc =
          'Your card request is approved! Please complete the processing fee payment to send this card for encoding.';
    } else if (request.status == CardRequestStatus.paid) {
      currentStep = 3;
      statusTitle = 'Encoding & Preparation';
      statusDesc =
          'Payment received! Estate management is currently encoding and preparing your physical NFC card.';
    } else if (request.status == CardRequestStatus.issued) {
      currentStep = 4;
      statusTitle = 'Card Active & Issued';
      statusDesc = 'Your access card is active and ready for use at estate gates.';
    }

    final steps = [
      const _StepData(title: 'Requested', subtitle: 'Submitted', icon: Icons.assignment_turned_in_outlined),
      const _StepData(title: 'Payment', subtitle: 'Settlement', icon: Icons.account_balance_wallet_outlined),
      const _StepData(title: 'Encoding', subtitle: 'Preparation', icon: Icons.nfc_outlined),
      const _StepData(title: 'Issued', subtitle: 'Active Card', icon: Icons.verified_outlined),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _kBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PROCESSING PROGRESS',
                style: TextStyle(
                  fontSize: 10.rf,
                  fontWeight: FontWeight.w800,
                  color: Colors.grey.shade500,
                  letterSpacing: 0.8,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Step $currentStep of ${steps.length}',
                  style: TextStyle(
                    fontSize: 10.rf,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Stepper Node Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < steps.length; i++) ...[
                Expanded(
                  child: _buildStepNode(
                    stepIndex: i + 1,
                    data: steps[i],
                    isCompleted: i + 1 < currentStep,
                    isActive: i + 1 == currentStep,
                  ),
                ),
                if (i < steps.length - 1)
                  _buildStepConnector(isCompleted: i + 1 < currentStep),
              ],
            ],
          ),

          const SizedBox(height: 16),

          // Live Callout Box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        statusTitle,
                        style: TextStyle(
                          fontSize: 12.rf,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        statusDesc,
                        style: TextStyle(
                          fontSize: 10.rf,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepNode({
    required int stepIndex,
    required _StepData data,
    required bool isCompleted,
    required bool isActive,
  }) {
    final Color nodeColor = isCompleted
        ? _kGreen
        : isActive
            ? AppColors.primary
            : Colors.grey.shade300;

    return Column(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted
                ? _kGreen
                : isActive
                    ? AppColors.primary.withValues(alpha: 0.15)
                    : Colors.grey.shade100,
            border: Border.all(
              color: nodeColor,
              width: isActive ? 2.5 : 1.5,
            ),
          ),
          child: Center(
            child: Icon(
              isCompleted ? Icons.check_rounded : data.icon,
              size: 18,
              color: isCompleted
                  ? Colors.white
                  : isActive
                      ? AppColors.primary
                      : Colors.grey.shade400,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          data.title,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10.rf,
            fontWeight: isActive || isCompleted ? FontWeight.bold : FontWeight.w500,
            color: isActive
                ? AppColors.primary
                : isCompleted
                    ? _kGreen
                    : Colors.grey.shade500,
          ),
        ),
      ],
    );
  }

  Widget _buildStepConnector({required bool isCompleted}) {
    return Container(
      width: 24,
      height: 2,
      margin: const EdgeInsets.only(top: 18),
      color: isCompleted ? _kGreen : Colors.grey.shade200,
    );
  }
}

class _StepData {
  final String title;
  final String subtitle;
  final IconData icon;

  const _StepData({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

class _CardRequestModalContent extends StatefulWidget {
  final String targetName;
  final String targetType;
  final String? imageUrl;
  final String cardPriceLabel;
  final bool isSelf;
  final AccessCardsController controller;
  final Future<void> Function() onConfirm;

  const _CardRequestModalContent({
    required this.targetName,
    required this.targetType,
    this.imageUrl,
    required this.cardPriceLabel,
    required this.isSelf,
    required this.controller,
    required this.onConfirm,
  });

  @override
  State<_CardRequestModalContent> createState() =>
      __CardRequestModalContentState();
}

class __CardRequestModalContentState extends State<_CardRequestModalContent> {
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    final isMemberSelf = widget.isSelf && widget.targetType == 'member';
    final isLoading = widget.controller.isLoading || _isSubmitting;

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.bgBase,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Header title
                Text(
                  'REQUEST ACCESS CARD',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.rf,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Confirm your card request',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 9.rf,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),

                // Compact cardholder info row
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: AppColors.primary.withValues(alpha: 0.1),
                          image: widget.imageUrl != null && widget.imageUrl!.isNotEmpty
                              ? DecorationImage(
                                  image: NetworkImage(widget.imageUrl!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: (widget.imageUrl == null || widget.imageUrl!.isEmpty)
                            ? Icon(Icons.person_rounded,
                                color: AppColors.primary, size: 24)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.targetName,
                              style: TextStyle(
                                fontSize: 12.rf,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.targetType[0].toUpperCase() + widget.targetType.substring(1),
                              style: TextStyle(
                                fontSize: 9.rf,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withValues(alpha: 0.1),
                        ),
                        child: Icon(Icons.nfc_rounded,
                            color: AppColors.primary, size: 20),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Member Info Notice OR Processing Fee Container
                if (isMemberSelf)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: Colors.grey.shade700,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Your request will be sent to the principal for approval before your card will be sent.',
                            style: TextStyle(
                              fontSize: 9.5.rf,
                              color: Colors.grey.shade700,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  // Processing Fee Container
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary.withValues(alpha: 0.1),
                              ),
                              child: Icon(Icons.receipt_long_rounded, color: AppColors.primary, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Processing Fee',
                                  style: TextStyle(
                                    fontSize: 11.rf,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Generated upon confirmation',
                                  style: TextStyle(
                                    fontSize: 8.5.rf,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Text(
                          widget.cardPriceLabel,
                          style: TextStyle(
                            fontSize: 15.rf,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),

                // Submit Button
                AppButton.solid(
                  text: 'Confirm Request',
                  icon: isLoading ? null : const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 18),
                  isLoading: isLoading,
                  onPressed: isLoading
                      ? null
                      : () async {
                          setState(() => _isSubmitting = true);
                          try {
                            await widget.onConfirm();
                          } finally {
                            if (mounted) setState(() => _isSubmitting = false);
                          }
                          if (context.mounted) Navigator.pop(context);
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
