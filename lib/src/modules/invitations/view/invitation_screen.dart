import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_tile_widget.dart';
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
  int _visibleGroups = 5;
  final Set<String> _expandedDates = {};
  DateTime? _selectedDate;
  int _limit = 20;
  bool _isMoreLoading = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleDateExpansion(String date) {
    setState(() {
      if (_expandedDates.contains(date)) {
        _expandedDates.remove(date);
      } else {
        _expandedDates.add(date);
      }
    });
  }

  List<Widget> _buildInviteTiles(
    List<Invite> invites,
    List<InviteCode> invitationCodes,
    InvitationController inviteNotifier,
  ) {
    final List<Widget> children = [];

    for (int i = 0; i < invites.length; i++) {
      final invite = invites[i];
      final inviteCode = invitationCodes.firstWhere(
        (element) => element.inviteId == invite.inviteId,
      );

      children.add(
        InvitationTile(inviteCode: inviteCode, invite: invite),
      );

      if (i != invites.length - 1) {
        children
            .add(FadingDivider(horizontalPadding: 0, verticalPadding: 0.3.h));
      }
    }

    return children;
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
                      final grouped = paginated.sortList();

                      return Column(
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
                                _expandedDates.clear();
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
                                          _expandedDates.clear();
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
                            child: AppPaginatedListView<dynamic>(
                              customItemCount: grouped.length,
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
                                       const Duration(milliseconds: 400));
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
                                final dateKey = grouped[index].keys.first;
                                final inviteList = grouped[index][dateKey]!;
                                final isExpanded = _expandedDates.contains(dateKey);
                                final hasMoreThanFour = inviteList.length > 4;
                                final toShow = isExpanded
                                    ? inviteList
                                    : hasMoreThanFour
                                        ? inviteList.sublist(0, 4)
                                        : inviteList;

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SectionLabel(title: dateKey),
                                    Container(
                                      margin: EdgeInsets.only(bottom: 1.8.h, top: 0.5.h),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: AppColors.border),
                                      ),
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 3.5.w, vertical: 1.2.h),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          if (hasMoreThanFour)
                                            Align(
                                              alignment: Alignment.centerRight,
                                              child: GestureDetector(
                                                onTap: () => _toggleDateExpansion(dateKey),
                                                child: Container(
                                                  padding: EdgeInsets.symmetric(
                                                      horizontal: 2.5.w, vertical: 0.5.h),
                                                  margin: EdgeInsets.only(bottom: 0.3.h),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.teal.withValues(alpha: 0.08),
                                                    borderRadius: BorderRadius.circular(20),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        isExpanded ? 'See less' : 'See more',
                                                        style: TextStyle(
                                                          fontSize: 9.5.rf,
                                                          fontWeight: FontWeight.w700,
                                                          color: AppColors.teal,
                                                        ),
                                                      ),
                                                      SizedBox(width: 0.8.w),
                                                      Icon(
                                                        isExpanded
                                                            ? Icons.keyboard_arrow_up_rounded
                                                            : Icons.keyboard_arrow_down_rounded,
                                                        color: AppColors.teal,
                                                        size: 13,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ..._buildInviteTiles(
                                              toShow, invitationCodes, inviteNotifier),
                                          if (!isExpanded && hasMoreThanFour)
                                            Padding(
                                              padding: EdgeInsets.only(top: 0.8.h),
                                              child: Center(
                                                child: GestureDetector(
                                                  onTap: () => _toggleDateExpansion(dateKey),
                                                  child: Container(
                                                    padding: EdgeInsets.symmetric(
                                                        horizontal: 3.w, vertical: 0.7.h),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFFF4F7FB),
                                                      borderRadius: BorderRadius.circular(20),
                                                    ),
                                                    child: Text(
                                                      '+${inviteList.length - 4} more',
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.w700,
                                                        color: AppColors.textMuted,
                                                        fontSize: 10.rf,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      );
                    } else {
                      return const LoadingTileWidget();
                    }
                  },
                );
              } else if (codeSnapshot.hasError) {
                return Center(
                    child: Text('ERROR ${codeSnapshot.error}',
                        style: TextStyle(color: Colors.red.shade700)));
              } else {
                return const LoadingTileWidget();
              }
            },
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
            width: 18.w,
            height: 18.w,
            decoration: BoxDecoration(
                color: AppColors.tealLight,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.teal.withOpacity(0.3))),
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
