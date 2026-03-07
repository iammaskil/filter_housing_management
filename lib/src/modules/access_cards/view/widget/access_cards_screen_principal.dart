import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/access_card_request.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/state/access_cards_state.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../../common/model/dependent.dart';
import '../../../../common/model/estate_user.dart';
import '../../../estate/provider/user_provider.dart';
import 'access_card_visual.dart';

// ── Design Tokens ──────────────────────────────────────────────────────────────

class _DS {
  // Core palette
  static const bgBase = Color(0xFFF7F8FC);
  static const surface = Colors.white;
  static const navy = Color(0xFF0D1B2A);
  static const navyMid = Color(0xFF1E3448);
  static const accent = Color(0xFF2563EB); // royal blue accent
  static const accentLight = Color(0xFFEFF4FF);
  static const gold = Color(0xFFD4A843);

  // Status
  static const statusActive = Color(0xFF059669);
  static const statusPending = Color(0xFFF59E0B);
  static const statusBlocked = Color(0xFFDC2626);
  static const statusProcessing = Color(0xFF2563EB);

  // Neutral
  static const textPrimary = Color(0xFF0D1B2A);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted = Color(0xFFADB8C7);
  static const border = Color(0xFFE8EDF4);
  static const divider = Color(0xFFF1F4F9);

  // Shadows
  static List<BoxShadow> cardShadow = [
    BoxShadow(color: const Color(0xFF0D1B2A).withOpacity(0.06), blurRadius: 20, offset: const Offset(0, 6)),
    BoxShadow(color: const Color(0xFF0D1B2A).withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 2)),
  ];

  static List<BoxShadow> subtleShadow = [
    BoxShadow(color: const Color(0xFF0D1B2A).withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4)),
  ];

  // Radius
  static const radius = 16.0;
  static const radiusLg = 20.0;
}

// ── Main Screen ────────────────────────────────────────────────────────────────

class AccessCardsScreen extends ConsumerWidget {
  const AccessCardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dependentsAsync = ref.watch(dependentsProvider);
    final unitMembersAsync = ref.watch(unitMembersProvider);
    final pendingApprovalsAsync = ref.watch(memberPendingRequestsProvider);
    final blacklistedCardsAsync = ref.watch(blacklistedCardsProvider);

    return Scaffold(
      backgroundColor: _DS.bgBase,
      appBar: _buildAppBar(context),
      body: SafeArea(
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
                            _SectionHeader(
                              title: 'Pending Approvals',
                              badgeCount: requests.length,
                            ),
                            SizedBox(height: 1.5.h),
                            ...requests.map((r) => _PendingApprovalTile(request: r)),
                          ],
                        );
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),

                    // ── Members ────────────────────────────────
                    SizedBox(height: 3.5.h),
                    const _SectionHeader(title: 'Members'),
                    SizedBox(height: 1.5.h),
                    unitMembersAsync.when(
                      data: (members) {
                        if (members.isEmpty) return _buildEmptyState('No unit members found', Icons.group_outlined);
                        return ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: members.length,
                          separatorBuilder: (_, __) => SizedBox(height: 1.h),
                          itemBuilder: (_, i) => _MemberListTile(member: members[i]),
                        );
                      },
                      loading: () => _buildLoader(),
                      error: (err, _) => _buildError('$err'),
                    ),

                    // ── Dependents ─────────────────────────────
                    SizedBox(height: 3.5.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const _SectionHeader(title: 'Dependents'),
                        _AddDependentButton(onTap: () => context.push('/add-dependent')),
                      ],
                    ),
                    SizedBox(height: 1.5.h),
                    dependentsAsync.when(
                      data: (dependents) {
                        if (dependents.isEmpty) return _buildEmptyState('No dependents added yet', Icons.family_restroom_outlined);
                        return ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: dependents.length,
                          separatorBuilder: (_, __) => SizedBox(height: 1.h),
                          itemBuilder: (_, i) => _DependentListTile(dependent: dependents[i]),
                        );
                      },
                      loading: () => _buildLoader(),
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
                            const _SectionHeader(title: 'Blacklisted Cards'),
                            SizedBox(height: 1.5.h),
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: cards.length,
                              separatorBuilder: (_, __) => SizedBox(height: 1.h),
                              itemBuilder: (_, i) => _BlacklistedCardTile(card: cards[i]),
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
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: _DS.bgBase,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleSpacing: 0,
      title: Column(
        children: [
          Text(
            'ACCESS CARDS',
            style: AppTextStyles.cardTitle.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 12.sp,
              color: _DS.textPrimary,
              letterSpacing: 2.5,
            ),
          ),
          Text(
            'Management',
            style: TextStyle(
              fontSize: 9.sp,
              color: _DS.textSecondary,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
      leading: Padding(
        padding: EdgeInsets.only(left: 3.w),
        child: _CircleIconButton(
          icon: Icons.arrow_back_ios_new_rounded,
          onTap: () => context.pop(),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 5.h),
      decoration: BoxDecoration(
        color: _DS.surface,
        borderRadius: BorderRadius.circular(_DS.radiusLg),
        border: Border.all(color: _DS.border),
        boxShadow: _DS.subtleShadow,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 14.w,
            height: 14.w,
            decoration: BoxDecoration(
              color: _DS.bgBase,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: _DS.textMuted, size: 6.w),
          ),
          SizedBox(height: 2.h),
          Text(
            message,
            style: TextStyle(
              color: _DS.textMuted,
              fontSize: 10.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoader() => Padding(
        padding: EdgeInsets.symmetric(vertical: 4.h),
        child: Center(
          child: SizedBox(
            width: 5.w,
            height: 5.w,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
        ),
      );

  Widget _buildError(String err) => Padding(
        padding: EdgeInsets.symmetric(vertical: 2.h),
        child: Text('Error: $err', style: TextStyle(color: _DS.statusBlocked, fontSize: 10.sp)),
      );
}

// ── Shared Components ──────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final int? badgeCount;
  const _SectionHeader({required this.title, this.badgeCount});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 3, height: 16, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2))),
        SizedBox(width: 2.w),
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.sp,
            color: _DS.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        if (badgeCount != null && badgeCount! > 0) ...[
          SizedBox(width: 2.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.3.h),
            decoration: BoxDecoration(
              color: _DS.statusBlocked,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              badgeCount.toString(),
              style: TextStyle(color: Colors.white, fontSize: 9.sp, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ],
    );
  }
}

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
          color: _DS.surface,
          shape: BoxShape.circle,
          border: Border.all(color: _DS.border),
          boxShadow: _DS.subtleShadow,
        ),
        child: Icon(icon, color: _DS.textPrimary, size: 4.w),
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
                fontSize: 10.sp,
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
  final double dotSize;
  final double fontSize;

  const _StatusChip({
    required this.color,
    required this.text,
    this.dotSize = 7,
    this.fontSize = 10,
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
          Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          SizedBox(width: 1.5.w),
          Text(
            text,
            style: TextStyle(color: color, fontSize: fontSize.sp, fontWeight: FontWeight.w600),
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
  ConsumerState<_PrincipalCardsCarousel> createState() => _PrincipalCardsCarouselState();
}

class _PrincipalCardsCarouselState extends ConsumerState<_PrincipalCardsCarousel> {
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
                          isBlocked: (card.status == CardRequestStatus.issued && !card.isActive),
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
                  dotColor: _DS.border,
                  dotHeight: 5,
                  dotWidth: 5,
                  expansionFactor: 3.5,
                ),
              ),
            SizedBox(height: 0.5.h),
          ],
        );
      },
      loading: () => SizedBox(
        height: 26.h,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
      ),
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
            color: _DS.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary.withOpacity(0.2)),
            boxShadow: _DS.cardShadow,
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
                        boxShadow: [
                          BoxShadow(color: AppColors.primary.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 6)),
                        ],
                      ),
                      child: Icon(Icons.add_rounded, color: Colors.white, size: 7.w),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Request Access Card',
                      style: TextStyle(
                        color: _DS.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.sp,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 0.5.h),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.4.h),
                      decoration: BoxDecoration(
                        color: _DS.gold.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _DS.gold.withOpacity(0.3)),
                      ),
                      child: Text(
                        '₦5,000 Processing Fee',
                        style: TextStyle(
                          color: _DS.gold,
                          fontWeight: FontWeight.w600,
                          fontSize: 9.5.sp,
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
        color: _DS.surface,
        borderRadius: BorderRadius.circular(_DS.radius),
        border: Border.all(color: const Color(0xFFFEF3C7)),
        boxShadow: _DS.subtleShadow,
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
          child: Icon(Icons.pending_actions_rounded, color: _DS.statusPending, size: 5.w),
        ),
        title: Text(
          request.targetName,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.sp, color: _DS.textPrimary),
        ),
        subtitle: Padding(
          padding: EdgeInsets.only(top: 0.3.h),
          child: Text(
            'Requesting access card approval',
            style: TextStyle(color: _DS.textSecondary, fontSize: 10.sp),
          ),
        ),
        trailing: _StatusChip(color: _DS.statusPending, text: 'Review', fontSize: 9),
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
        color: _DS.surface,
        borderRadius: BorderRadius.circular(_DS.radius),
        border: Border.all(color: _DS.border),
        boxShadow: _DS.subtleShadow,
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
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.sp, color: _DS.textPrimary),
        ),
        subtitle: Padding(
          padding: EdgeInsets.only(top: 0.4.h),
          child: _buildStatusChip(activeCard, member.restrictedByPrincipal),
        ),
        trailing: Container(
          width: 7.w,
          height: 7.w,
          decoration: BoxDecoration(shape: BoxShape.circle, color: _DS.bgBase),
          child: Icon(Icons.chevron_right_rounded, color: _DS.textMuted, size: 4.w),
        ),
      ),
    );
  }

  Widget _buildStatusChip(AccessCardRequest? request, bool principalRestricted) {
    if (request == null) {
      return _StatusChip(color: _DS.textMuted, text: 'No Card', fontSize: 9);
    }
    final isBlocked = principalRestricted || (request.status == CardRequestStatus.issued && !request.isActive);
    if (isBlocked) return _StatusChip(color: _DS.statusBlocked, text: 'Blocked', fontSize: 9);
    switch (request.status) {
      case CardRequestStatus.pendingApproval:
      case CardRequestStatus.pendingPayment:
        return _StatusChip(color: _DS.statusPending, text: 'Pending', fontSize: 9);
      case CardRequestStatus.paid:
        return _StatusChip(color: _DS.statusProcessing, text: 'Processing', fontSize: 9);
      case CardRequestStatus.issued:
        return _StatusChip(color: _DS.statusActive, text: 'Active', fontSize: 9);
      default:
        return _StatusChip(color: _DS.textMuted, text: 'Unknown', fontSize: 9);
    }
  }
}

// ── Dependent Tile ─────────────────────────────────────────────────────────────

class _DependentListTile extends ConsumerWidget {
  final Dependent dependent;
  const _DependentListTile({required this.dependent});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeCard = ref.watch(cardRequestForTargetProvider(dependent.id));

    return Container(
      decoration: BoxDecoration(
        color: _DS.surface,
        borderRadius: BorderRadius.circular(_DS.radius),
        border: Border.all(color: _DS.border),
        boxShadow: _DS.subtleShadow,
      ),
      child: ListTile(
        onTap: () => context.push('/card-detail', extra: {
          'targetId': dependent.id,
          'targetName': dependent.name,
          'targetType': 'dependent',
          'imageUrl': dependent.imageUrl,
          'requestId': activeCard?.id,
        }),
        contentPadding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 0.8.h),
        leading: _Avatar(imageUrl: dependent.imageUrl, name: dependent.name),
        title: Text(
          dependent.name,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.sp, color: _DS.textPrimary),
        ),
        subtitle: Padding(
          padding: EdgeInsets.only(top: 0.3.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dependent.role, style: TextStyle(color: _DS.textSecondary, fontSize: 10.sp)),
              SizedBox(height: 0.5.h),
              _buildStatusChip(activeCard, dependent.isRestricted),
            ],
          ),
        ),
        trailing: Container(
          width: 7.w,
          height: 7.w,
          decoration: BoxDecoration(shape: BoxShape.circle, color: _DS.bgBase),
          child: Icon(Icons.chevron_right_rounded, color: _DS.textMuted, size: 4.w),
        ),
      ),
    );
  }

  Widget _buildStatusChip(AccessCardRequest? request, bool isRestricted) {
    if (request == null) return _StatusChip(color: _DS.textMuted, text: 'No Card', fontSize: 9, dotSize: 6);
    final isBlocked = isRestricted || (request.status == CardRequestStatus.issued && !request.isActive);
    if (isBlocked) return _StatusChip(color: _DS.statusBlocked, text: 'Blocked', fontSize: 9, dotSize: 6);
    switch (request.status) {
      case CardRequestStatus.pendingPayment:
        return _StatusChip(color: _DS.statusPending, text: 'Pending Payment', fontSize: 9, dotSize: 6);
      case CardRequestStatus.paid:
        return _StatusChip(color: _DS.statusProcessing, text: 'Processing', fontSize: 9, dotSize: 6);
      case CardRequestStatus.issued:
        return _StatusChip(color: _DS.statusActive, text: 'Active', fontSize: 9, dotSize: 6);
      default:
        return _StatusChip(color: _DS.textMuted, text: 'Unknown', fontSize: 9, dotSize: 6);
    }
  }
}

// ── Blacklisted Tile ───────────────────────────────────────────────────────────

class _BlacklistedCardTile extends StatelessWidget {
  final AccessCardRequest card;
  const _BlacklistedCardTile({required this.card});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _DS.surface,
        borderRadius: BorderRadius.circular(_DS.radius),
        border: Border.all(color: const Color(0xFFFEE2E2)),
        boxShadow: _DS.subtleShadow,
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
          child: Icon(Icons.block_rounded, color: _DS.statusBlocked, size: 5.w),
        ),
        title: Text(
          card.targetName,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.sp, color: _DS.textPrimary),
        ),
        subtitle: Padding(
          padding: EdgeInsets.only(top: 0.3.h),
          child: Text('Permanently prohibited', style: TextStyle(color: _DS.textSecondary, fontSize: 10.sp)),
        ),
        trailing: Container(
          width: 7.w,
          height: 7.w,
          decoration: BoxDecoration(shape: BoxShape.circle, color: _DS.bgBase),
          child: Icon(Icons.chevron_right_rounded, color: _DS.textMuted, size: 4.w),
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
    final initials = name.trim().split(' ').take(2).map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').join();

    return Container(
      width: 10.w,
      height: 10.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primaryLight,
        border: Border.all(color: _DS.border, width: 1.5),
        image: hasImage ? DecorationImage(image: NetworkImage(imageUrl!), fit: BoxFit.cover) : null,
      ),
      child: !hasImage
          ? Center(
              child: Text(
                initials,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : null,
    );
  }
}