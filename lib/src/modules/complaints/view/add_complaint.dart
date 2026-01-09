import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/modules/complaints/controller/complaint_controller.dart';
import 'package:filter_housing_management_app/src/modules/complaints/state/complaint_state.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:sizer/sizer.dart';
import 'package:uuid/uuid.dart';

class AddComplaintScreen extends ConsumerStatefulWidget {
  const AddComplaintScreen({super.key});

  @override
  ConsumerState<AddComplaintScreen> createState() => _AddComplaintScreenState();
}

class _AddComplaintScreenState extends ConsumerState<AddComplaintScreen> {
  final formKey = GlobalKey<FormState>();
  final subjectOfMatter = TextEditingController();
  final actualComplain = TextEditingController();

  @override
  void dispose() {
    subjectOfMatter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final complaintNotifier = ref.read(complainrControllerProvider.notifier);
    final complaintState = ref.watch(complainrControllerProvider);
    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: Text('Create Complaints', style: AppTextStyles.appBarTitle),
          ),
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 5.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Form(
                        key: formKey,
                        child: Column(
                          children: [
                            2.sH(),
                            AppTextFormField(
                              title: 'Subject of Matter',
                              hint:
                                  'Input the subject of matter of your complain',
                              controller: subjectOfMatter,
                              validator: (value) {
                                if (value!.isEmpty) {
                                  return 'Enter the subject of matter';
                                }
                                return null;
                              },
                            ),
                            3.sH(),
                            AppTextFormField(
                              title: 'Write down your complain',
                              hint:
                                  'You can leave your complains here for the estate',
                              controller: actualComplain,
                              validator: (value) {
                                if (value!.isEmpty) {
                                  return 'Enter your complain';
                                }
                                return null;
                              },
                              minLines: 5,
                            ),
                            3.sH(),
                            InkWell(
                              onTap: () {
                                complaintNotifier.pickImage();
                              },
                              child: Card(
                                elevation: 0,
                                color: AppColors.pofileImageCard,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    side:
                                        BorderSide(color: AppColors.greyStroke)),
                                child: complaintState.file != null
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: SizedBox(
                                          height: 18.h,
                                          width: double.infinity,
                                          child: Image.file(
                                            complaintState.file!,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      )
                                    : Padding(
                                        padding:
                                            EdgeInsets.symmetric(horizontal: 8.w),
                                        child: SizedBox(
                                          height: 18.h,
                                          width: double.infinity,
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: AppColors.greyLight,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: SvgPicture.asset(
                                                  AppAssets.alert,
                                                ),
                                              ),
                                              2.sH(),
                                              Text('Click to upload',
                                                  style: AppTextStyles
                                                      .buttonTextStyle
                                                      .copyWith(
                                                    color: AppColors
                                                        .greyTextProfileCard,
                                                  )),
                                              Text(
                                                ' PNG or JPG (max. 800x400px)',
                                                style: AppTextStyles.hintText,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            5.sH(),
                          ],
                        ),
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (formKey.currentState!.validate()) {
                        DateTime time = DateTime.now();
            
                        final complaintId = const Uuid().v4();
                        final complaintConversationId = const Uuid().v4();
            
                        Complaint complaint = Complaint(
                          complaintId: complaintId,
                          userId: ref.read(userProvider).user.value!.uid,
                          estateId: ref.read(userProvider).user.value!.estateId,
                          subjectOfMatter: subjectOfMatter.text,
                          status: StatusType.pending,
                          updatedAt: time,
                          createdAt: time,
                        );
            
                        ComplaintConversation complaintCoversation =
                            ComplaintConversation(
                          id: complaintConversationId,
                          complaintId: complaintId,
                          createdAt: time,
                          message: actualComplain.text,
                          imageUrl: '',
                          isManger: false,
                          uid: ref.read(userProvider).user.value!.uid,
                        );
            
                        complaintNotifier.createComplaint(
                          complaint: complaint,
                          convesation: complaintCoversation,
                          context: context,
                        );
                      }
                    },
                    child: const Text('Create complaint'),
                  ),
                  3.sH(),
                ],
              ),
            ),
          ),
        ),
        Visibility(
          visible: complaintState.loadingState == ComplaintLoadingState.loading,
          child: const LoadingWidget(),
        )
      ],
    );
  }
}
