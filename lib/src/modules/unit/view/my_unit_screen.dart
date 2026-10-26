import 'package:filter_housing_management_app/src/common/model/resident_billing_doc.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_hero_card.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/unit/controller/unit_controller.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_switch.dart';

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
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (user.isOwner || user.isTenant || isPrincipal)
                    _buildPrincipalView(context, ref, user)
                  else if (isMember)
                    _buildSubTenantView(context, ref, user)
                  else
                    _buildStandaloneView(context, ref, user),
                  const SizedBox(height: 32),
                ],
              ),
            ),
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
        const SizedBox(height: 24),

        // ── Suggested Members ────────────────────────────────
        _buildSuggestedMembers(context, ref),

        // ── Members Section ──────────────────────────────────
        SectionLabel(title: 'Unit Members'),
        const SizedBox(height: 12),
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
                const SizedBox(height: 24),
                const ShimmerSectionLabel(),
                const SizedBox(height: 12),
                const ShimmerTileList(count: 2),
              ],
            );
          }
          if (members.isEmpty) return _buildEmptyMembersCard();
          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: members.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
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
              const SizedBox(height: 24),
              SectionLabel(
                  title: 'Pending Invites', badgeCount: invites.length),
              const SizedBox(height: 12),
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
        const SizedBox(height: 24),

        // ── Members ──────────────────────────────────────────
        SectionLabel(title: 'Unit Members'),
        const SizedBox(height: 12),
        Builder(builder: (context) {
          final members = unitMembersAsync.valueOrNull;
          if (unitMembersAsync.hasError) return _buildErrorCard('Error loading members');
          if (members == null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ShimmerHeroCard(),
                const SizedBox(height: 24),
                const ShimmerSectionLabel(),
                const SizedBox(height: 12),
                const ShimmerTileList(count: 2),
              ],
            );
          }
          if (members.isEmpty) return _buildEmptyMembersCard();
          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: members.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _ReadOnlyMemberTile(member: members[i]),
          );
        }),

        const SizedBox(height: 20),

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
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Icon
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.tealDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(Icons.house_rounded,
                color: Colors.white, size: 40),
          ),
          const SizedBox(height: 24),
          Text(
            'Waiting for Access',
            style: TextStyle(
                fontSize: 15.rf,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.3),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'You have been registered, but your principal resident must accept you into their unit to unlock the app\'s features.',
            style: TextStyle(
                fontSize: 11.5.rf,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
                height: 1.5),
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
          const SizedBox(height: 24),
        ],
      );
    });
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  Widget _buildEmptyMembersCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration:
                BoxDecoration(color: AppColors.bgBase, shape: BoxShape.circle),
            child: Icon(Icons.people_alt_outlined,
                color: AppColors.textMuted, size: 24),
          ),
          const SizedBox(height: 16),
          Text('No Members Yet',
              style: TextStyle(
                  fontSize: 12.5.rf,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          Text(
            'When an admin assigns residents to your unit, they will appear here.',
            style: TextStyle(
                fontSize: 10.rf,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
                height: 1.5),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }


  Widget _buildErrorCard(String message) => Container(
        padding: const EdgeInsets.all(16),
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
      {required this.name, this.isRestricted = false, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final color = isRestricted ? AppColors.statusBlocked : AppColors.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1.5),
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: TextStyle(
              fontSize: (size * 0.42).rf,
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
    return CustomHeroCard(
      watermarkIcon: Icons.house_rounded,
      pillIcon: Icons.house_rounded,
      pillText: 'Principal',
      title: 'YOUR UNIT',
      value: '${user.unitSize} Member${user.unitSize == 1 ? '' : 's'}',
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
    return CustomHeroCard(
      watermarkIcon: Icons.house_rounded,
      pillIcon: Icons.house_rounded,
      pillText: 'Linked Principal',
      title: 'LINKED PRINCIPAL',
      valueWidget: principalAsync.when(
        data: (principal) => Text(
          principal?.name ?? 'Unknown',
          style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16.rf,
              color: Colors.white,
              letterSpacing: -0.3),
        ),
        loading: () => Text('Loading...',
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15.rf,
                color: Colors.white60)),
        error: (_, __) => Text(user.principalResidentId ?? 'Unknown',
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16.rf,
                color: Colors.white)),
      ),
      bottomWidget: isAutomatedPayments
          ? principalStatusAsync.when(
              data: (status) => Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                                fontSize: 9.5.rf,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                                color: Colors.white60)),
                        const SizedBox(height: 4),
                        Text(
                          status != null
                              ? DateFormat('MMMM d, yyyy')
                                  .format(status.nextDueDate)
                              : 'Not set',
                          style: TextStyle(
                              fontSize: 12.5.rf,
                              fontWeight: FontWeight.w700,
                              color: Colors.white),
                        ),
                      ],
                    ),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          shape: BoxShape.circle),
                      child: Icon(Icons.calendar_month_rounded,
                          color: Colors.white.withValues(alpha: 0.8),
                          size: 18),
                    ),
                  ],
                ),
              ),
              loading: () => const Center(
                  child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))),
              error: (_, __) => const SizedBox.shrink(),
            )
          : principalStatusAsync.when(
              data: (status) {
                final isActive =
                    status?.status == PaymentStatusType.active;
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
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
                        size: 16,
                        color: isActive
                            ? const Color(0xFF4ADE80)
                            : const Color(0xFFF87171),
                      ),
                      const SizedBox(width: 8),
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                _Avatar(
                    name: widget.member.name, isRestricted: isRestricted, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMe ? '${widget.member.name} (You)' : widget.member.name,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5.rf,
                            color: AppColors.textPrimary),
                      ),
                      if (widget.member.unitJoinDate != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Joined ${DateFormat('MMM d, yyyy').format(widget.member.unitJoinDate!)}',
                          style: TextStyle(
                              fontSize: 10.rf,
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
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.statusBlocked.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppColors.statusBlocked.withValues(alpha: 0.15)),
                      ),
                      child: Icon(Icons.person_remove_rounded,
                          color: AppColors.statusBlocked, size: 16),
                    ),
                  ),
              ],
            ),
          ),

          // ── Toggle Row ─────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                      size: 16,
                      color: activeColor,
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isRestricted
                              ? 'Access Restricted'
                              : 'Full Access Granted',
                          style: TextStyle(
                              fontSize: 10.rf,
                              fontWeight: FontWeight.w700,
                              color: activeColor),
                        ),
                        Text(
                          isRestricted
                              ? 'App features are locked'
                              : 'Resident can use the app',
                          style: TextStyle(
                              fontSize: 9.5.rf,
                              fontWeight: FontWeight.w500,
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
                        const SizedBox(width: 8),
                      ],
                      CustomSwitch(
                        value: !isRestricted,
                        activeColor: AppColors.statusActive,
                        trackColor: AppColors.statusBlocked,
                        onChanged: _isToggling
                            ? null
                            : (value) async {
                                setState(() => _isToggling = true);
                                try {
                                  await widget.onToggle(!value);
                                } finally {
                                  if (mounted) {
                                    setState(() => _isToggling = false);
                                  }
                                }
                              },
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _Avatar(name: member.name, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMe ? '${member.name} (You)' : member.name,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5.rf,
                      color: AppColors.textPrimary),
                ),
                if (member.email != null && member.email!.isNotEmpty)
                  Text(member.email!,
                      style: TextStyle(
                          fontSize: 10.rf,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary)),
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
            padding: const EdgeInsets.all(16),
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
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.amber,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.notifications_active_rounded,
                      color: Colors.white, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Action Required',
                          style: TextStyle(
                              fontSize: 12.5.rf,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF92400E))),
                      const SizedBox(height: 4),
                      Text('Accept residents assigned to your unit.',
                          style: TextStyle(
                              fontSize: 10.rf,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFFB45309))),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Member rows
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: widget.members.map((member) {
                final isLoading = _loadingUids.contains(member.uid);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.bgBase,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      _Avatar(name: member.name, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(member.name,
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5.rf,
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
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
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
                                const Icon(Icons.check_rounded,
                                    color: Colors.white, size: 14),
                                const SizedBox(width: 4),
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
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: AppColors.amberLight, shape: BoxShape.circle),
            child: Icon(Icons.hourglass_top_rounded,
                color: AppColors.amber, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.invite.invitedResidentName ?? 'Resident',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5.rf,
                        color: AppColors.textPrimary)),
                Text('Awaiting response',
                    style: TextStyle(
                        fontSize: 10.rf,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary)),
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
      icon: Icon(icon, size: 18, color: AppColors.statusBlocked),
      backgroundColor: AppColors.statusBlocked.withValues(alpha: 0.08),
      borderColor: AppColors.statusBlocked.withValues(alpha: 0.2),
      textColor: AppColors.statusBlocked,
      onPressed: onPressed,
    );
  }
}

