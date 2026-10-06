import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/invitation_tile.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shimmer/shimmer.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_date_picker_header.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as Utils;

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
      margin = EdgeInsets.only(bottom: 1.8.h);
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
      margin = EdgeInsets.only(bottom: 1.8.h);
    } else {
      border = Border(
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
    }

    return Container(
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
              padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.2.h),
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
            padding: EdgeInsets.only(right: 3.w),
            child: GestureDetector(
              onTap: () => context.push(AppRoutes.createInvitation),
              child: Container(
                width: 9.w,
                height: 9.w,
                decoration: BoxDecoration(
                  color: AppColors.teal,
                  shape: BoxShape.circle,
                ),
                child:
                    Icon(Icons.add_rounded, color: Colors.white, size: 4.5.w),
              ),
            ),
          ),
        ],
      ),
      body: FeatureAccessGuard(
        feature: FeatureName.invitations,
        isMember: isMember,
        child: SafeArea(
        child: SafeArea(
          child: Column(
            children: [
              AppDatePickerHeader(
                selectedDate: _selectedDate,
                allLabel: 'All Invitations',
                onDateChanged: (newDate) {
                  setState(() {
                    _selectedDate = newDate;
                    _limit = 20;
                  });
                },
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    5.w, 0, 5.w, 1.2.h),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() {
                    _searchQuery =
                        v.trim().toLowerCase();
                    _limit = 20;
                  }),
                  decoration: InputDecoration(
                    hintText: 'Search by guest name…',
                    hintStyle: TextStyle(
                        fontSize: 11.rf,
                        color: AppColors.textMuted),
                    prefixIcon: Icon(
                        Icons.search_rounded,
                        color: AppColors.textMuted,
                        size: 5.w),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? GestureDetector(
                            onTap: () => setState(() {
                              _searchController.clear();
                              _searchQuery = '';
                              _limit = 20;
                            }),
                            child: Icon(
                                Icons.close_rounded,
                                color: AppColors.textMuted,
                                size: 4.5.w),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: EdgeInsets.symmetric(
                        horizontal: 4.w,
                        vertical: 1.3.h),
                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: AppColors.teal,
                          width: 1.5),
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
                                : invitations
                                    .where((inv) => inv.guestName
                                        .toLowerCase()
                                        .contains(_searchQuery))
                                    .toList();

                            if (_selectedDate != null) {
                              filtered = filtered.where((inv) {
                                return Utils.isSameDay(inv.createdAt, _selectedDate!);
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
                                      top: item.isFirst ? 0.5.h : 2.2.h,
                                      bottom: 1.h,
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
                              style: TextStyle(color: Colors.red.shade700)));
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
      ),)
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 18.w,
            height: 18.w,
            decoration: BoxDecoration(
                color: AppColors.tealLight,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.teal.withValues(alpha: 0.3))),
            child: Center(
              child: SvgPicture.asset(
                AppAssets.invitations,
                colorFilter:
                    ColorFilter.mode(AppColors.primary, BlendMode.srcIn),
                width: 8.w,
                height: 8.w,
              ),
            ),
          ),
          SizedBox(height: 2.h),
          Text('No invitations yet',
              style: TextStyle(
                  fontSize: 13.rf,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          SizedBox(height: 0.8.h),
          Text('Tap + to create a new invitation',
              style:
                  TextStyle(fontSize: 10.rf, color: AppColors.textSecondary)),
          SizedBox(height: 2.h),
          AppButton.solid(
            text: 'Create Invitation',
            icon: Icon(Icons.add_rounded, color: Colors.white, size: 4.5.w),
            width: null,
            onPressed: () => context.push(AppRoutes.createInvitation),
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
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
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
              SizedBox(width: 3.w),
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
          padding: EdgeInsets.fromLTRB(5.w, 0, 5.w, 1.2.h),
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
            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fake Section Label
                Shimmer.fromColors(
                  baseColor: Colors.grey.shade100,
                  highlightColor: Colors.grey.shade200,
                  child: Container(
                    width: 30.w,
                    height: 2.h,
                    margin: EdgeInsets.only(bottom: 1.5.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Container(
                  margin: EdgeInsets.only(bottom: 1.8.h),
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
                          padding: EdgeInsets.symmetric(
                              horizontal: 3.5.w, vertical: 1.2.h),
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
                                width: 10.5.w,
                                height: 10.5.w,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              SizedBox(width: 3.w),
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
                                        SizedBox(width: 2.w),
                                        Container(
                                            height: 12,
                                            width: 15.w,
                                            decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(20))),
                                      ],
                                    ),
                                    SizedBox(height: 0.8.h),
                                    Container(
                                        height: 10,
                                        width: 40.w,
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
