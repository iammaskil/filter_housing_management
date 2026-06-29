import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/modules/complaints/controller/complaint_controller.dart';
import 'package:filter_housing_management_app/src/modules/complaints/state/complaint_state.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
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
  String? selectedCategory;
  String? selectedPriority;

  final List<String> _categories = [
    'Plumbing',
    'Electrical',
    'Carpentry',
    'Cleaning',
    'Damage Report',
    'General',
    'Other'
  ];

  final List<String> _priorities = ['Low', 'Medium', 'High', 'Emergency'];

  @override
  void dispose() {
    subjectOfMatter.dispose();
    actualComplain.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final complaintNotifier = ref.read(complainrControllerProvider.notifier);
    final complaintState = ref.watch(complainrControllerProvider);
    final user = ref.watch(userProvider).user.value;
    final isFMEnabled = user?.features?.facilityManagement ?? false;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.bgBase,
          appBar: CustomAppBar(
            title: 'NEW COMPLAINT',
            subtitle: 'Report an Issue',
          ),
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                        horizontal: 5.w, vertical: 2.h),
                    child: Form(
                      key: formKey,
                      child: Column(
                        children: [
                          const ScreenNote(
                            text:
                                'Describe the issue you\'re experiencing so we can help resolve it.',
                          ),
                          SizedBox(height: 2.h),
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
                          SizedBox(height: 3.h),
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
                          SizedBox(height: 3.h),

                          if (isFMEnabled) ...[
                            DropdownButtonFormField<String>(
                              decoration: InputDecoration(
                                labelText: 'Category',
                                labelStyle: TextStyle(
                                  fontSize: 12.rf,
                                  fontWeight: FontWeight.w500,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: AppColors.border),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: AppColors.border),
                                ),
                              ),
                              value: selectedCategory,
                              items: _categories.map((c) {
                                return DropdownMenuItem(value: c, child: Text(c, style: TextStyle(fontSize: 13.rf)));
                              }).toList(),
                              onChanged: (val) => setState(() => selectedCategory = val),
                              validator: (val) {
                                if (val == null || val.isEmpty) return 'Select a category';
                                return null;
                              },
                            ),
                            SizedBox(height: 3.h),
                            DropdownButtonFormField<String>(
                              decoration: InputDecoration(
                                labelText: 'Priority',
                                labelStyle: TextStyle(
                                  fontSize: 12.rf,
                                  fontWeight: FontWeight.w500,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: AppColors.border),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: AppColors.border),
                                ),
                              ),
                              value: selectedPriority,
                              items: _priorities.map((p) {
                                return DropdownMenuItem(value: p, child: Text(p, style: TextStyle(fontSize: 13.rf)));
                              }).toList(),
                              onChanged: (val) => setState(() => selectedPriority = val),
                              validator: (val) {
                                if (val == null || val.isEmpty) return 'Select a priority';
                                return null;
                              },
                            ),
                            SizedBox(height: 3.h),
                          ],

                          // ── Image Upload ──────────────────────
                          GestureDetector(
                            onTap: () => complaintNotifier.pickImage(),
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border:
                                    Border.all(color: AppColors.border),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: complaintState.file != null
                                  ? SizedBox(
                                      height: 18.h,
                                      width: double.infinity,
                                      child: Image.file(
                                        complaintState.file!,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  : Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 8.w),
                                      child: SizedBox(
                                        height: 18.h,
                                        width: double.infinity,
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: AppColors.tealLight,
                                                shape: BoxShape.circle,
                                              ),
                                              child: SvgPicture.asset(
                                                  AppAssets.alert),
                                            ),
                                            SizedBox(height: 1.5.h),
                                            Text('Click to upload',
                                                style: TextStyle(
                                                  fontSize: 11.rf,
                                                  fontWeight:
                                                      FontWeight.w600,
                                                  color: AppColors
                                                      .textPrimary,
                                                )),
                                            SizedBox(height: 0.5.h),
                                            Text(
                                              'PNG or JPG (max. 800x400px)',
                                              style: TextStyle(
                                                fontSize: 9.5.rf,
                                                color: AppColors
                                                    .textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                          SizedBox(height: 3.h),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── Sticky Bottom Action ──────────────────
                Container(
                  padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 4.h),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                        top: BorderSide(color: AppColors.border)),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 6.5.h,
                    child: ElevatedButton(
                      onPressed: () {
                        if (formKey.currentState!.validate()) {
                          DateTime time = DateTime.now();
                          final complaintId = const Uuid().v4();
                          final complaintConversationId =
                              const Uuid().v4();

                          Complaint complaint = Complaint(
                            complaintId: complaintId,
                            userId: ref
                                .read(userProvider)
                                .user
                                .value!
                                .uid,
                            estateId: ref
                                .read(userProvider)
                                .user
                                .value!
                                .estateId,
                            subjectOfMatter: subjectOfMatter.text,
                            status: StatusType.pending,
                            updatedAt: time,
                            createdAt: time,
                            isFacilityMaintenance: isFMEnabled,
                            category: isFMEnabled ? selectedCategory : null,
                            priority: isFMEnabled ? selectedPriority : null,
                            isEmergency: isFMEnabled && selectedPriority == 'Emergency',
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
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.teal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        'Create Complaint',
                        style: TextStyle(
                            fontSize: 13.rf,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Visibility(
          visible:
              complaintState.loadingState == ComplaintLoadingState.loading,
          child: const LoadingWidget(message: 'Creating complaint...'),
        ),
      ],
    );
  }
}
