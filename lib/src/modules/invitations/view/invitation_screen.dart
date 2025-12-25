import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_tile_widget.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/invitation_tile.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';

class InvitationScreen extends ConsumerWidget {
  const InvitationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inviteNotifier = ref.read(invitationControllerProvider.notifier);
    return Scaffold(
        appBar: AppBar(
          title: const Text('Invitation'),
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
        body: StreamBuilder<QuerySnapshot>(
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
                      invitations.add(
                          Invite.fromMap(data.data() as Map<String, dynamic>));
                    }

                    return invitations.isEmpty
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
                              final date =
                                  invitations.sortList()[index].keys.first;
                              final invites =
                                  invitations.sortList()[index][date];

                              return Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 5.w,
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(15),
                                      color: Colors.white,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.2),
                                          offset: const Offset(0, 6),
                                          blurRadius: 15,
                                        ),
                                      ]),
                                  margin:
                                      EdgeInsets.only(bottom: 1.5.h, top: 1.h),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 4.w,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      2.sH(),
                                      Padding(
                                        padding: EdgeInsets.only(left: 3.w),
                                        child: Text(
                                          date,
                                          style:
                                              AppTextStyles.cardTitle.copyWith(
                                            color: AppColors.greyText,
                                          ),
                                        ),
                                      ),
                                      1.2.sH(),
                                      invitations.length !=
                                              invitationCodes.length
                                          ? const SizedBox()
                                          : Column(
                                              children: invites!.map((invite) {
                                                InviteCode inviteCode =
                                                    invitationCodes.firstWhere(
                                                        (element) =>
                                                            element.inviteId ==
                                                            invite.inviteId);
                                                return InvitationTile(
                                                  inviteCode: inviteCode,
                                                  invite: invite,
                                                );
                                              }).toList(),
                                            ),
                                      2.sH()
                                    ],
                                  ),
                                ),
                              );
                            });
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
        ));
  }
}
