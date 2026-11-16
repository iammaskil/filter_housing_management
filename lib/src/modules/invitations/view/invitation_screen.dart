import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/invitation_tile.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:go_router/go_router.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_date_picker_header.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as utils;
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class InvitationScreen extends ConsumerStatefulWidget {
  const InvitationScreen({super.key});

  @override
  ConsumerState<InvitationScreen> createState() => _InvitationScreenState();
}

class _InvitationScreenState extends ConsumerState<InvitationScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  DateTime? _selectedDate;
  int _limit = 20;
  bool _isMoreLoading = false;
  bool _showDatePicker = true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_InviteListItem> _buildFlatItems(
    List<Invite> invites,
    List<InviteCode> invitationCodes,
  ) {
    final grouped = invites.sortList();
    final List<_InviteListItem> items = [];
    for (int g = 0; g < grouped.length; g++) {
      final date = grouped[g].keys.first;
      final list = grouped[g][date] ?? [];
      items.add(_InviteDateHeaderItem(date: date, isFirst: g == 0));
      for (int i = 0; i < list.length; i++) {
        final invite = list[i];
        final inviteCode = invitationCodes.firstWhere(
          (element) => element.inviteId == invite.inviteId,
          orElse: () => InviteCode(
            count: 0,
            inviteId: invite.inviteId,
            id: '',
            stillValid: false,
            estateId: '',
            residentId: '',
            code: '',
          ),
        );
        items.add(_InviteEntryItem(
          invite: invite,
          inviteCode: inviteCode,
          isFirstInGroup: i == 0,
          isLastInGroup: i == list.length - 1,
        ));
      }
    }
    return items;
  }

  Widget _buildInviteEntry(
    BuildContext context,
    _InviteEntryItem item,
  ) {
    BorderRadius borderRadius = BorderRadius.zero;
    BoxBorder border;
    EdgeInsets margin = EdgeInsets.zero;

    if (item.isFirstInGroup && item.isLastInGroup) {
      borderRadius = BorderRadius.circular(16);
      border = Border.all(color: AppColors.border);
      margin = const EdgeInsets.only(bottom: 14);
    } else if (item.isFirstInGroup) {
      borderRadius = const BorderRadius.vertical(top: Radius.circular(16));
      border = Border(
        top: BorderSide(color: AppColors.border),
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
    } else if (item.isLastInGroup) {
      borderRadius = const BorderRadius.vertical(bottom: Radius.circular(16));
      border = Border(
        bottom: BorderSide(color: AppColors.border),
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
      margin = const EdgeInsets.only(bottom: 14);
    } else {
      border = Border(
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
    }

    final entryWidget = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: borderRadius,
        border: border,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: InvitationTile(
                inviteCode: item.inviteCode,
                invite: item.invite,
              ),
            ),
            if (!item.isLastInGroup)
              FadingDivider(horizontalPadding: 0, verticalPadding: 0),
          ],
        ),
      ),
    );

    return Dismissible(
      key: ValueKey('invite_${item.invite.inviteId}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDeleteInvite(context, item.invite),
      background: Container(
        margin: margin,
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: borderRadius,
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Delete Invite',
              style: AppTextStyles.titleRegular.copyWith(color: Colors.white),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.delete_outline_rounded, color: Colors.white),
          ],
        ),
      ),
      child: entryWidget,
    );
  }

  Future<bool> _confirmDeleteInvite(
      BuildContext context, Invite invite) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => const ManagerActionConfirmDialog(
        title: 'Delete Invitation',
        subtitle: 'Remove this invitation?',
        description:
            'This will permanently delete the invitation and invalidate any access code that was generated. Your guest will no longer be able to use it.',
        confirmText: 'Delete Invitation',
        cancelText: 'Cancel',
        isDelete: true,
      ),
    );

    if (confirm != true) return false;

    if (!context.mounted) return false;
    final loader =
        LoadingWidget.show(context, message: 'Deleting invitation...');
    final ok = await ref
        .read(invitationControllerProvider.notifier)
        .deleteInvitation(context, invite.inviteId);
    if (ok) {
      await loader.showSuccess(message: 'Invitation deleted');
    } else {
      loader.dismiss();
    }
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    final inviteNotifier = ref.read(invitationControllerProvider.notifier);
    final isMember = ref.read(isMemberProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
        title: "INVITATIONS",
        subtitle: "Manage Guest Access",
        action: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: GestureDetector(
              onTap: () => context.push(AppRoutes.createInvitation),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.teal,
                  shape: BoxShape.circle,
                ),
                child:
                    const Icon(Icons.add_rounded, color: Colors.white, size: 20),
              ),
            ),
          ),
        ],
      ),
      body: FeatureAccessGuard(
        feature: FeatureName.invitations,
        isMember: isMember,
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: child,
                      );
                    },
                    child: _showDatePicker
                        ? KeyedSubtree(
                            key: const ValueKey('housing_invitation_date_picker_header'),
                            child: AppDatePickerHeader(
                              selectedDate: _selectedDate,
                              allLabel: 'All Invitations',
                              onDateChanged: (newDate) {
                                setState(() {
                                  _selectedDate = newDate;
                                  _limit = 20;
                                });
                              },
                              trailing: GestureDetector(
                                onTap: () {
                                  setState(() => _showDatePicker = false);
                                },
                                child: Tooltip(
                                  message: 'Switch to Search',
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _searchQuery.isNotEmpty
                                          ? AppColors.tealLight
                                          : AppColors.surface,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _searchQuery.isNotEmpty
                                            ? AppColors.teal
                                            : AppColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.search_rounded,
                                          size: 16,
                                          color: _searchQuery.isNotEmpty
                                              ? AppColors.teal
                                              : AppColors.textMuted,
                                        ),
                                        if (_searchQuery.isNotEmpty) ...[
                                          const SizedBox(width: 6),
                                          ConstrainedBox(
                                            constraints:
                                                const BoxConstraints(maxWidth: 80),
                                            child: Text(
                                              _searchQuery,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTextStyles.titleRegular
                                                  .copyWith(color: AppColors.teal),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                        : KeyedSubtree(
                            key: const ValueKey('housing_invitation_search_bar_header'),
                            child: Container(
                              color: AppColors.bgBase,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: AppTextFormField(
                                      controller: _searchController,
                                      hint: 'Search by guest name, pass code...',
                                      borderRadius: 12,
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      prefixIcon: Padding(
                                        padding:
                                            const EdgeInsets.only(left: 12, right: 8),
                                        child: Icon(
                                          Icons.search_rounded,
                                          color: AppColors.textMuted,
                                          size: 20,
                                        ),
                                      ),
                                      prefixIconConstraints: const BoxConstraints(
                                        minWidth: 40,
                                        minHeight: 20,
                                      ),
                                      suffixIcon:
                                          _searchController.text.isNotEmpty
                                              ? IconButton(
                                                  onPressed: () {
                                                    _searchController.clear();
                                                    utils.closeKeyboard(context);
                                                    setState(() {
                                                      _searchQuery = '';
                                                      _limit = 20;
                                                    });
                                                  },
                                                  icon: Icon(
                                                    Icons.close_rounded,
                                                    size: 18,
                                                    color: AppColors.textMuted,
                                                  ),
                                                )
                                              : null,
                                      onChanged: (val) {
                                        setState(() {
                                          _searchQuery = val;
                                          _limit = 20;
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () {
                                      utils.closeKeyboard(context);
                                      setState(() => _showDatePicker = true);
                                    },
                                    child: Tooltip(
                                      message: 'Filter by Date',
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _selectedDate != null
                                              ? AppColors.tealLight
                                              : AppColors.surface,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: _selectedDate != null
                                                ? AppColors.teal
                                                : AppColors.border,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.calendar_today_rounded,
                                              size: 16,
                                              color: _selectedDate != null
                                                  ? AppColors.teal
                                                  : AppColors.textMuted,
                                            ),
                                            if (_selectedDate != null) ...[
                                              const SizedBox(width: 6),
                                              Text(
                                                utils.isSameDay(
                                                        _selectedDate!,
                                                        DateTime.now())
                                                    ? 'Today'
                                                    : DateFormat('MMM d')
                                                        .format(_selectedDate!),
                                                style: AppTextStyles.titleRegular
                                                    .copyWith(color: AppColors.teal),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: inviteNotifier.inviteCodes,
                  builder: (context, codeSnapshot) {
                    if (codeSnapshot.hasData) {
                      final invitationCodes = codeSnapshot.data!.docs
                          .map((d) =>
                              InviteCode.fromMap(d.data() as Map<String, dynamic>))
                          .toList();

                      return StreamBuilder<QuerySnapshot>(
                        stream: inviteNotifier.inviteStream,
                        builder: (context, snapshot) {
                          if (snapshot.hasData) {
                            final invitations = snapshot.data!.docs
                                .map((d) =>
                                    Invite.fromMap(d.data() as Map<String, dynamic>))
                                .toList();

                            var filtered = _searchQuery.isEmpty
                                ? invitations
                                : invitations.where((inv) {
                                    final q = _searchQuery.trim().toLowerCase();
                                    final guestMatch = inv.guestName
                                            .toLowerCase()
                                            .contains(q) ||
                                        (inv.guests ?? []).any((g) => g.name
                                            .toLowerCase()
                                            .contains(q)) ||
                                        inv.noteToGate
                                            .toLowerCase()
                                            .contains(q);
                                    final codeMatch = invitationCodes.any((c) =>
                                        c.inviteId == inv.inviteId &&
                                        c.code.toLowerCase().contains(q));
                                    return guestMatch || codeMatch;
                                  }).toList();

                            if (_selectedDate != null) {
                              filtered = filtered.where((inv) {
                                return utils.isSameDay(inv.createdAt, _selectedDate!);
                              }).toList();
                            }

                            final hasMore = filtered.length > _limit;
                            final paginated = filtered.take(_limit).toList();
                            final flatItems =
                                _buildFlatItems(paginated, invitationCodes);

                            return AppPaginatedListView<_InviteListItem>(
                              customItemCount: flatItems.length,
                              isLoading: false,
                              isMoreLoading: _isMoreLoading,
                              hasMore: hasMore,
                              onRefresh: () async {
                                ref.invalidate(invitationControllerProvider);
                              },
                              onLoadMore: () async {
                                if (hasMore && !_isMoreLoading) {
                                  setState(() => _isMoreLoading = true);
                                  await Future.delayed(
                                      const Duration(milliseconds: 200));
                                  if (mounted) {
                                    setState(() {
                                      _limit += 20;
                                      _isMoreLoading = false;
                                    });
                                  }
                                }
                              },
                              emptyBuilder: (_) => _buildEmptyState(context),
                              customItemBuilder: (context, index) {
                                final item = flatItems[index];
                                if (item is _InviteDateHeaderItem) {
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      top: item.isFirst ? 6 : 18,
                                      bottom: 8,
                                    ),
                                    child: SectionLabel(title: item.date),
                                  );
                                } else if (item is _InviteEntryItem) {
                                  return _buildInviteEntry(context, item);
                                }
                                return const SizedBox.shrink();
                              },
                            );
                          } else {
                            return AppShimmer(
                                child: AppShimmer.groupedList(
                                    dynamicTilesPerGroup: [1, 4, 3]));
                          }
                        },
                      );
                    } else if (codeSnapshot.hasError) {
                      return Center(
                          child: Text('ERROR ${codeSnapshot.error}',
                              style: AppTextStyles.subtitleRegular.copyWith(color: Colors.red.shade700)));
                    } else {
                      return AppShimmer(
                          child: AppShimmer.groupedList(
                              dynamicTilesPerGroup: [1, 4, 3]));
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
                color: AppColors.tealLight,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.teal.withValues(alpha: 0.3))),
            child: Center(
              child: SvgPicture.asset(
                AppAssets.invitations,
                colorFilter:
                    ColorFilter.mode(AppColors.primary, BlendMode.srcIn),
                width: 32,
                height: 32,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty
                ? 'No invitations match "$_searchQuery"'
                : _selectedDate == null
                    ? 'No invitations yet'
                    : 'No invitations on this date',
            style: AppTextStyles.titleRegular,
          ),
          const SizedBox(height: 6),
          Text(
            _searchQuery.isNotEmpty
                ? 'Try a different search term or clear the filter'
                : 'Click the + icon above to create new invites',
            style: AppTextStyles.subtitleRegular,
          ),
        ],
      ),
    );
  }
}

sealed class _InviteListItem {}

class _InviteDateHeaderItem extends _InviteListItem {
  final String date;
  final bool isFirst;
  _InviteDateHeaderItem({required this.date, required this.isFirst});
}

class _InviteEntryItem extends _InviteListItem {
  final Invite invite;
  final InviteCode inviteCode;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  _InviteEntryItem({
    required this.invite,
    required this.inviteCode,
    required this.isFirstInGroup,
    required this.isLastInGroup,
  });
}

// ── Loading shimmer ────────────────────────────────────────────────────────────

class LoadingInvitationTile extends StatelessWidget {
  const LoadingInvitationTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Fake Date Picker Header
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Shimmer.fromColors(
                  baseColor: Colors.grey.shade100,
                  highlightColor: Colors.grey.shade200,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Shimmer.fromColors(
                baseColor: Colors.grey.shade100,
                highlightColor: Colors.grey.shade200,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Fake Search Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Shimmer.fromColors(
            baseColor: Colors.grey.shade100,
            highlightColor: Colors.grey.shade200,
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fake Section Label
                Shimmer.fromColors(
                  baseColor: Colors.grey.shade100,
                  highlightColor: Colors.grey.shade200,
                  child: Container(
                    width: 120,
                    height: 16,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE8EDF4)),
                  ),
                  child: Column(
                    children: List.generate(3, (j) {
                      return Shimmer.fromColors(
                        baseColor: Colors.grey.shade100,
                        highlightColor: Colors.grey.shade200,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            border: j != 2
                                ? Border(
                                    bottom: BorderSide(
                                        color: Colors.grey.shade200))
                                : null,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Container(
                                              height: 12,
                                              decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius: BorderRadius
                                                      .circular(6))),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                            height: 12,
                                            width: 60,
                                            decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(20))),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                        height: 10,
                                        width: 140,
                                        decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(6))),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
