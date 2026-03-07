// ══════════════════════════════════════════════════════════════════════════════
// MY UNIT FEATURE — COMMENTED OUT
// To re-enable, uncomment everything below this banner.
// ══════════════════════════════════════════════════════════════════════════════

import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/circle_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/unit/controller/unit_controller.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart';
import 'package:sizer/sizer.dart';

// ── Design Tokens ──────────────────────────────────────────────────────────────

class _DS {
  static const bgBase = Color(0xFFF7F8FC);
  static const surface = Colors.white;
  static const navy = Color(0xFF0D1B2A);
  static const navyMid = Color(0xFF1E3A5F);
  static const accent = Color(0xFF2563EB);
  static const accentLight = Color(0xFFEFF4FF);
  static const textPrimary = Color(0xFF0D1B2A);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted = Color(0xFFADB8C7);
  static const border = Color(0xFFE8EDF4);
  static const statusActive = Color(0xFF059669);
  static const statusBlocked = Color(0xFFDC2626);
  static const amber = Color(0xFFF59E0B);
  static const amberLight = Color(0xFFFEF3C7);

  static List<BoxShadow> cardShadow = [
    BoxShadow(
        color: const Color(0xFF0D1B2A).withOpacity(0.07),
        blurRadius: 24,
        offset: const Offset(0, 8)),
    BoxShadow(
        color: const Color(0xFF0D1B2A).withOpacity(0.03),
        blurRadius: 6,
        offset: const Offset(0, 2)),
  ];
  static List<BoxShadow> subtleShadow = [
    BoxShadow(
        color: const Color(0xFF0D1B2A).withOpacity(0.04),
        blurRadius: 12,
        offset: const Offset(0, 4)),
  ];
}

// ── Screen ─────────────────────────────────────────────────────────────────────

class MyUnitScreen extends ConsumerWidget {
  const MyUnitScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(unitUserStreamProvider);
    final user = userAsync.value ?? ref.watch(userProvider).user.value;

    if (user == null) {
      return Scaffold(
        backgroundColor: _DS.bgBase,
        body: Center(
            child:
                CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
      );
    }

    final isMember = ref.watch(isMemberProvider);
    final isPrincipal = ref.watch(isPrincipalProvider);

    return Scaffold(
      backgroundColor: _DS.bgBase,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.5.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoBanner(),
              SizedBox(height: 3.h),
              if (isMember)
                _buildSubTenantView(context, ref, user)
              else if (isPrincipal)
                _buildPrincipalView(context, ref, user)
              else
                _buildStandaloneView(context, ref, user),
              SizedBox(height: 4.h),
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
      leading: Padding(
        padding: EdgeInsets.only(left: 3.w),
        child: CircleBackButton(onTap: () => Navigator.pop(context)),
      ),
      automaticallyImplyLeading: false,
      title: Column(
        children: [
          Text(
            'MY UNIT',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.sp,
              color: _DS.textPrimary,
              letterSpacing: 2.5,
            ),
          ),
          Text(
            'Unit Management',
            style: TextStyle(
              fontSize: 9.sp,
              color: _DS.textSecondary,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  // ── Principal View ──────────────────────────────────────────────────────────

  Widget _buildPrincipalView(
      BuildContext context, WidgetRef ref, EstateUser user) {
    final membersAsync = ref.watch(unitMembersProvider);
    final sentInvitesAsync = ref.watch(sentInvitesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Hero Header ─────────────────────────────────────
        _PrincipalHeroCard(user: user),
        SizedBox(height: 4.h),

        // ── Suggested Members ────────────────────────────────
        _buildSuggestedMembers(context, ref),

        // ── Members Section ──────────────────────────────────
        _SectionHeader(title: 'Unit Members'),
        SizedBox(height: 1.5.h),
        membersAsync.when(
          data: (members) {
            if (members.isEmpty) return _buildEmptyMembersCard();
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: members.length,
              separatorBuilder: (_, __) => SizedBox(height: 1.5.h),
              itemBuilder: (_, i) => _MemberTile(
                member: members[i],
                onRemove: () => _confirmRemoveMember(context, ref, members[i]),
                onToggle: (v) =>
                    ref.read(unitControllerProvider).toggleMemberRestriction(
                          residentId: members[i].uid,
                          restricted: v,
                        ),
              ),
            );
          },
          loading: () => _buildLoader(),
          error: (e, _) =>
              Text('Error loading members: $e', style: AppTextStyles.error),
        ),

        // ── Pending Invites ──────────────────────────────────
        sentInvitesAsync.when(
          data: (invites) {
            if (invites.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 4.h),
                _SectionHeader(
                    title: 'Pending Invites', badgeCount: invites.length),
                SizedBox(height: 1.5.h),
                ...invites.map((invite) => _PendingInviteTile(
                      invite: invite,
                      onCancel: () => ref
                          .read(unitControllerProvider)
                          .cancelInvite(invite.id),
                    )),
              ],
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        ),
      ],
    );
  }

  // ── Sub-Tenant View ─────────────────────────────────────────────────────────

  Widget _buildSubTenantView(
      BuildContext context, WidgetRef ref, EstateUser user) {
    final principalStatusAsync = ref.watch(principalPaymentStatusProvider);
    final principalAsync = ref.watch(principalUserProvider);
    final unitMembersAsync = ref.watch(unitMembersProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Principal Card ───────────────────────────────────
        _SubTenantPrincipalCard(
          user: user,
          principalAsync: principalAsync,
          principalStatusAsync: principalStatusAsync,
        ),
        SizedBox(height: 4.h),

        // ── Members ──────────────────────────────────────────
        _SectionHeader(title: 'Unit Members'),
        SizedBox(height: 1.5.h),
        unitMembersAsync.when(
          data: (members) {
            if (members.isEmpty) return _buildEmptyMembersCard();
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: members.length,
              separatorBuilder: (_, __) => SizedBox(height: 1.h),
              itemBuilder: (_, i) => _ReadOnlyMemberTile(member: members[i]),
            );
          },
          loading: () => _buildLoader(),
          error: (_, __) => _buildErrorCard('Error loading members'),
        ),

        SizedBox(height: 3.h),

        // ── Leave Unit ───────────────────────────────────────
        _DangerButton(
          label: 'Leave Unit',
          icon: Icons.exit_to_app_rounded,
          onPressed: null,
        ),
      ],
    );
  }

  // ── Standalone View ─────────────────────────────────────────────────────────

  Widget _buildStandaloneView(
      BuildContext context, WidgetRef ref, EstateUser user) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(top: 4.h),
      padding: EdgeInsets.all(8.w),
      decoration: BoxDecoration(
        color: _DS.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _DS.border),
        boxShadow: _DS.cardShadow,
      ),
      child: Column(
        children: [
          // Icon
          Container(
            width: 22.w,
            height: 22.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [_DS.navy, _DS.navyMid],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                    color: _DS.navy.withOpacity(0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8))
              ],
            ),
            child: Icon(Icons.shield_moon_rounded,
                color: Colors.white, size: 10.w),
          ),
          SizedBox(height: 4.h),
          Text(
            'Waiting for Access',
            style: TextStyle(
                fontSize: 17.sp,
                fontWeight: FontWeight.w800,
                color: _DS.textPrimary,
                letterSpacing: -0.5),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 1.5.h),
          Text(
            'You have been registered, but your principal resident must accept you into their unit to unlock the app\'s features.',
            style: TextStyle(
                fontSize: 11.sp, color: _DS.textSecondary, height: 1.6),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ── Suggested Members ───────────────────────────────────────────────────────

  Widget _buildSuggestedMembers(BuildContext context, WidgetRef ref) {
    final suggestedMembersAsync = ref.watch(suggestedMembersProvider);

    return suggestedMembersAsync.when(
      data: (members) {
        if (members.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ActionRequiredBanner(
              members: members,
              onAccept: (uid) =>
                  ref.read(unitControllerProvider).acceptAssignedMember(uid),
            ),
            SizedBox(height: 4.h),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  Widget _buildEmptyMembersCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 5.h, horizontal: 5.w),
      decoration: BoxDecoration(
        color: _DS.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _DS.border),
        boxShadow: _DS.subtleShadow,
      ),
      child: Column(
        children: [
          Container(
            width: 14.w,
            height: 14.w,
            decoration:
                BoxDecoration(color: _DS.bgBase, shape: BoxShape.circle),
            child: Icon(Icons.people_alt_outlined,
                color: _DS.textMuted, size: 6.w),
          ),
          SizedBox(height: 2.h),
          Text('No Members Yet',
              style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: _DS.textPrimary)),
          SizedBox(height: 0.8.h),
          Text(
            'When an admin assigns residents to your unit, they will appear here.',
            style: TextStyle(
                fontSize: 10.sp, color: _DS.textSecondary, height: 1.5),
            textAlign: TextAlign.center,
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
                    strokeWidth: 2, color: AppColors.primary))),
      );

  Widget _buildErrorCard(String message) => Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: _DS.statusBlocked.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _DS.statusBlocked.withOpacity(0.2)),
        ),
        child: Text(message,
            style: TextStyle(color: _DS.statusBlocked, fontSize: 10.sp)),
      );

  void _confirmRemoveMember(
      BuildContext context, WidgetRef ref, EstateUser member) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _DS.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: EdgeInsets.all(5.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Remove Member',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.sp,
                      color: _DS.textPrimary)),
              SizedBox(height: 1.5.h),
              Text(
                  'Remove ${member.name} from your unit? They will lose access to unit features.',
                  style: TextStyle(
                      fontSize: 11.sp, color: _DS.textSecondary, height: 1.5)),
              SizedBox(height: 3.h),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Container(
                        height: 5.5.h,
                        decoration: BoxDecoration(
                            color: _DS.bgBase,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _DS.border)),
                        child: Center(
                            child: Text('Cancel',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11.sp,
                                    color: _DS.textSecondary))),
                      ),
                    ),
                  ),
                  SizedBox(width: 3.w),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.pop(ctx);
                        ref
                            .read(unitControllerProvider)
                            .removeMember(member.uid);
                      },
                      child: Container(
                        height: 5.5.h,
                        decoration: BoxDecoration(
                          color: _DS.statusBlocked,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                                color: _DS.statusBlocked.withOpacity(0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 4))
                          ],
                        ),
                        child: Center(
                            child: Text('Remove',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11.sp,
                                    color: Colors.white))),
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
}

// ── Shared Widgets ─────────────────────────────────────────────────────────────

class _InfoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(3.5.w),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 8.w,
            height: 8.w,
            decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.12), shape: BoxShape.circle),
            child: Icon(Icons.apartment_rounded, color: AppColors.primary, size: 4.w),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Text(
              'Manage your unit details, view members, and track invitations.',
              style: TextStyle(
                  fontSize: 10.5.sp,
                  color: AppColors.primary,
                  height: 1.5,
                  fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int? badgeCount;
  const _SectionHeader({required this.title, this.badgeCount});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
            width: 3,
            height: 16,
            decoration: BoxDecoration(
                color: AppColors.primary, borderRadius: BorderRadius.circular(2))),
        SizedBox(width: 2.w),
        Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.sp,
                color: _DS.textPrimary,
                letterSpacing: -0.3)),
        if (badgeCount != null && badgeCount! > 0) ...[
          SizedBox(width: 2.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.3.h),
            decoration: BoxDecoration(
                color: _DS.amber, borderRadius: BorderRadius.circular(20)),
            child: Text(badgeCount.toString(),
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 9.sp,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;
  final bool isRestricted;
  final double size;
  const _Avatar(
      {required this.name, this.isRestricted = false, this.size = 12});

  @override
  Widget build(BuildContext context) {
    final color = isRestricted ? _DS.statusBlocked : AppColors.primary;
    return Container(
      width: size.w,
      height: size.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.12),
        border: Border.all(color: color.withOpacity(0.25), width: 1.5),
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: TextStyle(
              fontSize: (size * 0.4).sp,
              fontWeight: FontWeight.w800,
              color: color),
        ),
      ),
    );
  }
}

// ── Principal Hero Card ────────────────────────────────────────────────────────

class _PrincipalHeroCard extends StatelessWidget {
  final EstateUser user;
  const _PrincipalHeroCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(5.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_DS.navy, _DS.navyMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: _DS.navy.withOpacity(0.35),
              blurRadius: 24,
              offset: const Offset(0, 8))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 14.w,
            height: 14.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.1),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: Icon(Icons.shield_rounded, color: Colors.white, size: 7.w),
          ),
          SizedBox(width: 4.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Unit Principal',
                    style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.3)),
                SizedBox(height: 0.4.h),
                Text(
                  '${user.unitSize} member${user.unitSize == 1 ? '' : 's'} in your unit',
                  style: TextStyle(
                      fontSize: 10.sp,
                      color: Colors.white.withOpacity(0.7),
                      fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.6.h),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: Text('Principal',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 9.sp,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5)),
          ),
        ],
      ),
    );
  }
}

// ── Sub-Tenant Principal Card ──────────────────────────────────────────────────

class _SubTenantPrincipalCard extends StatelessWidget {
  final EstateUser user;
  final AsyncValue principalAsync;
  final AsyncValue principalStatusAsync;
  const _SubTenantPrincipalCard({
    required this.user,
    required this.principalAsync,
    required this.principalStatusAsync,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [_DS.navy, _DS.navyMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
              color: _DS.navy.withOpacity(0.35),
              blurRadius: 24,
              offset: const Offset(0, 8))
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: -20,
            child: Icon(Icons.house_rounded,
                size: 40.w, color: Colors.white.withOpacity(0.04)),
          ),
          Padding(
            padding: EdgeInsets.all(5.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Label
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(2.w),
                      decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10)),
                      child: Icon(Icons.account_balance_rounded,
                          color: Colors.white, size: 4.5.w),
                    ),
                    SizedBox(width: 2.w),
                    Text('LINKED PRINCIPAL',
                        style: TextStyle(
                            fontSize: 9.sp,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.5,
                            color: Colors.white.withOpacity(0.6))),
                  ],
                ),
                SizedBox(height: 2.5.h),
                // Name
                principalAsync.when(
                  data: (principal) => Text(
                    principal?.name ?? 'Unknown',
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18.sp,
                        color: Colors.white,
                        letterSpacing: -0.3),
                  ),
                  loading: () => Text('Loading...',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16.sp,
                          color: Colors.white60)),
                  error: (_, __) => Text(user.principalResidentId ?? 'Unknown',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18.sp,
                          color: Colors.white)),
                ),
                SizedBox(height: 3.h),
                // Payment status
                principalStatusAsync.when(
                  data: (status) => Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.15)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('NEXT PAYMENT DUE',
                                style: TextStyle(
                                    fontSize: 8.sp,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                    color: Colors.white60)),
                            SizedBox(height: 0.4.h),
                            Text(
                              status != null
                                  ? DateFormat('MMMM d, yyyy')
                                      .format(status.nextDueDate)
                                  : 'Not set',
                              style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white),
                            ),
                          ],
                        ),
                        Container(
                          width: 9.w,
                          height: 9.w,
                          decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              shape: BoxShape.circle),
                          child: Icon(Icons.calendar_month_rounded,
                              color: Colors.white.withOpacity(0.8),
                              size: 4.5.w),
                        ),
                      ],
                    ),
                  ),
                  loading: () => Center(
                      child: SizedBox(
                          width: 5.w,
                          height: 5.w,
                          child: const CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Member Tile (Principal View) ───────────────────────────────────────────────

class _MemberTile extends StatelessWidget {
  final EstateUser member;
  final VoidCallback onRemove;
  final ValueChanged<bool> onToggle;
  const _MemberTile(
      {required this.member, required this.onRemove, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final isRestricted = member.restrictedByPrincipal;
    final activeColor = isRestricted ? _DS.statusBlocked : _DS.statusActive;

    return Container(
      decoration: BoxDecoration(
        color: _DS.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _DS.border),
        boxShadow: _DS.subtleShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // ── Info Row ───────────────────────────────────────
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.8.h),
            child: Row(
              children: [
                _Avatar(
                    name: member.name, isRestricted: isRestricted, size: 11),
                SizedBox(width: 3.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(member.name,
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.sp,
                              color: _DS.textPrimary)),
                      if (member.unitJoinDate != null) ...[
                        SizedBox(height: 0.4.h),
                        Text(
                          'Joined ${DateFormat('MMM d, yyyy').format(member.unitJoinDate!)}',
                          style: TextStyle(
                              fontSize: 9.sp,
                              color: _DS.textMuted,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: onRemove,
                  child: Container(
                    width: 9.w,
                    height: 9.w,
                    decoration: BoxDecoration(
                      color: _DS.statusBlocked.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: _DS.statusBlocked.withOpacity(0.15)),
                    ),
                    child: Icon(Icons.person_remove_rounded,
                        color: _DS.statusBlocked, size: 4.w),
                  ),
                ),
              ],
            ),
          ),

          // ── Toggle Row ─────────────────────────────────────
          Container(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
            decoration: BoxDecoration(
              color: activeColor.withOpacity(0.05),
              border:
                  Border(top: BorderSide(color: activeColor.withOpacity(0.15))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      isRestricted
                          ? Icons.lock_rounded
                          : Icons.lock_open_rounded,
                      size: 4.w,
                      color: activeColor,
                    ),
                    SizedBox(width: 2.w),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isRestricted
                              ? 'Access Restricted'
                              : 'Full Access Granted',
                          style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: activeColor),
                        ),
                        Text(
                          isRestricted
                              ? 'App features are locked'
                              : 'Resident can use the app',
                          style: TextStyle(
                              fontSize: 9.sp,
                              color: activeColor.withOpacity(0.75)),
                        ),
                      ],
                    ),
                  ],
                ),
                Transform.scale(
                  scale: 0.85,
                  child: CupertinoSwitch(
                    value: isRestricted,
                    activeColor: _DS.statusBlocked,
                    trackColor: _DS.statusActive,
                    onChanged: onToggle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Read-Only Member Tile (Sub-Tenant View) ────────────────────────────────────

class _ReadOnlyMemberTile extends StatelessWidget {
  final EstateUser member;
  const _ReadOnlyMemberTile({required this.member});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
      decoration: BoxDecoration(
        color: _DS.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _DS.border),
        boxShadow: _DS.subtleShadow,
      ),
      child: Row(
        children: [
          _Avatar(name: member.name, size: 10),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name,
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.sp,
                        color: _DS.textPrimary)),
                if (member.email != null && member.email!.isNotEmpty)
                  Text(member.email!,
                      style: TextStyle(
                          fontSize: 9.5.sp, color: _DS.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Action Required Banner (Suggested Members) ────────────────────────────────

class _ActionRequiredBanner extends StatelessWidget {
  final List<EstateUser> members;
  final ValueChanged<String> onAccept;
  const _ActionRequiredBanner({required this.members, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _DS.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _DS.amber.withOpacity(0.4)),
        boxShadow: _DS.subtleShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(4.w),
            decoration: BoxDecoration(
              color: _DS.amberLight,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              border:
                  Border(bottom: BorderSide(color: _DS.amber.withOpacity(0.2))),
            ),
            child: Row(
              children: [
                Container(
                  width: 9.w,
                  height: 9.w,
                  decoration: BoxDecoration(
                    color: _DS.amber,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: _DS.amber.withOpacity(0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4))
                    ],
                  ),
                  child: Icon(Icons.notifications_active_rounded,
                      color: Colors.white, size: 4.5.w),
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Action Required',
                          style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF92400E))),
                      SizedBox(height: 0.3.h),
                      Text('Accept residents assigned to your unit.',
                          style: TextStyle(
                              fontSize: 10.sp, color: const Color(0xFFB45309))),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Member rows
          Padding(
            padding: EdgeInsets.all(3.w),
            child: Column(
              children: members.map((member) {
                return Container(
                  margin: EdgeInsets.only(bottom: 2.w),
                  padding:
                      EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.2.h),
                  decoration: BoxDecoration(
                    color: _DS.bgBase,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _DS.border),
                  ),
                  child: Row(
                    children: [
                      _Avatar(name: member.name, size: 10),
                      SizedBox(width: 3.w),
                      Expanded(
                        child: Text(member.name,
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.sp,
                                color: _DS.textPrimary)),
                      ),
                      GestureDetector(
                        onTap: () => onAccept(member.uid),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 3.5.w, vertical: 0.8.h),
                          decoration: BoxDecoration(
                            color: _DS.amber,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                  color: _DS.amber.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3))
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_rounded,
                                  color: Colors.white, size: 3.5.w),
                              SizedBox(width: 1.w),
                              Text('Accept',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Pending Invite Tile ────────────────────────────────────────────────────────

class _PendingInviteTile extends StatelessWidget {
  final dynamic invite;
  final VoidCallback onCancel;
  const _PendingInviteTile({required this.invite, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 1.h),
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
      decoration: BoxDecoration(
        color: _DS.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _DS.amber.withOpacity(0.3)),
        boxShadow: _DS.subtleShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 10.w,
            height: 10.w,
            decoration:
                BoxDecoration(color: _DS.amberLight, shape: BoxShape.circle),
            child: Icon(Icons.hourglass_top_rounded,
                color: _DS.amber, size: 4.5.w),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(invite.invitedResidentName ?? 'Resident',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.sp,
                        color: _DS.textPrimary)),
                Text('Awaiting response',
                    style:
                        TextStyle(fontSize: 9.5.sp, color: _DS.textSecondary)),
              ],
            ),
          ),
          GestureDetector(
            onTap: onCancel,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.7.h),
              decoration: BoxDecoration(
                color: _DS.statusBlocked.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _DS.statusBlocked.withOpacity(0.2)),
              ),
              child: Text('Cancel',
                  style: TextStyle(
                      color: _DS.statusBlocked,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Danger Button ──────────────────────────────────────────────────────────────

class _DangerButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  const _DangerButton(
      {required this.label, required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 6.5.h,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 4.5.w),
        label: Text(label,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.sp)),
        style: ElevatedButton.styleFrom(
          backgroundColor: _DS.statusBlocked.withOpacity(0.08),
          foregroundColor: _DS.statusBlocked,
          disabledBackgroundColor: _DS.bgBase,
          disabledForegroundColor: _DS.textMuted,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: _DS.statusBlocked.withOpacity(0.2))),
        ),
      ),
    );
  }
}
