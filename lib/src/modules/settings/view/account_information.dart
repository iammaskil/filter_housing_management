import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/password_verification_dialog.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/email_change_controller.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/request_email_change_screen.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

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

  bool _isEditingDetails = false;
  bool _isSaving = false;
  File? _pickedImage;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _phoneController = TextEditingController(text: widget.user.phoneNumber);
    _addressController = TextEditingController(text: widget.user.address);
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _pickedImage = File(picked.path);
        });
      }
    } catch (e) {
      showToastMessage('Failed to pick image: $e', true);
    }
  }

  Future<void> _startEditing() async {
    final verified = await showPasswordVerificationDialog(
      context,
      title: 'Verify Password',
      subtitle: 'Enter your account password to edit your profile details.',
    );

    if (verified == true && mounted) {
      setState(() {
        _isEditingDetails = true;
      });
    }
  }

  Future<void> _openEmailChange() async {
    final verified = await showPasswordVerificationDialog(
      context,
      title: 'Verify Password',
      subtitle: 'Enter your account password to request an email change.',
    );

    if (verified == true && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RequestEmailChangeScreen(
            user: widget.user,
          ),
        ),
      );
    }
  }

  void _cancelEditing() {
    setState(() {
      _nameController.text = widget.user.name;
      _phoneController.text = widget.user.phoneNumber;
      _pickedImage = null;
      _isEditingDetails = false;
    });
  }

  Future<void> _saveDetails() async {
    if (!formKey.currentState!.validate()) return;

    final newName = _nameController.text.trim();
    final newPhone = _phoneController.text.trim();

    setState(() => _isSaving = true);

    try {
      // 1. If phone number changed, verify uniqueness across Firestore
      if (newPhone != widget.user.phoneNumber) {
        final querySnap = await FirebaseFirestore.instance
            .collection('users')
            .where('phone_number', isEqualTo: newPhone)
            .get();

        final exists = querySnap.docs.any((doc) => doc.id != widget.user.uid);
        if (exists) {
          showToastMessage(
              'This phone number is already registered to another user.', true);
          setState(() => _isSaving = false);
          return;
        }
      }

      // 2. Upload image if selected
      String finalImageUrl = widget.user.imageUrl;
      if (_pickedImage != null) {
        final storageRef = FirebaseStorage.instance.ref(
            'users/${widget.user.uid}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg');
        final uploadTask = await storageRef.putFile(_pickedImage!);
        finalImageUrl = await uploadTask.ref.getDownloadURL();
      }

      // 3. Atomically update user document in estate and global
      final updatedUser = widget.user.copyWith(
        name: newName,
        phoneNumber: newPhone,
        imageUrl: finalImageUrl,
      );

      final batch = FirebaseFirestore.instance.batch();

      // Estate-scoped user doc
      final estateUserRef = FirebaseFirestore.instance
          .collection(FP.users(widget.user.estateId))
          .doc(widget.user.uid);

      batch.update(estateUserRef, {
        'name': newName,
        'phone_number': newPhone,
        'img_url': finalImageUrl,
        'image_url': finalImageUrl,
        'updated_at': FieldValue.serverTimestamp(),
      });

      // Global user mirror doc
      final globalUserRef = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid);

      batch.set(
        globalUserRef,
        {
          'name': newName,
          'phone_number': newPhone,
          'img_url': finalImageUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await batch.commit();

      // 4. Update Riverpod local user state
      ref.read(userProvider.notifier).updateUservalue(updatedUser);

      if (mounted) {
        showToastMessage('Details updated successfully', false);
        setState(() {
          _isEditingDetails = false;
          _isSaving = false;
          _pickedImage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        showToastMessage('Failed to update details: $e', true);
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: const CustomAppBar(
        title: 'ACCOUNT INFO',
        subtitle: 'Your Details',
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 16),

                // ── Avatar ────────────────────────────────
                Center(
                  child: Stack(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.teal, width: 2.5),
                        ),
                        child: ClipOval(
                          child: _pickedImage != null
                              ? Image.file(_pickedImage!, fit: BoxFit.cover)
                              : widget.user.imageUrl.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: widget.user.imageUrl,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => const LoadingImage(),
                                      errorWidget: (_, __, ___) => Container(
                                        color: AppColors.tealLight,
                                        child: Icon(Icons.person_rounded,
                                            size: 40, color: AppColors.teal),
                                      ),
                                    )
                                  : Container(
                                      color: AppColors.tealLight,
                                      child: Icon(Icons.person_rounded,
                                          size: 40, color: AppColors.teal),
                                    ),
                        ),
                      ),
                      if (_isEditingDetails)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _pickImage,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.teal,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_isEditingDetails) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Tap camera icon to change photo',
                      style: TextStyle(
                        fontSize: 9.5.rf,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),

                // ── Account Details Section ───────────────
                Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Account Details',
                            style: TextStyle(
                              fontSize: 11.5.rf,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textColor,
                            ),
                          ),
                          if (!_isEditingDetails)
                            InkWell(
                              onTap: _startEditing,
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 36),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.tealLight,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.teal.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.edit_outlined,
                                        size: 14, color: AppColors.teal),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Change Details',
                                      style: TextStyle(
                                        fontSize: 9.5.rf,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.teal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            TextButton(
                              onPressed: _isSaving ? null : _cancelEditing,
                              child: Text(
                                'Cancel',
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10.rf,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Name Field
                      AppTextFormField(
                        enabled: _isEditingDetails && !_isSaving,
                        title: 'Name',
                        hint: 'Input Resident Name Here',
                        controller: _nameController,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Name cannot be empty';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Phone Number Field
                      AppTextFormField(
                        enabled: _isEditingDetails && !_isSaving,
                        title: 'Phone number',
                        hint: 'Input 11-digit phone number',
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        validator: (value) {
                          if (value == null || value.trim().length != 11) {
                            return 'Enter a valid 11-digit phone number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Address Field (Read-only)
                      AppTextFormField(
                        enabled: false,
                        title: 'Address',
                        hint: 'Assigned estate address',
                        controller: _addressController,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.info_outline_rounded,
                              size: 13, color: AppColors.textSecondary),
                          const SizedBox(width: 5),
                          Text(
                            'Address is assigned by estate management.',
                            style: TextStyle(
                              fontSize: 9.rf,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),

                      if (_isEditingDetails) ...[
                        const SizedBox(height: 28),
                        Center(
                          child: SizedBox(
                            width: 200,
                            child: AppButton.solid(
                              isLoading: _isSaving,
                              onPressed: _isSaving ? null : _saveDetails,
                              text: 'Save Details',
                              borderRadius: 12,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // ── Email Field with Change Request Action (Bottom) ──────
                if (!_isEditingDetails) ...[
                  const SizedBox(height: 28),
                  Consumer(
                    builder: (context, ref, _) {
                      final requestAsync =
                          ref.watch(emailChangeStreamProvider(widget.user.uid));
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
                                  fontSize: 11.5.rf,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textColor,
                                ),
                              ),
                              InkWell(
                                onTap: _openEmailChange,
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  constraints: const BoxConstraints(minHeight: 36),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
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
                                      const SizedBox(width: 4),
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
                          const SizedBox(height: 8),
                          AppTextFormField(
                            enabled: false,
                            title: '',
                            hint: 'Resident login email',
                            controller: TextEditingController(text: widget.user.email),
                          ),
                          if (request != null && request.isPending) ...[
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: _openEmailChange,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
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
                                    const SizedBox(width: 8),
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
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: _openEmailChange,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFEBEE),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.red.shade300),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.error_outline_rounded,
                                        color: Colors.red.shade700, size: 16),
                                    const SizedBox(width: 8),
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
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  size: 13, color: AppColors.textSecondary),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  'Main login email cannot be edited directly. Tap "Change Email" to submit an Admin request.',
                                  style: TextStyle(
                                    fontSize: 9.rf,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
