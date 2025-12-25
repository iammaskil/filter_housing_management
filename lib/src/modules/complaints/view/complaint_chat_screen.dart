// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/modules/complaints/state/complaint_state.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/build_status_widget.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/user_bubble.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/manager_bubble.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/modules/complaints/controller/complaint_controller.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:uuid/uuid.dart';

class ComplaintChatScreen extends ConsumerStatefulWidget {
  final Complaint complaint;
  final List<EstateUser> users;
  final List<ComplaintConversation> complaintConversation;
  const ComplaintChatScreen({
    super.key,
    required this.complaint,
    required this.users,
    required this.complaintConversation,
  });

  @override
  ConsumerState<ComplaintChatScreen> createState() =>
      _ComplaintChatScreenState();
}

class _ComplaintChatScreenState extends ConsumerState<ComplaintChatScreen> {
  final messageController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    EstateUser estate = widget.users.firstWhere((element) =>
        element.estateId == widget.complaint.estateId &&
        element.userType == UserType.manager);

    final userNotfier = ref.read(userProvider.notifier);
    final userState = ref.read(userProvider);
    final complaintNotifier = ref.read(complainrControllerProvider.notifier);
    final complaintState = ref.watch(complainrControllerProvider);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipOval(
              child: SizedBox(
                height: 5.h,
                width: 5.h,
                child: estate.imageUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: estate.imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => const LoadingImage(),
                        errorWidget: (context, url, error) =>
                            const Icon(Icons.error),
                      )
                    : Container(
                        color: Colors.grey.shade300,
                      ),
              ),
            ),
            3.sW(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    estate.name,
                    style: AppTextStyles.cardTitle.copyWith(
                      fontSize: 14.sp,
                    ),
                  ),
                  Text(estate.address, style: AppTextStyles.subHeadings)
                ],
              ),
            ),
          ],
        ),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 3.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Divider(
              color: AppColors.greyStroke,
            ),
            Text(
              'Topic: ${widget.complaint.subjectOfMatter}',
              style: AppTextStyles.cardTitle.copyWith(fontSize: 13.sp),
            ),
            Row(
              children: [
                Text(
                  "Status - ",
                  style: AppTextStyles.estateInfoCardText.copyWith(
                    // fontSize: 9.sp,
                  ),
                ),
                buildStatusWidget(widget.complaint.status)
              ],
            ),
            Divider(
              color: AppColors.greyStroke,
            ),
            Expanded(
              child: StreamBuilder(
                stream: complaintNotifier
                    .getComplaintConversationById(widget.complaint.complaintId),
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    List<ComplaintConversation> conversations =
                        (snapshot.data as QuerySnapshot)
                            .docs
                            .map(
                              (e) => e.data() as ComplaintConversation,
                            )
                            .toList();

                    conversations.sort(
                      (a, b) => b.createdAt.compareTo(a.createdAt),
                    );

                    final reverseData = conversations;

                    return ListView.separated(
                      reverse: true,
                      separatorBuilder: (context, index) {
                        return 1.sH();
                      },
                      itemCount: reverseData.length,
                      itemBuilder: (context, index) {
                        if (!reverseData[index].isManger) {
                          return ManagerBubble(
                            complaint: widget.complaint,
                            conversation: reverseData[index],
                            manager: widget.users.firstWhere((element) =>
                                element.uid == widget.complaint.userId),
                          );
                        } else {
                          return UserBubble(
                              user: estate,
                              complaint: widget.complaint,
                              conversation: reverseData[index]);
                        }
                      },
                    );
                  } else {
                    final reverseData = widget.complaintConversation;

                    return ListView.separated(
                        reverse: true,
                        separatorBuilder: (context, index) {
                          return 1.sH();
                        },
                        itemCount: reverseData.length,
                        itemBuilder: (context, index) {
                          if (reverseData[index].isManger) {
                            return ManagerBubble(
                              complaint: widget.complaint,
                              conversation: reverseData[index],
                              manager: estate,
                            );
                          } else {
                            return UserBubble(
                                user: widget.users.firstWhere((element) =>
                                    element.uid == widget.complaint.userId),
                                complaint: widget.complaint,
                                conversation: reverseData[index]);
                          }
                        });
                  }
                },
              ),
            ),
            2.sH(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                            color: AppColors.greyButtonLight,
                            border: Border.all(
                              color: AppColors.greyStroke,
                            ),
                            borderRadius: BorderRadius.circular(8)),
                        child: Column(
                          children: [
                            complaintState.file != null
                                ? Stack(
                                    children: [
                                      Container(
                                        height: 15.h,
                                        decoration: BoxDecoration(
                                          boxShadow: [
                                            BoxShadow(
                                              blurRadius: 10,
                                              color:
                                                  Colors.black.withOpacity(0.1),
                                            ),
                                          ],
                                        ),
                                        child: Image.file(
                                          complaintState.file!,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      Align(
                                        alignment: Alignment.topRight,
                                        child: InkWell(
                                          onTap: () {
                                            complaintNotifier.removeImage();
                                          },
                                          child: Container(
                                            margin: const EdgeInsets.all(8),
                                            padding: const EdgeInsets.all(4),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: AppColors.primary,
                                            ),
                                            child: const Icon(Icons.clear),
                                          ),
                                        ),
                                      )
                                    ],
                                  )
                                : const SizedBox(),
                            SizedBox(
                              height: 50,
                              child: Form(
                                key: formKey,
                                child: TextFormField(
                                  style: AppTextStyles.subHeadings
                                      .copyWith(color: AppColors.textColor),
                                  controller: messageController,
                                  decoration: InputDecoration(
                                    filled: true,
                                    suffixIcon: InkWell(
                                        onTap: () {
                                          complaintNotifier.pickImage();
                                        },
                                        child: const Padding(
                                          padding: EdgeInsets.all(8.0),
                                          child: Icon(Icons.photo),
                                        )),
                                    disabledBorder: const OutlineInputBorder(
                                        borderSide: BorderSide.none),
                                    enabledBorder: const OutlineInputBorder(
                                        borderSide: BorderSide.none),
                                    focusedBorder: const OutlineInputBorder(
                                        borderSide: BorderSide.none),
                                    focusedErrorBorder:
                                        const OutlineInputBorder(
                                            borderSide: BorderSide.none),
                                    errorBorder: const OutlineInputBorder(
                                        borderSide: BorderSide.none),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 5.w,
                                      vertical: 2.h,
                                    ),
                                    hintStyle: AppTextStyles.hintText,
                                    hintText: 'Message',
                                  ),
                                  validator: (value) {
                                    if (value!.isEmpty) {
                                      return 'Message can not be empty';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    2.sW(),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          closeKeyboard(context);
                          if (formKey.currentState!.validate()) {
                            await complaintNotifier.createComplaintConversation(
                                ComplaintConversation(
                                  id: const Uuid().v4(),
                                  complaintId: widget.complaint.complaintId,
                                  createdAt: DateTime.now(),
                                  message: messageController.text,
                                  imageUrl: '',
                                  isManger: false,
                                  uid: userState.user.value!.uid,
                                ),
                                widget.complaint,
                                context);
                            complaintNotifier.removeImage();
                            messageController.clear();
                          }
                        },
                        child: complaintState.loadingState ==
                                ComplaintLoadingState.loading
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_rounded),
                      ),
                    )
                  ],
                ),
              ],
            ),
            2.sH(),
          ],
        ),
      ),
    );
  }
}
