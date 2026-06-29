// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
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
  bool _isSigningOff = false;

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

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('estates')
          .doc(widget.complaint.estateId)
          .collection('complaints')
          .doc(widget.complaint.complaintId)
          .snapshots(),
      builder: (context, snapshot) {
        Complaint complaint = widget.complaint;
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          if (data != null) {
            complaint = Complaint.fromMap(data);
          }
        }

        return Stack(
          children: [
            Scaffold(
              backgroundColor: Colors.grey.shade50,
              appBar: AppBar(
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.white,
                title: Row(
                  children: [
                    Container(
                      height: 5.h,
                      width: 5.h,
                      decoration: const BoxDecoration(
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
                actions: [
                  IconButton(
                    icon: Icon(Icons.info_outline, color: AppColors.primary),
                    onPressed: () => _showDetailsBottomSheet(
                      context,
                      complaint,
                      complaintNotifier,
                    ),
                  ),
                ],
              ),
              body: Column(
                children: [
                  // Minimal Top Info Bar
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.topic_outlined, size: 18, color: AppColors.primary),
                        1.5.sW(),
                        Expanded(
                          child: Text(
                            complaint.subjectOfMatter,
                            style: AppTextStyles.cardTitle.copyWith(fontSize: 13.rf),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        buildStatusWidget(complaint.status),
                      ],
                    ),
                  ),

                  if (complaint.status == StatusType.pendingSignoff)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(4.w),
                      color: AppColors.teal.withOpacity(0.08),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.check_circle_outline_rounded, color: AppColors.teal),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Job Ready for Sign-off',
                                  style: TextStyle(
                                    fontSize: 13.rf,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.teal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'The technician has completed the tasks. Please verify and sign off to close this complaint.',
                            style: TextStyle(
                              fontSize: 11.rf,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  _isSigningOff = true;
                                });
                                complaintNotifier
                                    .signOffComplaint(
                                        complaint.complaintId,
                                        userState.user.value!.uid)
                                    .then((_) {
                                  if (mounted) setState(() => _isSigningOff = false);
                                }).catchError((_) {
                                  if (mounted) setState(() => _isSigningOff = false);
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.teal,
                                elevation: 0,
                                padding: EdgeInsets.symmetric(vertical: 1.5.h),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Text(
                                "Sign-off (Job Completed)",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.rf,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Messages Area
                  Expanded(
                    child: StreamBuilder<QuerySnapshot<ComplaintConversation>>(
                      stream: complaintNotifier.getComplaintConversationById(complaint.complaintId),
                      builder: (context, snapshot) {
                        if (snapshot.hasData) {
                          List<ComplaintConversation> conversations = snapshot.data!.docs
                              .map((e) => e.data())
                              .toList();

                          conversations.sort(
                            (a, b) => b.createdAt.compareTo(a.createdAt),
                          );

                          final reverseData = conversations;

                          return ListView.separated(
                            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 2.h),
                            reverse: true,
                            separatorBuilder: (context, index) {
                              return 1.5.sH();
                            },
                            itemCount: reverseData.length,
                            itemBuilder: (context, index) {
                              final msg = reverseData[index];
                              if (msg.message.startsWith('system:')) {
                                var displayMsg = msg.message.replaceFirst('system:', '').trim();
                                if (displayMsg == 'Resident successfully signed off this complaint as completed.') {
                                  displayMsg = 'You successfully signed off this complaint as completed.';
                                }
                                return Center(
                                  child: Container(
                                    margin: EdgeInsets.symmetric(vertical: 1.h),
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: Colors.grey.shade200),
                                    ),
                                    child: Text(
                                      displayMsg,
                                      style: TextStyle(
                                        fontSize: 11.rf,
                                        color: Colors.grey.shade600,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                );
                              }

                              if (!msg.isManger) {
                                final residentUser = widget.users.firstWhere(
                                  (element) => element.uid == complaint.userId,
                                  orElse: () => userState.user.value!,
                                );
                                return UserBubble(
                                  user: residentUser,
                                  complaint: complaint,
                                  conversation: msg,
                                );
                              } else {
                                final sender = widget.users.firstWhere(
                                  (u) => u.uid == msg.uid,
                                  orElse: () => estate,
                                );
                                return ManagerBubble(
                                  manager: sender,
                                  complaint: complaint,
                                  conversation: msg,
                                );
                              }
                            },
                          );
                        } else {
                          final reverseData = List<ComplaintConversation>.from(widget.complaintConversation);
                          reverseData.sort(
                            (a, b) => b.createdAt.compareTo(a.createdAt),
                          );

                          return ListView.separated(
                              padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 2.h),
                              reverse: true,
                              separatorBuilder: (context, index) {
                                return 1.5.sH();
                              },
                              itemCount: reverseData.length,
                              itemBuilder: (context, index) {
                                final msg = reverseData[index];
                                if (msg.message.startsWith('system:')) {
                                  var displayMsg = msg.message.replaceFirst('system:', '').trim();
                                  if (displayMsg == 'Resident successfully signed off this complaint as completed.') {
                                    displayMsg = 'You successfully signed off this complaint as completed.';
                                  }
                                  return Center(
                                    child: Container(
                                      margin: EdgeInsets.symmetric(vertical: 1.h),
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.grey.shade200),
                                      ),
                                      child: Text(
                                        displayMsg,
                                        style: TextStyle(
                                          fontSize: 11.rf,
                                          color: Colors.grey.shade600,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  );
                                }

                                if (!msg.isManger) {
                                  final residentUser = widget.users.firstWhere(
                                    (element) => element.uid == complaint.userId,
                                    orElse: () => userState.user.value!,
                                  );
                                  return UserBubble(
                                    user: residentUser,
                                    complaint: complaint,
                                    conversation: msg,
                                  );
                                } else {
                                  final sender = widget.users.firstWhere(
                                    (u) => u.uid == msg.uid,
                                    orElse: () => estate,
                                  );
                                  return ManagerBubble(
                                    manager: sender,
                                    complaint: complaint,
                                    conversation: msg,
                                  );
                                }
                              });
                        }
                      },
                    ),
                  ),

                  // Input Area
                  Container(
                    decoration: const BoxDecoration(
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
                                      messageController.clear();
                                      await complaintNotifier
                                          .createComplaintConversation(
                                              ComplaintConversation(
                                                id: const Uuid().v4(),
                                                complaintId:
                                                    complaint.complaintId,
                                                createdAt: DateTime.now(),
                                                message: message,
                                                imageUrl: '',
                                                isManger: false,
                                                uid: userState.user.value!.uid,
                                              ),
                                              complaint,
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
            ),
            Visibility(
              visible: complaintState.loadingState == ComplaintLoadingState.loading && _isSigningOff,
              child: const LoadingWidget(
                message: 'Processing sign-off...',
              ),
            ),
          ],
        );
      },
    );
  }

  void _showDetailsBottomSheet(
    BuildContext outerContext,
    Complaint complaint,
    ComplaintController complaintNotifier,
  ) {
    showModalBottomSheet(
      context: outerContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (scrollContext, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 8),
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: EdgeInsets.fromLTRB(5.w, 1.h, 5.w, 3.h),
                      children: [
                        Text(
                          'Complaint Details',
                          style: AppTextStyles.cardTitle.copyWith(fontSize: 18.rf),
                        ),
                        const SizedBox(height: 20),
                        _buildDetailSection(
                          title: 'Subject of Matter',
                          child: Text(
                            complaint.subjectOfMatter,
                            style: AppTextStyles.subHeadings.copyWith(
                              fontSize: 14.rf,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildDetailSection(
                          title: 'Status',
                          child: Row(
                            children: [
                              buildStatusWidget(complaint.status),
                            ],
                          ),
                        ),
                        if (complaint.isFacilityMaintenance) ...[
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: _buildBadgeDetailCard(
                                  title: 'Category',
                                  value: complaint.category ?? 'N/A',
                                  icon: Icons.category_outlined,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildBadgeDetailCard(
                                  title: 'Priority',
                                  value: complaint.priority ?? 'N/A',
                                  icon: Icons.priority_high_rounded,
                                  valueColor: _getPriorityColor(complaint.priority),
                                ),
                              ),
                            ],
                          ),
                          if (complaint.assignedTechnicianName != null) ...[
                            const SizedBox(height: 20),
                            _buildDetailSection(
                              title: 'Assigned Technician',
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: AppColors.tealLight,
                                      child: Icon(Icons.engineering_outlined, color: AppColors.teal),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            complaint.assignedTechnicianName!,
                                            style: AppTextStyles.cardTitle.copyWith(fontSize: 14.rf),
                                          ),
                                          Text(
                                            'Technician',
                                            style: AppTextStyles.hintText.copyWith(fontSize: 12.rf),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          if (complaint.linkedBillId != null && complaint.linkedBillId!.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            _buildDetailSection(
                              title: 'Linked Bill',
                              child: StreamBuilder<DocumentSnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('estates')
                                    .doc(complaint.estateId)
                                    .collection('one_time_bills')
                                    .doc(complaint.linkedBillId)
                                    .snapshots(),
                                builder: (context, billSnapshot) {
                                  if (!billSnapshot.hasData || !billSnapshot.data!.exists) {
                                    return const SizedBox.shrink();
                                  }
                                  final billData = billSnapshot.data!.data() as Map<String, dynamic>?;
                                  if (billData == null) return const SizedBox.shrink();

                                  final bill = OneTimeBill.fromMap(billData);
                                  final userState = ref.read(userProvider);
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
                                              Navigator.pop(modalContext); // Close details sheet first
                                              showModalBottomSheet(
                                                context: outerContext,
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
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDetailSection({required String title, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: AppTextStyles.hintText.copyWith(
            fontSize: 11.rf,
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade500,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }

  Widget _buildBadgeDetailCard({
    required String title,
    required String value,
    required IconData icon,
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: Colors.grey.shade500),
              const SizedBox(width: 4),
              Text(
                title,
                style: AppTextStyles.hintText.copyWith(
                  fontSize: 11.rf,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 14.rf,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Color _getPriorityColor(String? priority) {
    switch (priority?.toLowerCase()) {
      case 'high':
      case 'critical':
        return Colors.red.shade700;
      case 'medium':
        return Colors.orange.shade700;
      case 'low':
        return Colors.green.shade700;
      default:
        return AppColors.textPrimary;
    }
  }
}
