// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/model/estate.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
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
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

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
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
        title: 'COMPLAINTS',
        subtitle: 'Files & Track Issues',
        action: [
          Padding(
            padding: EdgeInsets.only(right: 3.w),
            child: GestureDetector(
              onTap: () => context.push(AppRoutes.addComplaints),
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
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: complaintNotifier.getComplaints,
          builder:
              (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
            if (snapshot.hasData) {
              List<Complaint> complaints = snapshot.data!.docs
                  .map((e) => e.data() as Complaint)
                  .toList()
                ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

              return StreamBuilder(
                stream: userNotifier.usersStream,
                builder: (context, userSnapshot) {
                  if (userSnapshot.hasData) {
                    List<EstateUser> users = userSnapshot.data!.docs
                        .map((e) => EstateUser.fromMap(
                            e.data() as Map<String, dynamic>))
                        .toList();

                    return StreamBuilder(
                      stream: userNotifier.estateStream,
                      builder: (context, estateSnapshot) {
                        if (estateSnapshot.hasData) {
                          List<Estate> estates = estateSnapshot.data!.docs
                              .map((e) => Estate.fromMap(
                                  e.data() as Map<String, dynamic>))
                              .toList();

                          return StreamBuilder(
                            stream: complaintNotifier.getComplaintConversation,
                            builder: (context, conversationSnapshot) {
                              if (conversationSnapshot.hasData) {
                                List<ComplaintConversation> conversations =
                                    conversationSnapshot.data!.docs
                                        .map((e) =>
                                            e.data() as ComplaintConversation)
                                        .toList();

                                return Column(
                                  children: [
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 5.w, vertical: 1.5.h),
                                      child: const ScreenNote(
                                        text:
                                            'File and track complaints for your estate.',
                                      ),
                                    ),

                                    Expanded(
                                      child: complaints.isEmpty
                                          ? _buildEmptyState(context)
                                          : ComplaintChatListWidget(
                                              users: users,
                                              complaints: complaints,
                                              complaintConversation:
                                                  conversations,
                                            ),
                                    ),
                                  ],
                                );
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
                  } else {
                    return const LoadingMeetingTile();
                  }
                },
              );
            } else if (snapshot.hasError) {
              return Center(
                  child: Text('ERROR ${snapshot.error}',
                      style: TextStyle(color: Colors.red.shade700)));
            } else {
              return const LoadingMeetingTile();
            }
          },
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
              border: Border.all(color: AppColors.teal.withOpacity(0.3)),
            ),
            child:
                Icon(Icons.report_outlined, size: 8.w, color: AppColors.teal),
          ),
          SizedBox(height: 2.h),
          Text('No complaints yet',
              style: TextStyle(
                  fontSize: 13.rf,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          SizedBox(height: 0.8.h),
          Text('Tap + to file a new complaint',
              style:
                  TextStyle(fontSize: 10.rf, color: AppColors.textSecondary)),
          SizedBox(height: 2.h),
          GestureDetector(
            onTap: () => context.push(AppRoutes.addComplaints),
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
                  Text('File a Complaint',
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
