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
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/invitation_tile.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class InvitationScreen extends ConsumerStatefulWidget {
  const InvitationScreen({super.key});

  @override
  ConsumerState<InvitationScreen> createState() => _InvitationScreenState();
}

class _InvitationScreenState extends ConsumerState<InvitationScreen> {
  final Set<String> _expandedDates = {};
  int _visibleGroups = 5;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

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

  void _loadMoreGroups() {
    setState(() {
      _visibleGroups += 5;
    });
  }

  List<Widget> _buildInvitationItems(
    List<Invite> invites,
    List<InviteCode> invitationCodes,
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

                      return Column(
                        children: [
                          // ── Info banner ────────────────────────

                          ScreenNote(
                            text:
                                'View and manage invitations. Tap + to create a new invitation.',
                            icon: Icons.info_outline_rounded,
                            margin: EdgeInsets.symmetric(
                                horizontal: 5.w, vertical: 1.5.h),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                                5.w, 0, 5.w, 1.2.h),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (v) => setState(() {
                                _searchQuery =
                                    v.trim().toLowerCase();
                                _visibleGroups = 5;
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
                                          _visibleGroups = 5;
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
                            child: Builder(builder: (context) {
                              final filtered = _searchQuery.isEmpty
                                  ? invitations
                                  : invitations
                                      .where((inv) => inv.guestName
                                          .toLowerCase()
                                          .contains(_searchQuery))
                                      .toList();
                              return filtered.isEmpty
                                ? _buildEmptyState(context)
                                : Builder(builder: (context) {
                                    final grouped = filtered.sortList();
                                    final totalGroups = grouped.length;
                                    final showing =
                                        _visibleGroups.clamp(0, totalGroups);
                                    return ListView.builder(
                                      physics:
                                          const BouncingScrollPhysics(),
                                      padding: EdgeInsets.only(
                                          top: 0.5.h, bottom: 3.h),
                                      itemCount: showing +
                                          (totalGroups > showing ? 1 : 0),
                                      itemBuilder: (context, index) {
                                        // ── Load more button ──────────
                                        if (index == showing) {
                                          return Padding(
                                            padding: EdgeInsets.symmetric(
                                                horizontal: 5.w,
                                                vertical: 1.h),
                                            child: Center(
                                              child: GestureDetector(
                                                onTap: _loadMoreGroups,
                                                child: Text(
                                                  'Load more',
                                                  style: TextStyle(
                                                    fontSize: 13.5.rf,
                                                    fontWeight:
                                                        FontWeight.w600,
                                                    color: AppColors.teal,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        }

                                        final date =
                                            grouped[index].keys.first;
                                        final invites =
                                            grouped[index][date]!;
                                        final isExpanded =
                                            _expandedDates.contains(date);
                                        final hasMore =
                                            invites.length > 4;
                                        final invitesToShow = isExpanded
                                            ? invites
                                            : hasMore
                                                ? invites.sublist(0, 4)
                                                : invites;
                                        final hiddenCount =
                                            invites.length - 4;

                                        return Padding(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 5.w),
                                          child: Column(
                                            children: [
                                              SectionLabel(title: date),
                                              SizedBox(height: 0.2.h),
                                              Container(
                                                margin: EdgeInsets.only(
                                                    bottom: 1.8.h,
                                                    top: 0.5.h),
                                                decoration: BoxDecoration(
                                                  color: AppColors.surface,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          16),
                                                  border: Border.all(
                                                      color:
                                                          AppColors.border),
                                                ),
                                                padding: EdgeInsets.symmetric(
                                                    horizontal: 3.5.w,
                                                    vertical: 1.2.h),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .start,
                                                  children: [
                                                    // ── Items ────────────────────
                                                    if (invitations.length ==
                                                        invitationCodes
                                                            .length)
                                                      Column(
                                                          children:
                                                              _buildInvitationItems(
                                                                  invitesToShow,
                                                                  invitationCodes)),

                                                    // ── Single expand control ─────
                                                    if (hasMore)
                                                      GestureDetector(
                                                        onTap: () =>
                                                            _toggleDateExpansion(
                                                                date),
                                                        child: Padding(
                                                          padding:
                                                              EdgeInsets.only(
                                                                  top: 1.h,
                                                                  bottom:
                                                                      0.3.h),
                                                          child: Center(
                                                            child: Text(
                                                              isExpanded
                                                                  ? 'See less'
                                                                  : '+ $hiddenCount more',
                                                              style:
                                                                  TextStyle(
                                                                fontSize:
                                                                    11.rf,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                color: AppColors
                                                                    .teal,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    );
                                  });
                            }),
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
            child: Icon(Icons.mail_outline_rounded,
                size: 8.w, color: AppColors.teal),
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
          GestureDetector(
            onTap: () => context.push(AppRoutes.createInvitation),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.2.h),
              decoration: BoxDecoration(
                color: AppColors.teal,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, color: Colors.white, size: 4.5.w),
                  SizedBox(width: 1.5.w),
                  Text('Create Invitation',
                      style: TextStyle(
                          fontSize: 11.rf,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
