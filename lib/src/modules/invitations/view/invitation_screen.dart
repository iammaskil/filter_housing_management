import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart'; // Add this import
import 'package:filter_housing_management_app/src/common/widgets/loading_tile_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/invitation_tile.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';

class InvitationScreen extends ConsumerStatefulWidget {
  const InvitationScreen({super.key});

  @override
  ConsumerState<InvitationScreen> createState() => _InvitationScreenState();
}

class _InvitationScreenState extends ConsumerState<InvitationScreen> {
  // Track expanded state for each date
  final Set<String> _expandedDates = {};

  void _toggleDateExpansion(String date) {
    setState(() {
      if (_expandedDates.contains(date)) {
        _expandedDates.remove(date);
      } else {
        _expandedDates.add(date);
      }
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
        Padding(
          padding: EdgeInsets.symmetric(
            vertical: 1.h,
          ),
          child: InvitationTile(
            inviteCode: inviteCode,
            invite: invite,
          ),
        ),
      );

      if (i != invites.length - 1) {
        children.add(
          FadingDivider(horizontalPadding: 3.w, verticalPadding: 0.8.h),
        );
      }
    }

    return children;
  }

  @override
  Widget build(BuildContext context) {
    final inviteNotifier = ref.read(invitationControllerProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        title: Text('Invitation', style: AppTextStyles.appBarTitle),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 3.w),
            child: IconButton(
              onPressed: () {
                context.push(AppRoutes.createInvitation);
              },
              icon: const Icon(Icons.add),
            ),
          ),
        ],
      ),
      body: FeatureAccessGuard(
        feature: FeatureName.invitations,
        child: SafeArea(
          child: StreamBuilder<QuerySnapshot>(
            stream: inviteNotifier.inviteCodes,
            builder: ((context, codeSnapshot) {
              if (codeSnapshot.hasData) {
                List<InviteCode> invitationCodes = [];

                for (var data in codeSnapshot.data!.docs) {
                  invitationCodes.add(
                    InviteCode.fromMap(data.data() as Map<String, dynamic>),
                  );
                }

                return StreamBuilder(
                  stream: inviteNotifier.inviteStream,
                  builder: (BuildContext context,
                      AsyncSnapshot<QuerySnapshot> snapshot) {
                    if (snapshot.hasData) {
                      List<Invite> invitations = [];
                      for (var data in snapshot.data!.docs) {
                        invitations.add(Invite.fromMap(
                            data.data() as Map<String, dynamic>));
                      }

                      return Column(
                        children: [
                          const ScreenNote(
                              text:
                                  'View and manage invitations. Tap + to create a new invitation.'),
                          Expanded(
                            child: invitations.isEmpty
                                ? Center(
                                    child: Text(
                                      'No invitations found',
                                      style: AppTextStyles.cardTitle,
                                    ),
                                  )
                                : ListView.builder(
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: invitations.sortList().length,
                                    itemBuilder: (context, index) {
                                      final date = invitations
                                          .sortList()[index]
                                          .keys
                                          .first;
                                      final invites =
                                          invitations.sortList()[index][date]!;

                                      final bool isExpanded =
                                          _expandedDates.contains(date);
                                      final bool hasMoreThanFour =
                                          invites.length > 4;

                                      // Determine which invitations to show
                                      final invitesToShow = isExpanded
                                          ? invites
                                          : hasMoreThanFour
                                              ? invites.sublist(0, 4)
                                              : invites;

                                      return Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 5.w,
                                        ),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(15),
                                            color: Colors.white,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withOpacity(0.08),
                                                offset: const Offset(0, 2),
                                                blurRadius: 8,
                                              ),
                                            ],
                                          ),
                                          margin: EdgeInsets.only(
                                              bottom: 1.8.h, top: 0.5.h),
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 3.w,
                                            vertical: 1.h,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              1.sH(),
                                              Padding(
                                                padding: EdgeInsets.only(
                                                  left: 2.w,
                                                  bottom: 1.2.h,
                                                ),
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Text(
                                                      date,
                                                      style: AppTextStyles
                                                          .cardTitle
                                                          .copyWith(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color:
                                                            AppColors.greyText,
                                                        letterSpacing: -0.1,
                                                      ),
                                                    ),
                                                    if (hasMoreThanFour)
                                                      InkWell(
                                                        onTap: () =>
                                                            _toggleDateExpansion(
                                                                date),
                                                        child: Text(
                                                          isExpanded
                                                              ? 'See less'
                                                              : 'See more',
                                                          style: AppTextStyles
                                                              .textButton,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                              if (invitations.length ==
                                                  invitationCodes.length)
                                                Column(
                                                  children:
                                                      _buildInvitationItems(
                                                    invitesToShow,
                                                    invitationCodes,
                                                  ),
                                                ),
                                              // Show count when collapsed
                                              if (!isExpanded &&
                                                  hasMoreThanFour)
                                                Padding(
                                                  padding: EdgeInsets.only(
                                                      top: 0.8.h),
                                                  child: Center(
                                                    child: Text(
                                                      '+ ${invites.length - 4} more invitations',
                                                      style: AppTextStyles
                                                          .smallLabel
                                                          .copyWith(
                                                        color:
                                                            AppColors.primary,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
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
                return Text('ERROR ${codeSnapshot.error}');
              } else {
                return const LoadingTileWidget();
              }
            }),
          ),
        ),
      ),
    );
  }
}
