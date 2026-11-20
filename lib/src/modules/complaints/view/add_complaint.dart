import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/modules/complaints/controller/complaint_controller.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/modules/complaints/state/complaint_state.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:uuid/uuid.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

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
    final estate = ref.watch(estateProvider).estate.valueOrNull;
    final isFMEnabled = estate?.features.facilityManagement ?? false;
    final isMember = ref.read(isMemberProvider);

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.bgBase,
          appBar: CustomAppBar(
            title: 'NEW COMPLAINT',
            subtitle: 'Report an Issue',
          ),
          body: FeatureAccessGuard(
            feature: FeatureName.complaints,
            isMember: isMember,
            bannerAtTop: true,
            child: SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 16),
                          child: Form(
                            key: formKey,
                            child: Column(
                              children: [
                                const SizedBox(height: 12),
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
                                const SizedBox(height: 20),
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
                                const SizedBox(height: 20),

                                if (isFMEnabled) ...[
                                  DropdownButtonFormField<String>(
                                    decoration: InputDecoration(
                                      labelText: 'Category',
                                      labelStyle: AppTextStyles.titleRegular
                                          .copyWith(letterSpacing: 0.5),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide:
                                            BorderSide(color: AppColors.border),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide:
                                            BorderSide(color: AppColors.border),
                                      ),
                                    ),
                                    initialValue: selectedCategory,
                                    items: _categories.map((c) {
                                      return DropdownMenuItem(
                                          value: c,
                                          child: Text(c,
                                              style: AppTextStyles
                                                  .subtitleRegular));
                                    }).toList(),
                                    onChanged: (val) =>
                                        setState(() => selectedCategory = val),
                                    validator: (val) {
                                      if (val == null || val.isEmpty)
                                        return 'Select a category';
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 20),
                                  DropdownButtonFormField<String>(
                                    decoration: InputDecoration(
                                      labelText: 'Priority (Optional)',
                                      labelStyle: AppTextStyles.titleRegular
                                          .copyWith(letterSpacing: 0.5),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide:
                                            BorderSide(color: AppColors.border),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide:
                                            BorderSide(color: AppColors.border),
                                      ),
                                    ),
                                    initialValue: selectedPriority,
                                    items: _priorities.map((p) {
                                      return DropdownMenuItem(
                                          value: p,
                                          child: Text(p,
                                              style: AppTextStyles
                                                  .subtitleRegular));
                                    }).toList(),
                                    onChanged: (val) =>
                                        setState(() => selectedPriority = val),
                                  ),
                                  const SizedBox(height: 8),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4),
                                    child: Text(
                                      '* Priority is optional and should only be set for damaged estate properties.',
                                      style: AppTextStyles.subtitleRegular
                                          .copyWith(
                                              fontStyle: FontStyle.italic),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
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
                                            height: 150,
                                            width: double.infinity,
                                            child: Image.file(
                                              complaintState.file!,
                                              fit: BoxFit.cover,
                                            ),
                                          )
                                        : Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 24),
                                            child: SizedBox(
                                              height: 150,
                                              width: double.infinity,
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.all(
                                                            10),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          AppColors.tealLight,
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: SvgPicture.asset(
                                                        AppAssets.alert),
                                                  ),
                                                  const SizedBox(height: 12),
                                                  Text('Click to upload',
                                                      style: AppTextStyles
                                                          .titleRegular
                                                          .copyWith(
                                                              color: AppColors
                                                                  .textPrimary)),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    'PNG or JPG (max. 800x400px)',
                                                    style: AppTextStyles
                                                        .subtitleRegular
                                                        .copyWith(
                                                            color: AppColors
                                                                .textSecondary),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // ── Sticky Bottom Action ──────────────────
                      Container(
                        padding: EdgeInsets.fromLTRB(16, 12, 16,
                            16 + MediaQuery.paddingOf(context).bottom),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border:
                              Border(top: BorderSide(color: AppColors.border)),
                        ),
                        child: AppButton.solid(
                          text: 'Create Complaint',
                          isLoading: complaintState.loadingState !=
                              ComplaintLoadingState.idle,
                          onPressed: () {
                            if (formKey.currentState!.validate()) {
                              DateTime time = DateTime.now();
                              final complaintId = const Uuid().v4();
                              final complaintConversationId = const Uuid().v4();

                              Complaint complaint = Complaint(
                                complaintId: complaintId,
                                userId: ref.read(userProvider).user.value!.uid,
                                estateId:
                                    ref.read(userProvider).user.value!.estateId,
                                subjectOfMatter: subjectOfMatter.text,
                                status: StatusType.unread,
                                updatedAt: time,
                                createdAt: time,
                                isFacilityMaintenance: isFMEnabled,
                                category: isFMEnabled ? selectedCategory : null,
                                priority: isFMEnabled ? selectedPriority : null,
                                isEmergency: isFMEnabled &&
                                    selectedPriority == 'Emergency',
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
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Visibility(
          visible: complaintState.loadingState != ComplaintLoadingState.idle,
          child: LoadingWidget(
            message: complaintState.loadingMessage,
            status: complaintState.loadingState == ComplaintLoadingState.success
                ? LoadingStatus.success
                : LoadingStatus.loading,
          ),
        ),
      ],
    );
  }
}
