// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';

import '../../../common/theme/text_style.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';
import '../../../common/widgets/app_text_form_field.dart';
import '../../../common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
// import '../controller/settings_controller.dart';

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
    // final settingsController = ref.watch(settingsControllerProvider.notifier);
    // final settingsProvider = ref.watch(settingsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Account information',
          style: AppTextStyles.appBarTitle,
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ScreenNote(text: 'View and edit your account details.'),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.0.w),
              child: Form(
                key: formKey,
                child: Column(
                  children: [
                    2.sH(),
                    Center(
                      child: ClipOval(
                        child: Center(
                          child: ClipOval(
                            child: SizedBox(
                              height: 12.h,
                              width: 12.h,
                              child: widget.user.imageUrl.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: widget.user.imageUrl,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) =>
                                          const LoadingImage(),
                                      errorWidget: (context, url, error) =>
                                          const Icon(Icons.error),
                                    )
                                  : Container(
                                      color: Colors.grey.shade300,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    3.sH(),
                    AppTextFormField(
                      enabled: false,
                      title: 'Name',
                      hint: 'Input Resident Name Here',
                      controller: _nameController,
                      validator: (value) {
                        if (value!.isEmpty) {
                          return 'Name can not be empty';
                        }
                        return null;
                      },
                    ),
                    2.sH(),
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
                    2.sH(),
                    // email field
                    AppTextFormField(
                      enabled: false,
                      title: 'Email',
                      hint: 'Input Resident Email Here',
                      controller:
                          TextEditingController(text: widget.user.email),
                      validator: (value) {
                        if (value!.isEmpty) {
                          return 'Email can not be empty';
                        }
                        return null;
                      },
                    ),
                    2.sH(),
                    AppTextFormField(
                      enabled: false,
                      title: 'Address',
                      hint: 'Input Resident Address Here',
                      controller: _addressController,
                      validator: (value) {
                        if (value!.isEmpty) {
                          return 'Address can not be empty';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
