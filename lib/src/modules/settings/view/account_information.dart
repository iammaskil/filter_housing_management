// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';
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
            const ScreenNote(text: 'View and edit your account details.'),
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
                  AppTextFormField(
                    enabled: false,
                    title: 'Email',
                    hint: 'Input Resident Email Here',
                    controller:
                        TextEditingController(text: widget.user.email),
                    validator: (value) {
                      if (value!.isEmpty) return 'Email can not be empty';
                      return null;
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
