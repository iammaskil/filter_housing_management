// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/email_change_controller.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/request_email_change_screen.dart';
import '../../../common/widgets/app_text_form_field.dart';
import '../../../common/widgets/loading_image_widget.dart';

class AccountInformationDetails extends ConsumerStatefulWidget {
  final EstateUser user;
  const AccountInformationDetails({
    super.key,
    required this.user,
  });

  @override
  ConsumerState<AccountInformationDetails> createState() =>
      _AccountInformationDetailsState();
}

class _AccountInformationDetailsState
    extends ConsumerState<AccountInformationDetails> {
  late TextEditingController _nameController;
  late TextEditingController _addressController;
  late TextEditingController _phoneController;
  final formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    _nameController = TextEditingController(text: widget.user.name);
    _phoneController = TextEditingController(text: widget.user.phoneNumber);
    _addressController = TextEditingController(text: widget.user.address);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
        title: 'ACCOUNT INFO',
        subtitle: 'Your Details',
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
                        SizedBox(height: 2.h),

            // ── Avatar ────────────────────────────────
            Center(
              child: Container(
                width: 12.h,
                height: 12.h,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.teal, width: 2.5),
                ),
                child: ClipOval(
                  child: widget.user.imageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: widget.user.imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => const LoadingImage(),
                          errorWidget: (_, __, ___) => Container(
                              color: AppColors.tealLight,
                              child: Icon(Icons.person_rounded,
                                  size: 10.w, color: AppColors.teal)),
                        )
                      : Container(
                          color: AppColors.tealLight,
                          child: Icon(Icons.person_rounded,
                              size: 10.w, color: AppColors.teal)),
                ),
              ),
            ),
            SizedBox(height: 3.h),

            // ── Form fields ───────────────────────────
            Form(
              key: formKey,
              child: Column(
                children: [
                  AppTextFormField(
                    enabled: false,
                    title: 'Name',
                    hint: 'Input Resident Name Here',
                    controller: _nameController,
                    validator: (value) {
                      if (value!.isEmpty) return 'Name can not be empty';
                      return null;
                    },
                  ),
                  SizedBox(height: 2.h),
                  AppTextFormField(
                    enabled: false,
                    title: 'Phone number',
                    hint: 'Input Resident Number Here',
                    controller: _phoneController,
                    validator: (value) {
                      if (value!.length != 11) {
                        return 'Enter a valid phone number';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 2.h),
                  // ── Email Field with Change Request Action ───────────────
                  Consumer(
                    builder: (context, ref, _) {
                      final requestAsync = ref.watch(
                          emailChangeStreamProvider(widget.user.uid));
                      final request = requestAsync.valueOrNull;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Email',
                                style: TextStyle(
                                  fontSize: 10.5.rf,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textColor,
                                ),
                              ),
                              InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => RequestEmailChangeScreen(
                                        user: widget.user,
                                      ),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 2.5.w, vertical: 0.5.h),
                                  decoration: BoxDecoration(
                                    color: request != null && request.isPending
                                        ? const Color(0xFFFFF8E1)
                                        : AppColors.tealLight,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: request != null && request.isPending
                                          ? const Color(0xFFF57F17).withValues(alpha: 0.5)
                                          : AppColors.teal.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        request != null && request.isPending
                                            ? Icons.hourglass_top_rounded
                                            : Icons.edit_outlined,
                                        size: 14,
                                        color: request != null && request.isPending
                                            ? const Color(0xFFF57F17)
                                            : AppColors.teal,
                                      ),
                                      SizedBox(width: 1.w),
                                      Text(
                                        request != null && request.isPending
                                            ? 'Pending Approval'
                                            : 'Change Email',
                                        style: TextStyle(
                                          fontSize: 9.5.rf,
                                          fontWeight: FontWeight.w700,
                                          color: request != null && request.isPending
                                              ? const Color(0xFFF57F17)
                                              : AppColors.teal,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 0.8.h),
                          AppTextFormField(
                            enabled: false,
                            title: '',
                            hint: 'Input Resident Email Here',
                            controller:
                                TextEditingController(text: widget.user.email),
                          ),
                          if (request != null && request.isPending) ...[
                            SizedBox(height: 0.8.h),
                            InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => RequestEmailChangeScreen(
                                      user: widget.user,
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 3.w, vertical: 0.8.h),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF8E1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: const Color(0xFFF57F17).withValues(alpha: 0.3)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.info_outline_rounded,
                                        color: Color(0xFFF57F17), size: 16),
                                    SizedBox(width: 2.w),
                                    Expanded(
                                      child: Text(
                                        'Requested: ${request.newEmail} (Pending Admin Review)',
                                        style: TextStyle(
                                          fontSize: 9.5.rf,
                                          color: const Color(0xFFE65100),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right_rounded,
                                        color: Color(0xFFF57F17), size: 16),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          if (request != null && request.isRejected) ...[
                            SizedBox(height: 0.8.h),
                            InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => RequestEmailChangeScreen(
                                      user: widget.user,
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 3.w, vertical: 0.8.h),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFEBEE),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: Colors.red.shade300),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.error_outline_rounded,
                                        color: Colors.red.shade700, size: 16),
                                    SizedBox(width: 2.w),
                                    Expanded(
                                      child: Text(
                                        'Email change request was rejected. Tap to review & re-apply.',
                                        style: TextStyle(
                                          fontSize: 9.5.rf,
                                          color: Colors.red.shade800,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Icon(Icons.chevron_right_rounded,
                                        color: Colors.red.shade700, size: 16),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  SizedBox(height: 2.h),
                  AppTextFormField(
                    enabled: false,
                    title: 'Address',
                    hint: 'Input Resident Address Here',
                    controller: _addressController,
                    validator: (value) {
                      if (value!.isEmpty) return 'Address can not be empty';
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
