// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/model/estate.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/modules/complaints/controller/complaint_controller.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/complaint_chat_list_widget.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/meetings/view/meeting_screen.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';

class ComplaintScreen extends ConsumerStatefulWidget {
  const ComplaintScreen({super.key});

  @override
  ConsumerState<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends ConsumerState<ComplaintScreen> {
  @override
  Widget build(BuildContext context) {
    final userNotifier = ref.read(userProvider.notifier);
    final complaintNotifier = ref.read(complainrControllerProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        title: Text('Complaints', style: AppTextStyles.appBarTitle),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 3.w),
            child: IconButton(
              onPressed: () async {
                context.push(
                  AppRoutes.addComplaints,
                );
              },
              icon: const Icon(Icons.add),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: complaintNotifier.getComplaints,
          builder: ((
            BuildContext context,
            AsyncSnapshot<QuerySnapshot> snapshot,
          ) {
            if (snapshot.hasData) {
              List<Complaint> complaints = snapshot.data!.docs
                  .map(
                    (e) => e.data() as Complaint,
                  )
                  .toList();
        
              complaints.sort(
                (a, b) => a.createdAt.compareTo(b.createdAt),
              );
        
              return StreamBuilder(
                stream: userNotifier.usersStream,
                builder: (
                  context,
                  userSnapshot,
                ) {
                  if (userSnapshot.hasData) {
                    List<EstateUser> users = userSnapshot.data!.docs
                        .map(
                          (e) => EstateUser.fromMap(
                              e.data() as Map<String, dynamic>),
                        )
                        .toList();
        
                    return StreamBuilder(
                      stream: userNotifier.estateStream,
                      builder: (context, estateSnapshot) {
                        if (estateSnapshot.hasData) {
                          List<Estate> estates = estateSnapshot.data!.docs
                              .map(
                                (e) => Estate.fromMap(
                                    e.data() as Map<String, dynamic>),
                              )
                              .toList();
        
                          return StreamBuilder(
                              stream: complaintNotifier.getComplaintConversation,
                              builder: (context, conversationSnapshot) {
                                if (conversationSnapshot.hasData) {
                                  List<ComplaintConversation> conversations =
                                      conversationSnapshot.data!.docs
                                          .map(
                                            (e) =>
                                                e.data() as ComplaintConversation,
                                          )
                                          .toList();
        
                                  return Column(
                                    children: [
                                      const ScreenNote(
                                          text:
                                              'File and track complaints for your estate.'),
                                      Expanded(
                                        child: complaints.isEmpty
                                            ? Center(
                                                child: Text(
                                                  'No complaints found',
                                                  style: AppTextStyles.cardTitle,
                                                ),
                                              )
                                            : ComplaintChatListWidget(
                                                users: users,
                                                complaints: complaints,
                                                complaintConversation:
                                                    conversations,
                                              ),
                                      )
                                    ],
                                  );
                                } else {
                                  return const LoadingMeetingTile();
                                }
                              });
                        } else {
                          return const LoadingMeetingTile();
                        }
                      },
                    );
                  } else {
                    return const LoadingMeetingTile();
                  }
                },
              );
            } else if (snapshot.hasError) {
              return Text('ERROR ${snapshot.error}');
            } else {
              return const LoadingMeetingTile();
            }
          }),
        ),
      ),
    );
  }
}
