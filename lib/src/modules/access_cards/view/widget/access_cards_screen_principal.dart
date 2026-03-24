import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/access_card_request.dart';

import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/state/access_cards_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import 'package:filter_housing_management_app/src/modules/access_cards/controller/access_cards_controller.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../../../common/model/dependent.dart';
import '../../../../common/model/estate_user.dart';
import '../../../estate/provider/user_provider.dart';
import 'access_card_visual.dart';

// ── Main Screen ────────────────────────────────────────────────────────────────

class AccessCardsScreen extends ConsumerWidget {
  const AccessCardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dependentsAsync = ref.watch(dependentsProvider);
    final unitMembersAsync = ref.watch(unitMembersProvider);
    final pendingApprovalsAsync = ref.watch(memberPendingRequestsProvider);
    final blacklistedCardsAsync = ref.watch(blacklistedCardsProvider);
    final isMember = ref.read(isMemberProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(title: 'ACCESS CARDS', subtitle: 'Management'),
      body: SafeArea(
        child: FeatureAccessGuard(
          feature: FeatureName.accessCards,
          isMember: isMember,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Carousel ─────────────────────────────────────
                const _PrincipalCardsCarousel(),

                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Pending Approvals ──────────────────────
                      pendingApprovalsAsync.when(
                        data: (requests) {
                          if (requests.isEmpty) return const SizedBox.shrink();
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(height: 3.5.h),
                              SectionLabel(
                                title: 'Pending Approvals',
                                badgeCount: requests.length,
                              ),
                              SizedBox(height: 1.5.h),
                              ...requests
                                  .map((r) => _PendingApprovalTile(request: r)),
                            ],
                          );
                        },
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                      ),

                      // ── Members ────────────────────────────────
                      SizedBox(height: 3.5.h),
                      const SectionLabel(title: 'Members'),
                      SizedBox(height: 1.5.h),
                      unitMembersAsync.when(
                        data: (members) {
                          if (members.isEmpty) {
                            return _buildEmptyState(
                                'No unit members found', Icons.group_outlined);
                          }
                          return ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: members.length,
                            separatorBuilder: (_, __) => SizedBox(height: 1.h),
                            itemBuilder: (_, i) =>
                                _MemberListTile(member: members[i]),
                          );
                        },
                        loading: () => const ShimmerTileList(count: 3),
                        error: (err, _) => _buildError('$err'),
                      ),

                      // ── Dependents ─────────────────────────────
                      SizedBox(height: 3.5.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const SectionLabel(title: 'Dependents'),
                          _AddDependentButton(
                              onTap: () => context.push('/add-dependent')),
                        ],
                      ),
                      SizedBox(height: 1.5.h),
                      dependentsAsync.when(
                        data: (dependents) {
                          if (dependents.isEmpty) {
                            return _buildEmptyState('No dependents added yet',
                                Icons.family_restroom_outlined);
                          }
                          return ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: dependents.length,
                            separatorBuilder: (_, __) => SizedBox(height: 1.h),
                            itemBuilder: (_, i) =>
                                _DependentListTile(dependent: dependents[i]),
                          );
                        },
                        loading: () => const ShimmerTileList(count: 2),
                        error: (err, _) => _buildError('$err'),
                      ),

                      // ── Blacklisted Cards ──────────────────────
                      SizedBox(height: 1.5.h),
                      blacklistedCardsAsync.when(
                        data: (cards) {
                          if (cards.isEmpty) return const SizedBox.shrink();
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(height: 2.h),
                              const SectionLabel(title: 'Blacklisted Cards'),
                              SizedBox(height: 1.5.h),
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: cards.length,
                                separatorBuilder: (_, __) =>
                                    SizedBox(height: 1.h),
                                itemBuilder: (_, i) =>
                                    _BlacklistedCardTile(card: cards[i]),
                              ),
                            ],
                          );
                        },
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                      ),

                      SizedBox(height: 5.h),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 5.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 14.w,
            height: 14.w,
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.textMuted, size: 6.w),
          ),
          SizedBox(height: 2.h),
          Text(
            message,
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 10.rf,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String err) => Padding(
        padding: EdgeInsets.symmetric(vertical: 2.h),
        child: Text('Error: $err',
            style: TextStyle(color: AppColors.statusBlocked, fontSize: 10.rf)),
      );
}

// ── Shared Components ──────────────────────────────────────────────────────────

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 9.w,
        height: 9.w,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: AppColors.textPrimary, size: 4.w),
      ),
    );
  }
}

class _AddDependentButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddDependentButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.8.h),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, color: AppColors.primary, size: 4.w),
            SizedBox(width: 1.w),
            Text(
              'Add Dependent',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 7.rf,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Status Chip ────────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  final Color color;
  final String text;
  final double? dotSize;
  final double fontSize;

  const _StatusChip({
    required this.color,
    required this.text,
    this.fontSize = 9,
    this.dotSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotSize != null) ...[
            Container(
              width: dotSize,
              height: dotSize,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            ),
            SizedBox(width: 1.5.w),
          ],
          Text(
            text,
            style: TextStyle(
                color: color,
                fontSize: fontSize.rf,
                fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

// ── Carousel ───────────────────────────────────────────────────────────────────

class _PrincipalCardsCarousel extends ConsumerStatefulWidget {
  const _PrincipalCardsCarousel();

  @override
  ConsumerState<_PrincipalCardsCarousel> createState() =>
      _PrincipalCardsCarouselState();
}

class _PrincipalCardsCarouselState
    extends ConsumerState<_PrincipalCardsCarousel> {
  final PageController _pageController = PageController(viewportFraction: 0.87);

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProvider).user.value;
    if (user == null) return const SizedBox.shrink();

    final cardsAsync = ref.watch(principalCardsProvider);

    return cardsAsync.when(
      data: (cards) {
        final itemCount = cards.length + 1;

        return Column(
          children: [
            SizedBox(
              height: 26.h,
              child: PageView.builder(
                controller: _pageController,
                itemCount: itemCount,
                itemBuilder: (context, index) {
                  if (index == cards.length) return _buildAddCardSlide(context);

                  final card = cards[index];
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: 1.5.w),
                    child: GestureDetector(
                      onTap: () => context.push('/card-detail', extra: {
                        'targetId': user.uid,
                        'targetName': user.name,
                        'targetType': 'principal',
                        'imageUrl': user.imageUrl,
                        'requestId': card.id,
                      }),
                      child: Hero(
                        tag: 'card_visual_${card.id}',
                        child: AccessCardVisual(
                          request: card,
                          targetName: user.name,
                          targetType: 'principal',
                          imageUrl: user.imageUrl,
                          isBlocked: (card.status == CardRequestStatus.issued &&
                              !card.isActive),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 2.h),
            if (itemCount > 1)
              SmoothPageIndicator(
                controller: _pageController,
                count: itemCount,
                effect: ExpandingDotsEffect(
                  activeDotColor: AppColors.primary,
                  dotColor: AppColors.border,
                  dotHeight: 5,
                  dotWidth: 5,
                  expansionFactor: 3.5,
                ),
              ),
            SizedBox(height: 0.5.h),
          ],
        );
      },
      loading: () => const ShimmerCardCarousel(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildAddCardSlide(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 1.5.w),
      child: GestureDetector(
        onTap: () => context.push('/card-request'),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary.withOpacity(0.2)),
          ),
          child: Stack(
            children: [
              // Subtle grid decoration
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: CustomPaint(painter: _GridPatternPainter()),
                ),
              ),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 14.w,
                      height: 14.w,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.add_rounded,
                          color: Colors.white, size: 7.w),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Request Access Card',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.rf,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 0.5.h),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 3.w, vertical: 0.4.h),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border:
                            Border.all(color: AppColors.gold.withOpacity(0.3)),
                      ),
                      child: Text(
                        '₦5,000 Processing Fee',
                        style: TextStyle(
                          color: AppColors.gold,
                          fontWeight: FontWeight.w600,
                          fontSize: 9.5.rf,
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
}

// ── Grid Decoration Painter ────────────────────────────────────────────────────

class _GridPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2563EB).withOpacity(0.04)
      ..strokeWidth = 0.8;

    const step = 24.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPatternPainter oldDelegate) => false;
}

// ── Pending Approval Tile ──────────────────────────────────────────────────────

class _PendingApprovalTile extends StatelessWidget {
  final AccessCardRequest request;
  const _PendingApprovalTile({required this.request});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 1.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: const Color(0xFFFEF3C7)),
      ),
      child: ListTile(
        onTap: () => context.push('/card-detail', extra: {
          'targetId': request.targetId,
          'targetName': request.targetName,
          'targetType': request.targetType,
          'imageUrl': null,
          'requestId': request.id,
        }),
        contentPadding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 0.8.h),
        leading: Container(
          width: 10.w,
          height: 10.w,
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.pending_actions_rounded,
              color: AppColors.statusPending, size: 5.w),
        ),
        title: Text(
          request.targetName,
          style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12.rf,
              color: AppColors.textPrimary),
        ),
        subtitle: Padding(
          padding: EdgeInsets.only(top: 0.3.h),
          child: Text(
            'Requesting access card approval',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 10.rf),
          ),
        ),
        trailing: _StatusChip(
          color: AppColors.statusPending,
          text: 'Review',
          fontSize: 9,
        ),
      ),
    );
  }
}

// ── Member Tile ────────────────────────────────────────────────────────────────

class _MemberListTile extends ConsumerWidget {
  final EstateUser member;
  const _MemberListTile({required this.member});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeCard = ref.watch(cardRequestForTargetProvider(member.uid));

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: AppColors.border),
        //
      ),
      child: ListTile(
        onTap: () => context.push('/card-detail', extra: {
          'targetId': member.uid,
          'targetName': member.name,
          'targetType': 'member',
          'imageUrl': member.imageUrl,
          'requestId': activeCard?.id,
        }),
        contentPadding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 0.8.h),
        leading: _Avatar(imageUrl: member.imageUrl, name: member.name),
        title: Text(
          member.name,
          style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 10.rf,
              letterSpacing: 0.5,
              color: AppColors.textPrimary),
        ),
        // subtitle: Padding(
        //   padding: EdgeInsets.only(top: 1.5.h),
        //   // child: _buildStatusChip(activeCard, member.restrictedByPrincipal),
        // ),
        trailing: Container(
          width: 9.w,
          height: 9.w,
          decoration:
              BoxDecoration(shape: BoxShape.circle, color: AppColors.bgBase),
          child: Icon(Icons.chevron_right_rounded,
              color: AppColors.textMuted, size: 6.w),
        ),
      ),
    );
  }

  // Widget _buildStatusChip(
  //     AccessCardRequest? request, bool principalRestricted) {
  //   if (request == null) {
  //     return _StatusChip(
  //         color: AppColors.textMuted, text: 'No Card', fontSize: 9);
  //   }
  //   final isBlocked = principalRestricted ||
  //       (request.status == CardRequestStatus.issued && !request.isActive);
  //   if (isBlocked)
  //     return _StatusChip(
  //       color: AppColors.statusBlocked,
  //       text: 'Blocked',
  //     );
  //   switch (request.status) {
  //     case CardRequestStatus.pendingApproval:
  //     case CardRequestStatus.pendingPayment:
  //       return _StatusChip(
  //         color: AppColors.statusPending,
  //         text: 'Pending',
  //       );
  //     case CardRequestStatus.paid:
  //       return _StatusChip(
  //         color: AppColors.statusProcessing,
  //         text: 'Processing',
  //       );
  //     case CardRequestStatus.issued:
  //       return _StatusChip(
  //         color: AppColors.statusActive,
  //         text: 'Active',
  //       );
  //     default:
  //       return _StatusChip(
  //         color: AppColors.textMuted,
  //         text: 'Unknown',
  //       );
  //   }
  // }
}

// ── Dependent Tile ─────────────────────────────────────────────────────────────

class _DependentListTile extends ConsumerWidget {
  final Dependent dependent;
  const _DependentListTile({required this.dependent});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeCard = ref.watch(cardRequestForTargetProvider(dependent.id));

    return Slidable(
      key: ValueKey(dependent.id),
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (context) => _handleDelete(context, ref, activeCard),
            backgroundColor: AppColors.statusBlocked,
            foregroundColor: Colors.white,
            icon: Icons.delete_rounded,
            label: 'Delete',
            borderRadius: BorderRadius.circular(AppColors.radius),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppColors.radius),
          border: Border.all(color: AppColors.border),
          //
        ),
        child: ListTile(
          onTap: () => context.push('/card-detail', extra: {
            'targetId': dependent.id,
            'targetName': dependent.name,
            'targetType': 'dependent',
            'imageUrl': dependent.imageUrl,
            'requestId': activeCard?.id,
          }),
          contentPadding: EdgeInsets.symmetric(
            horizontal: 4.w,
          ),
          leading: _Avatar(imageUrl: dependent.imageUrl, name: dependent.name),
          title: Text(
            dependent.name,
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 10.rf,
                color: AppColors.textPrimary,
                letterSpacing: 0.5),
          ),
          // subtitle: Column(
          //   crossAxisAlignment: CrossAxisAlignment.start,
          //   children: [
          //     Text(dependent.role,
          //         style: TextStyle(
          //             color: AppColors.textSecondary, fontSize: 8.rf)),
          //     // SizedBox(height: 0.5.h),
          //     // _buildStatusChip(activeCard, dependent.isRestricted),
          //   ],
          // ),
          subtitle: Text(dependent.role,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 8.rf)),
          trailing: Container(
            width: 7.w,
            height: 7.w,
            decoration:
                BoxDecoration(shape: BoxShape.circle, color: AppColors.bgBase),
            child: Icon(Icons.chevron_right_rounded,
                color: AppColors.textMuted, size: 4.w),
          ),
        ),
      ),
    );
  }

  void _handleDelete(
    BuildContext context,
    WidgetRef ref,
    AccessCardRequest? activeCard,
  ) async {
    final hasActiveOrPendingCard = activeCard != null &&
        (activeCard.status == CardRequestStatus.issued ||
            activeCard.status == CardRequestStatus.pendingApproval ||
            activeCard.status == CardRequestStatus.pendingPayment ||
            activeCard.status == CardRequestStatus.approved ||
            activeCard.status == CardRequestStatus.paid);

    if (hasActiveOrPendingCard) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: AppColors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: EdgeInsets.all(5.w),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // Warning icon bubble
              Container(
                width: 14.w,
                height: 14.w,
                decoration: BoxDecoration(
                  color: AppColors.amberLight,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.amber.withOpacity(0.35), width: 1.5),
                ),
                child: Icon(Icons.warning_amber_rounded,
                    size: 6.5.w, color: AppColors.amber),
              ),
              SizedBox(height: 2.h),

              Text('Active card found',
                  style: TextStyle(
                      fontSize: 15.rf,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
              SizedBox(height: 0.8.h),
              Text(
                '${dependent.name} has an active or pending access card. '
                'Proceeding will blacklist the card and remove the dependent.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 11.rf,
                    color: AppColors.textSecondary,
                    height: 1.55),
              ),

              SizedBox(height: 1.5.h),

              // Consequence note
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(3.w),
                decoration: BoxDecoration(
                  color: AppColors.statusErrorLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.statusError.withOpacity(0.25)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.block_rounded,
                        size: 3.5.w, color: AppColors.statusError),
                    SizedBox(width: 2.w),
                    Expanded(
                      child: Text(
                        'This action cannot be undone. The card will be permanently blacklisted.',
                        style: TextStyle(
                            fontSize: 10.rf,
                            color: AppColors.statusError,
                            height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 3.h),

              Row(children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx, false),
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
                                fontSize: 12.rf,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary)),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx, true),
                    child: Container(
                      height: 5.5.h,
                      decoration: BoxDecoration(
                        color: AppColors.statusError,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.statusError.withOpacity(0.28),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          )
                        ],
                      ),
                      child: Center(
                        child: Text('Blacklist & delete',
                            style: TextStyle(
                                fontSize: 12.rf,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                      ),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      );

      if (confirm == true) {
        final controller = ref.read(accessCardsControllerProvider);
        await controller.blacklistCard(activeCard.id);
        await controller.deleteDependent(dependent.id);
      }
    } else {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: AppColors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: EdgeInsets.all(5.w),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // Delete icon bubble
              Container(
                width: 14.w,
                height: 14.w,
                decoration: BoxDecoration(
                  color: AppColors.statusErrorLight,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.statusError.withOpacity(0.25),
                      width: 1.5),
                ),
                child: Icon(Icons.person_remove_rounded,
                    size: 6.5.w, color: AppColors.statusError),
              ),
              SizedBox(height: 2.h),

              Text('Remove dependent',
                  style: TextStyle(
                      fontSize: 15.rf,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
              SizedBox(height: 0.8.h),
              Text(
                'Are you sure you want to remove ${dependent.name} from your household? This cannot be undone.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 11.rf,
                    color: AppColors.textSecondary,
                    height: 1.55),
              ),

              SizedBox(height: 3.h),

              Row(children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx, false),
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
                                fontSize: 12.rf,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary)),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx, true),
                    child: Container(
                      height: 5.5.h,
                      decoration: BoxDecoration(
                        color: AppColors.statusError,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.statusError.withOpacity(0.28),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          )
                        ],
                      ),
                      child: Center(
                        child: Text('Remove',
                            style: TextStyle(
                                fontSize: 12.rf,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                      ),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      );

      if (confirm == true) {
        await ref
            .read(accessCardsControllerProvider)
            .deleteDependent(dependent.id);
      }
    }
  }

  // Widget _buildStatusChip(AccessCardRequest? request, bool isRestricted) {
  //   if (request == null)
  //     return _StatusChip(
  //         color: AppColors.textMuted, text: 'No Card', fontSize: 9, dotSize: 6);
  //   final isBlocked = isRestricted ||
  //       (request.status == CardRequestStatus.issued && !request.isActive);
  //   if (isBlocked)
  //     return _StatusChip(
  //         color: AppColors.statusBlocked,
  //         text: 'Blocked',
  //         fontSize: 6,
  //         dotSize: 6);
  //   switch (request.status) {
  //     case CardRequestStatus.pendingPayment:
  //       return _StatusChip(
  //           color: AppColors.statusPending,
  //           text: 'Pending Payment',
  //           fontSize: 9,
  //           dotSize: 6);
  //     case CardRequestStatus.paid:
  //       return _StatusChip(
  //           color: AppColors.statusProcessing,
  //           text: 'Processing',
  //           fontSize: 9,
  //           dotSize: 6);
  //     case CardRequestStatus.issued:
  //       return _StatusChip(
  //           color: AppColors.statusActive,
  //           text: 'Active',
  //           fontSize: 9,
  //           dotSize: 6);
  //     default:
  //       return _StatusChip(
  //           color: AppColors.textMuted,
  //           text: 'Unknown',
  //           fontSize: 9,
  //           dotSize: 6);
  //   }
  // }
}

// ── Blacklisted Tile ───────────────────────────────────────────────────────────

class _BlacklistedCardTile extends StatelessWidget {
  final AccessCardRequest card;
  const _BlacklistedCardTile({required this.card});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: const Color(0xFFFEE2E2)),
      ),
      child: ListTile(
        onTap: () => context.push('/card-detail', extra: {
          'targetId': card.targetId,
          'targetName': card.targetName,
          'targetType': card.targetType,
          'imageUrl': null,
          'requestId': card.id,
        }),
        contentPadding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 0.8.h),
        leading: Container(
          width: 10.w,
          height: 10.w,
          decoration: const BoxDecoration(
            color: Color(0xFFFEE2E2),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.block_rounded,
              color: AppColors.statusBlocked, size: 5.w),
        ),
        title: Text(
          card.targetName,
          style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12.rf,
              color: AppColors.textPrimary),
        ),
        subtitle: Padding(
          padding: EdgeInsets.only(top: 0.3.h),
          child: Text('Permanently prohibited',
              style:
                  TextStyle(color: AppColors.textSecondary, fontSize: 10.rf)),
        ),
        trailing: Container(
          width: 7.w,
          height: 7.w,
          decoration:
              BoxDecoration(shape: BoxShape.circle, color: AppColors.bgBase),
          child: Icon(Icons.chevron_right_rounded,
              color: AppColors.textMuted, size: 4.w),
        ),
      ),
    );
  }
}

// ── Shared Avatar ──────────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  final String? imageUrl;
  final String name;
  const _Avatar({required this.name, this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;
    final initials = name
        .trim()
        .split(' ')
        .take(2)
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .join();

    return Container(
      width: 12.w,
      height: 12.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // color: AppColors.primaryLight,
        border: Border.all(color: AppColors.border, width: 1.5),
        image: hasImage
            ? DecorationImage(image: NetworkImage(imageUrl!), fit: BoxFit.cover)
            : null,
      ),
      child: !hasImage
          ? Center(
              child: Text(
                initials,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 9.rf,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : null,
    );
  }
}
