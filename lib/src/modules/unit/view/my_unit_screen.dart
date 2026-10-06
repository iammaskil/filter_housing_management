import 'package:filter_housing_management_app/src/common/model/resident_billing_doc.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
// ══════════════════════════════════════════════════════════════════════════════
// MY UNIT FEATURE — COMMENTED OUT
// To re-enable, uncomment everything below this banner.
// ══════════════════════════════════════════════════════════════════════════════

import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/unit/controller/unit_controller.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class MyUnitScreen extends ConsumerWidget {
  const MyUnitScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(unitUserStreamProvider);
    final user = userAsync.value ?? ref.watch(userProvider).user.value;

    if (user == null) {
      return Scaffold(
        backgroundColor: AppColors.bgBase,
        body: Center(
            child: CircularProgressIndicator(
                strokeWidth: 2, color: AppColors.primary)),
      );
    }

    final isMember = ref.watch(isMemberProvider);
    final isPrincipal = ref.watch(isPrincipalProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(title: 'MY UNIT', subtitle: 'Unit Management'),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.5.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
        SectionLabel(title: 'Unit Members'),
        SizedBox(height: 1.5.h),
        Builder(builder: (context) {
          final members = membersAsync.valueOrNull;
          if (membersAsync.hasError) {
            return Text('Error loading members: ${membersAsync.error}', style: AppTextStyles.error);
          }
          if (members == null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ShimmerHeroCard(),
                SizedBox(height: 4.h),
                const ShimmerSectionLabel(),
                SizedBox(height: 1.5.h),
                const ShimmerTileList(count: 2),
              ],
            );
          }
          if (members.isEmpty) return _buildEmptyMembersCard();
          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: members.length,
            separatorBuilder: (_, __) => SizedBox(height: 1.5.h),
            itemBuilder: (_, i) => _MemberTile(
              member: members[i],
              onRemove: () => _confirmRemoveMember(context, ref, members[i]),
              onToggle: (v) async =>
                  await ref.read(unitControllerProvider).toggleMemberRestriction(
                        residentId: members[i].uid,
                        restricted: v,
                        context: context,
                      ),
            ),
          );
        }),

        // ── Pending Invites ──────────────────────────────────
        Builder(builder: (context) {
          final invites = sentInvitesAsync.valueOrNull;
          if (invites == null || invites.isEmpty) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 4.h),
              SectionLabel(
                  title: 'Pending Invites', badgeCount: invites.length),
              SizedBox(height: 1.5.h),
              ...invites.map((invite) => _PendingInviteTile(
                    invite: invite,
                    onCancel: () => ref
                        .read(unitControllerProvider)
                        .cancelInvite(invite.id, context),
                  )),
            ],
          );
        }),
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
        SectionLabel(title: 'Unit Members'),
        SizedBox(height: 1.5.h),
        Builder(builder: (context) {
          final members = unitMembersAsync.valueOrNull;
          if (unitMembersAsync.hasError) return _buildErrorCard('Error loading members');
          if (members == null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ShimmerHeroCard(),
                SizedBox(height: 4.h),
                const ShimmerSectionLabel(),
                SizedBox(height: 1.5.h),
                const ShimmerTileList(count: 2),
              ],
            );
          }
          if (members.isEmpty) return _buildEmptyMembersCard();
          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: members.length,
            separatorBuilder: (_, __) => SizedBox(height: 1.h),
            itemBuilder: (_, i) => _ReadOnlyMemberTile(member: members[i]),
          );
        }),

        SizedBox(height: 3.h),

        // ── Leave Unit ───────────────────────────────────────
        _DangerButton(
          label: 'Leave Unit',
          icon: Icons.exit_to_app_rounded,
          onPressed: () => _confirmLeaveUnit(context, ref),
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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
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
                colors: [AppColors.navy, AppColors.navyMid],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Icon(Icons.shield_moon_rounded,
                color: Colors.white, size: 10.w),
          ),
          SizedBox(height: 4.h),
          Text(
            'Waiting for Access',
            style: TextStyle(
                fontSize: 17.rf,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.5),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 1.5.h),
          Text(
            'You have been registered, but your principal resident must accept you into their unit to unlock the app\'s features.',
            style: TextStyle(
                fontSize: 11.rf, color: AppColors.textSecondary, height: 1.6),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ── Suggested Members ───────────────────────────────────────────────────────

  Widget _buildSuggestedMembers(BuildContext context, WidgetRef ref) {
    final suggestedMembersAsync = ref.watch(suggestedMembersProvider);

    return Builder(builder: (context) {
      final members = suggestedMembersAsync.valueOrNull;
      if (members == null || members.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ActionRequiredBanner(
            members: members,
            onAccept: (uid) =>
                ref.read(unitControllerProvider).acceptAssignedMember(uid, context),
          ),
          SizedBox(height: 4.h),
        ],
      );
    });
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  Widget _buildEmptyMembersCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 5.h, horizontal: 5.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 14.w,
            height: 14.w,
            decoration:
                BoxDecoration(color: AppColors.bgBase, shape: BoxShape.circle),
            child: Icon(Icons.people_alt_outlined,
                color: AppColors.textMuted, size: 6.w),
          ),
          SizedBox(height: 2.h),
          Text('No Members Yet',
              style: TextStyle(
                  fontSize: 13.rf,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          SizedBox(height: 0.8.h),
          Text(
            'When an admin assigns residents to your unit, they will appear here.',
            style: TextStyle(
                fontSize: 10.rf, color: AppColors.textSecondary, height: 1.5),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }


  Widget _buildErrorCard(String message) => Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: AppColors.statusBlocked.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.statusBlocked.withValues(alpha: 0.2)),
        ),
        child: Text(message,
            style: TextStyle(color: AppColors.statusBlocked, fontSize: 10.rf)),
      );

  void _confirmRemoveMember(
      BuildContext context, WidgetRef ref, EstateUser member) async {
    await showDialog<bool>(
      context: context,
      builder: (ctx) => ManagerActionConfirmDialog(
        title: 'Remove Member',
        subtitle: member.name,
        description:
            'Remove ${member.name} from your unit? They will lose access to unit features.',
        confirmText: 'Remove',
        cancelText: 'Cancel',
        isDelete: true,
        onConfirm: () async {
          await ref.read(unitControllerProvider).removeMember(member.uid, context);
        },
      ),
    );
  }

  void _confirmLeaveUnit(BuildContext context, WidgetRef ref) async {
    await showDialog<bool>(
      context: context,
      builder: (ctx) => ManagerActionConfirmDialog(
        title: 'Leave Unit',
        subtitle: 'Confirmation',
        description:
            'Are you sure you want to leave this unit? You will lose access to unit features until assigned to a new unit.',
        confirmText: 'Leave Unit',
        cancelText: 'Cancel',
        isDelete: true,
        onConfirm: () async {
          await ref.read(unitControllerProvider).leaveUnit(context);
        },
      ),
    );
  }
}

// ── Shared Widgets ─────────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  final String name;
  final bool isRestricted;
  final double size;
  const _Avatar(
      {required this.name, this.isRestricted = false, this.size = 12});

  @override
  Widget build(BuildContext context) {
    final color = isRestricted ? AppColors.statusBlocked : AppColors.primary;
    return Container(
      width: size.w,
      height: size.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1.5),
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: TextStyle(
              fontSize: (size * 1).rf,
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
        gradient: LinearGradient(
          colors: [AppColors.navy, AppColors.navyMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 14.w,
            height: 14.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.1),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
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
                        fontSize: 15.rf,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.3)),
                SizedBox(height: 0.4.h),
                Text(
                  '${user.unitSize} member${user.unitSize == 1 ? '' : 's'} in your unit',
                  style: TextStyle(
                      fontSize: 10.rf,
                      color: Colors.white.withValues(alpha: 0.7),
                      fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.6.h),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Text('Principal',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 9.rf,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5)),
          ),
        ],
      ),
    );
  }
}

// ── Sub-Tenant Principal Card ──────────────────────────────────────────────────

class _SubTenantPrincipalCard extends ConsumerWidget {
  final EstateUser user;
  final AsyncValue principalAsync;
  final AsyncValue principalStatusAsync;
  const _SubTenantPrincipalCard({
    required this.user,
    required this.principalAsync,
    required this.principalStatusAsync,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estateState = ref.watch(estateProvider);
    final isAutomatedPayments = estateState.estate.valueOrNull?.isAutomatedPayments ?? true;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [AppColors.navy, AppColors.navyMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: -20,
            child: Icon(Icons.house_rounded,
                size: 40.w, color: Colors.white.withValues(alpha: 0.04)),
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
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10)),
                      child: Icon(Icons.account_balance_rounded,
                          color: Colors.white, size: 4.5.w),
                    ),
                    SizedBox(width: 2.w),
                    Text('LINKED PRINCIPAL',
                        style: TextStyle(
                            fontSize: 9.rf,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.5,
                            color: Colors.white.withValues(alpha: 0.6))),
                  ],
                ),
                SizedBox(height: 2.5.h),
                // Name
                principalAsync.when(
                  data: (principal) => Text(
                    principal?.name ?? 'Unknown',
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18.rf,
                        color: Colors.white,
                        letterSpacing: -0.3),
                  ),
                  loading: () => Text('Loading...',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16.rf,
                          color: Colors.white60)),
                  error: (_, __) => Text(user.principalResidentId ?? 'Unknown',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18.rf,
                          color: Colors.white)),
                ),
                SizedBox(height: 3.h),
                // Payment status (automated) / Access status (manual)
                if (isAutomatedPayments)
                  principalStatusAsync.when(
                  data: (status) => Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('NEXT PAYMENT DUE',
                                style: TextStyle(
                                    fontSize: 8.rf,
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
                                  fontSize: 13.rf,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white),
                            ),
                          ],
                        ),
                        Container(
                          width: 9.w,
                          height: 9.w,
                          decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              shape: BoxShape.circle),
                          child: Icon(Icons.calendar_month_rounded,
                              color: Colors.white.withValues(alpha: 0.8),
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
                )
                else
                  // Manual mode: show principal's access status badge
                  principalStatusAsync.when(
                    data: (status) {
                      final isActive =
                          status?.status == PaymentStatusType.active;
                      return Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 4.w, vertical: 1.2.h),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: Colors.white.withValues(alpha: 0.15)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isActive
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.block_rounded,
                              size: 4.w,
                              color: isActive
                                  ? const Color(0xFF4ADE80)
                                  : const Color(0xFFF87171),
                            ),
                            SizedBox(width: 2.w),
                            Text(
                              isActive ? 'Access Granted' : 'Access Restricted',
                              style: TextStyle(
                                fontSize: 11.rf,
                                fontWeight: FontWeight.w700,
                                color: isActive
                                    ? const Color(0xFF4ADE80)
                                    : const Color(0xFFF87171),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    loading: () => const SizedBox.shrink(),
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

class _MemberTile extends ConsumerStatefulWidget {
  final EstateUser member;
  final VoidCallback onRemove;
  final Future<void> Function(bool) onToggle;
  const _MemberTile({
    required this.member,
    required this.onRemove,
    required this.onToggle,
  });

  @override
  ConsumerState<_MemberTile> createState() => _MemberTileState();
}

class _MemberTileState extends ConsumerState<_MemberTile> {
  bool _isToggling = false;

  @override
  Widget build(BuildContext context) {
    final currentUserId = ref.watch(userProvider).user.value?.uid;
    final isMe = widget.member.uid == currentUserId;
    final isRestricted = widget.member.restrictedByPrincipal;
    final activeColor =
        isRestricted ? AppColors.statusBlocked : AppColors.statusActive;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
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
                    name: widget.member.name, isRestricted: isRestricted, size: 11),
                SizedBox(width: 3.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMe ? '${widget.member.name} (You)' : widget.member.name,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.rf,
                            color: AppColors.textPrimary),
                      ),
                      if (widget.member.unitJoinDate != null) ...[
                        SizedBox(height: 0.4.h),
                        Text(
                          'Joined ${DateFormat('MMM d, yyyy').format(widget.member.unitJoinDate!)}',
                          style: TextStyle(
                              fontSize: 9.rf,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!isMe)
                  GestureDetector(
                    onTap: widget.onRemove,
                    child: Container(
                      width: 9.w,
                      height: 9.w,
                      decoration: BoxDecoration(
                        color: AppColors.statusBlocked.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppColors.statusBlocked.withValues(alpha: 0.15)),
                      ),
                      child: Icon(Icons.person_remove_rounded,
                          color: AppColors.statusBlocked, size: 4.w),
                    ),
                  ),
              ],
            ),
          ),

          // ── Toggle Row ─────────────────────────────────────
          Container(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
            decoration: BoxDecoration(
              color: activeColor.withValues(alpha: 0.05),
              border:
                  Border(top: BorderSide(color: activeColor.withValues(alpha: 0.15))),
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
                              fontSize: 11.rf,
                              fontWeight: FontWeight.w700,
                              color: activeColor),
                        ),
                        Text(
                          isRestricted
                              ? 'App features are locked'
                              : 'Resident can use the app',
                          style: TextStyle(
                              fontSize: 9.rf,
                              color: activeColor.withValues(alpha: 0.75)),
                        ),
                      ],
                    ),
                  ],
                ),
                if (!isMe)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isToggling) ...[
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: activeColor,
                          ),
                        ),
                        SizedBox(width: 2.w),
                      ],
                      Transform.scale(
                        scale: 0.85,
                        child: CupertinoSwitch(
                          value: isRestricted,
                          activeTrackColor: AppColors.statusBlocked,
                          inactiveTrackColor: AppColors.statusActive,
                          onChanged: _isToggling
                              ? null
                              : (value) async {
                                  setState(() => _isToggling = true);
                                  try {
                                    await widget.onToggle(value);
                                  } finally {
                                    if (mounted) {
                                      setState(() => _isToggling = false);
                                    }
                                  }
                                },
                        ),
                      ),
                    ],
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

class _ReadOnlyMemberTile extends ConsumerWidget {
  final EstateUser member;
  const _ReadOnlyMemberTile({required this.member});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = ref.watch(userProvider).user.value?.uid;
    final isMe = member.uid == currentUserId;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _Avatar(name: member.name, size: 10),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMe ? '${member.name} (You)' : member.name,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.rf,
                      color: AppColors.textPrimary),
                ),
                if (member.email != null && member.email!.isNotEmpty)
                  Text(member.email!,
                      style: TextStyle(
                          fontSize: 9.5.rf, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Action Required Banner (Suggested Members) ────────────────────────────────

class _ActionRequiredBanner extends StatefulWidget {
  final List<EstateUser> members;
  final ValueChanged<String> onAccept;
  const _ActionRequiredBanner(
      {required this.members, required this.onAccept});

  @override
  State<_ActionRequiredBanner> createState() => _ActionRequiredBannerState();
}

class _ActionRequiredBannerState extends State<_ActionRequiredBanner> {
  final Set<String> _loadingUids = {};

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(4.w),
            decoration: BoxDecoration(
              color: AppColors.amberLight,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(
                  bottom: BorderSide(color: AppColors.amber.withValues(alpha: 0.2))),
            ),
            child: Row(
              children: [
                Container(
                  width: 9.w,
                  height: 9.w,
                  decoration: BoxDecoration(
                    color: AppColors.amber,
                    shape: BoxShape.circle,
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
                              fontSize: 13.rf,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF92400E))),
                      SizedBox(height: 0.3.h),
                      Text('Accept residents assigned to your unit.',
                          style: TextStyle(
                              fontSize: 10.rf, color: const Color(0xFFB45309))),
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
              children: widget.members.map((member) {
                final isLoading = _loadingUids.contains(member.uid);
                return Container(
                  margin: EdgeInsets.only(bottom: 2.w),
                  padding:
                      EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.2.h),
                  decoration: BoxDecoration(
                    color: AppColors.bgBase,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      _Avatar(name: member.name, size: 10),
                      SizedBox(width: 3.w),
                      Expanded(
                        child: Text(member.name,
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.rf,
                                color: AppColors.textPrimary)),
                      ),
                      GestureDetector(
                        onTap: isLoading
                            ? null
                            : () async {
                                setState(() => _loadingUids.add(member.uid));
                                try {
                                  widget.onAccept(member.uid);
                                } finally {
                                  if (mounted) {
                                    setState(
                                        () => _loadingUids.remove(member.uid));
                                  }
                                }
                              },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 3.5.w, vertical: 0.8.h),
                          decoration: BoxDecoration(
                            color: AppColors.amber,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isLoading)
                                const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              else ...[
                                Icon(Icons.check_rounded,
                                    color: Colors.white, size: 3.5.w),
                                SizedBox(width: 1.w),
                                Text('Accept',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.rf,
                                        fontWeight: FontWeight.w700)),
                              ],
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

class _PendingInviteTile extends StatefulWidget {
  final dynamic invite;
  final VoidCallback onCancel;
  const _PendingInviteTile(
      {required this.invite, required this.onCancel});

  @override
  State<_PendingInviteTile> createState() => _PendingInviteTileState();
}

class _PendingInviteTileState extends State<_PendingInviteTile> {
  bool _isCancelling = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 1.h),
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 10.w,
            height: 10.w,
            decoration: BoxDecoration(
                color: AppColors.amberLight, shape: BoxShape.circle),
            child: Icon(Icons.hourglass_top_rounded,
                color: AppColors.amber, size: 4.5.w),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.invite.invitedResidentName ?? 'Resident',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.rf,
                        color: AppColors.textPrimary)),
                Text('Awaiting response',
                    style: TextStyle(
                        fontSize: 9.5.rf, color: AppColors.textSecondary)),
              ],
            ),
          ),
          GestureDetector(
            onTap: _isCancelling
                ? null
                : () async {
                    setState(() => _isCancelling = true);
                    try {
                      widget.onCancel();
                    } finally {
                      if (mounted) setState(() => _isCancelling = false);
                    }
                  },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.7.h),
              decoration: BoxDecoration(
                color: AppColors.statusBlocked.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: AppColors.statusBlocked.withValues(alpha: 0.2)),
              ),
              child: _isCancelling
                  ? SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        color: AppColors.statusBlocked,
                        strokeWidth: 2,
                      ),
                    )
                  : Text('Cancel',
                      style: TextStyle(
                          color: AppColors.statusBlocked,
                          fontSize: 10.rf,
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
    return AppButton.outline(
      text: label,
      icon: Icon(icon, size: 4.5.w, color: AppColors.statusBlocked),
      backgroundColor: AppColors.statusBlocked.withValues(alpha: 0.08),
      borderColor: AppColors.statusBlocked.withValues(alpha: 0.2),
      textColor: AppColors.statusBlocked,
      onPressed: onPressed,
    );
  }
}
