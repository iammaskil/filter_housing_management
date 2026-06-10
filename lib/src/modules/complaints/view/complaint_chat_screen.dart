// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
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
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/optional_bill_payment_sheet.dart';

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
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(

        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Row(
          children: [
            Container(
              height: 5.h,
              width: 5.h,
              decoration: BoxDecoration(
                shape: BoxShape.circle,

              ),
              child: ClipOval(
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
                        child:
                            Icon(Icons.business, color: Colors.grey.shade600),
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
                    style: AppTextStyles.cardTitle.copyWith(fontSize: 16),
                  ),
                  Text(
                    estate.address,
                    style: AppTextStyles.subHeadings.copyWith(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Complaint Header Card
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
            decoration: BoxDecoration(
              color: Colors.white,

            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.topic_outlined,
                        size: 18, color: AppColors.primary),
                    1.sW(),
                    Expanded(
                      child: Text(
                        widget.complaint.subjectOfMatter,
                        style: AppTextStyles.cardTitle.copyWith(fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                1.sH(),
                Row(
                  children: [
                    Text(
                      "Status: ",
                      style: AppTextStyles.estateInfoCardText.copyWith(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    buildStatusWidget(widget.complaint.status),
                  ],
                ),
                if (widget.complaint.isFacilityMaintenance) ...[
                  1.5.sH(),
                  Divider(color: Colors.grey.shade200),
                  1.sH(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Category", style: AppTextStyles.hintText.copyWith(fontSize: 11)),
                          Text(widget.complaint.category ?? "N/A", style: AppTextStyles.cardTitle.copyWith(fontSize: 13)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text("Priority", style: AppTextStyles.hintText.copyWith(fontSize: 11)),
                          Text(widget.complaint.priority ?? "N/A", style: AppTextStyles.cardTitle.copyWith(fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                  if (widget.complaint.assignedTechnicianName != null) ...[
                    1.5.sH(),
                    Row(
                      children: [
                        Icon(Icons.engineering_outlined, size: 16, color: Colors.grey.shade600),
                        1.sW(),
                        Text(
                          "Assigned to: ${widget.complaint.assignedTechnicianName}",
                          style: AppTextStyles.estateInfoCardText.copyWith(fontSize: 12, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ],
                  if (widget.complaint.status == StatusType.pendingSignoff) ...[
                    2.sH(),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          // Sign off action
                          complaintNotifier.signOffComplaint(widget.complaint.complaintId, userState.user.value!.uid);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.teal,
                          padding: EdgeInsets.symmetric(vertical: 1.5.h),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text("Sign-off (Job Completed)", style: TextStyle(color: Colors.white, fontSize: 13.rf, fontWeight: FontWeight.bold)),
                      ),
                    )
                  ],
                  if (widget.complaint.linkedBillId != null && widget.complaint.linkedBillId!.isNotEmpty) ...[
                    2.sH(),
                    StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('estates')
                          .doc(widget.complaint.estateId)
                          .collection('one_time_bills')
                          .doc(widget.complaint.linkedBillId)
                          .snapshots(),
                      builder: (context, billSnapshot) {
                        if (!billSnapshot.hasData || !billSnapshot.data!.exists) {
                          return const SizedBox.shrink();
                        }
                        final billData = billSnapshot.data!.data() as Map<String, dynamic>?;
                        if (billData == null) return const SizedBox.shrink();

                        final bill = OneTimeBill.fromMap(billData);
                        final currentUser = userState.user.value!;
                        final isPaid = bill.isPaidByResident(currentUser.uid) ||
                            (currentUser.isMember &&
                                currentUser.principalResidentId != null &&
                                bill.isPaidByResident(currentUser.principalResidentId!));

                        return Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
                          decoration: BoxDecoration(
                            color: isPaid ? AppColors.teal.withOpacity(0.08) : Colors.amber.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isPaid ? AppColors.teal.withOpacity(0.3) : Colors.amber.shade300,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isPaid ? Icons.check_circle_outline_rounded : Icons.info_outline_rounded,
                                color: isPaid ? AppColors.teal : Colors.amber.shade800,
                              ),
                              SizedBox(width: 2.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isPaid ? 'Damage Bill Paid' : 'Damage Bill Pending',
                                      style: TextStyle(
                                        fontSize: 12.rf,
                                        fontWeight: FontWeight.bold,
                                        color: isPaid ? AppColors.teal : Colors.amber.shade900,
                                      ),
                                    ),
                                    SizedBox(height: 0.5.h),
                                    Text(
                                      'Amount: ₦${bill.amount}',
                                      style: TextStyle(
                                        fontSize: 10.rf,
                                        color: isPaid ? Colors.grey.shade700 : Colors.amber.shade900.withOpacity(0.8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!isPaid && !bill.isExpired)
                                ElevatedButton(
                                  onPressed: () {
                                    showModalBottomSheet(
                                      context: context,
                                      isScrollControlled: true,
                                      backgroundColor: Colors.white,
                                      shape: const RoundedRectangleBorder(
                                        borderRadius: BorderRadius.vertical(
                                            top: Radius.circular(20)),
                                      ),
                                      builder: (_) => OptionalBillPaymentSheet(
                                        bill: bill,
                                        unitMultiplier: 1,
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  child: Text('Pay Now', style: TextStyle(color: Colors.white, fontSize: 10.rf)),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ],
            ),
          ),

          // Messages Area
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
                    padding:
                        EdgeInsets.symmetric(horizontal: 3.w, vertical: 2.h),
                    reverse: true,
                    separatorBuilder: (context, index) {
                      return 1.5.sH();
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
                      padding:
                          EdgeInsets.symmetric(horizontal: 3.w, vertical: 2.h),
                      reverse: true,
                      separatorBuilder: (context, index) {
                        return 1.5.sH();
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
                      });
                }
              },
            ),
          ),

          // Input Area
          Container(
            decoration: BoxDecoration(
              color: Colors.white,

            ),
            padding: EdgeInsets.fromLTRB(3.w, 1.5.h, 3.w, 2.h),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (complaintState.file != null) ...[
                    Container(
                      margin: EdgeInsets.only(bottom: 1.h),
                      height: 12.h,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),

                      ),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              complaintState.file!,
                              fit: BoxFit.cover,
                              width: double.infinity,
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: InkWell(
                              onTap: () {
                                complaintNotifier.removeImage();
                              },
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.black.withOpacity(0.6),
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          )
                        ],
                      ),
                    ),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.grey.shade200,
                              width: 1,
                            ),
                          ),
                          child: Form(
                            key: formKey,
                            child: TextFormField(
                              style: AppTextStyles.subHeadings.copyWith(
                                color: AppColors.textColor,
                                fontSize: 14,
                              ),
                              controller: messageController,
                              maxLines: null,
                              textInputAction: TextInputAction.newline,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: Colors.transparent,
                                suffixIcon: Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: IconButton(
                                    onPressed: () {
                                      complaintNotifier.pickImage();
                                    },
                                    icon: Icon(
                                      Icons.image_outlined,
                                      color: Colors.grey.shade600,
                                      size: 22,
                                    ),
                                  ),
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                focusedErrorBorder: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 5.w,
                                  vertical: 1.5.h,
                                ),
                                hintStyle: AppTextStyles.hintText.copyWith(
                                  fontSize: 14,
                                  color: Colors.grey.shade500,
                                ),
                                hintText: 'Type a message...',
                              ),
                              validator: (value) {
                                if (value!.isEmpty) {
                                  return 'Message cannot be empty';
                                }
                                return null;
                              },
                            ),
                          ),
                        ),
                      ),
                      2.sW(),
                      Container(
                        height: 50,
                        width: 50,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,

                        ),
                        child: IconButton(
                          onPressed: () async {
                            closeKeyboard(context);
                            if (formKey.currentState!.validate()) {
                              final message = messageController.text;
                              final file = complaintState.file;
                              messageController.clear();
                              complaintNotifier.removeImage();
                              await complaintNotifier
                                  .createComplaintConversation(
                                      ComplaintConversation(
                                        id: const Uuid().v4(),
                                        complaintId:
                                            widget.complaint.complaintId,
                                        createdAt: DateTime.now(),
                                        message: message,
                                        imageUrl: '',
                                        isManger: false,
                                        uid: userState.user.value!.uid,
                                      ),
                                      widget.complaint,
                                      context);
                            }
                          },
                          icon: const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      )
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
