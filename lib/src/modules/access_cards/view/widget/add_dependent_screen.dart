import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'dart:io';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/circle_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/controller/access_cards_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sizer/sizer.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class AddDependentScreen extends ConsumerStatefulWidget {
  const AddDependentScreen({super.key});

  @override
  ConsumerState<AddDependentScreen> createState() => _AddDependentScreenState();
}

class _AddDependentScreenState extends ConsumerState<AddDependentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _roleController = TextEditingController();
  File? _imageFile;

  Future<void> _pickImage() async {
    try {
      final pickedFile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 50,
      );
      if (pickedFile != null) {
        setState(() => _imageFile = File(pickedFile.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick image: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.white, size: 4.w),
              SizedBox(width: 2.w),
              const Text('Please upload a photo for the dependent.'),
            ],
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: EdgeInsets.all(4.w),
        ),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      final success =
          await ref.read(accessCardsControllerProvider).addDependent(
                name: _nameController.text.trim(),
                role: _roleController.text.trim(),
                imageFile: _imageFile!,
              );
      if (success && mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(accessCardsControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
          title: 'ADD DEPENDENT', subtitle: 'Access Card Management'),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Info Banner ──────────────────────────────
                ScreenNote(
                  icon: Icons.person_add_rounded,
                  iconColor: AppColors.primary,
                  backgroundColor: AppColors.primaryLight,
                  text:
                      'Add a dependent (family member or staff) to request access cards on their behalf. Upload a profile photo and provide their details.',
                ),
                SizedBox(height: 3.h),

                // ── Photo Picker ─────────────────────────────
                _buildSectionLabel('Profile Photo', required: true),
                SizedBox(height: 1.5.h),
                Center(
                    child:
                        _PhotoPicker(imageFile: _imageFile, onTap: _pickImage)),
                SizedBox(height: 3.5.h),

                // ── Fields ───────────────────────────────────
                _buildSectionLabel('Personal Details', required: false),
                SizedBox(height: 1.5.h),
                _FieldCard(
                  children: [
                    TextFormField(
                      controller: _nameController,
                      style: TextStyle(
                          fontSize: 12.sp,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500),
                      decoration: AppTextStyles.inputDecoration(
                        label: 'Full Name',
                        hint: 'e.g. John Doe Jr.',
                        icon: Icons.person_outline_rounded,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Please enter a name'
                          : null,
                    ),
                    SizedBox(height: 2.h),
                    TextFormField(
                      controller: _roleController,
                      style: TextStyle(
                          fontSize: 12.sp,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500),
                      decoration: AppTextStyles.inputDecoration(
                        label: 'Relationship / Role',
                        hint: 'e.g. Child, Nanny, Driver',
                        icon: Icons.badge_outlined,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Please enter a role'
                          : null,
                    ),
                  ],
                ),

                SizedBox(height: 4.h),

                // ── Submit Button ────────────────────────────
                _SubmitButton(
                  isLoading: controller.isLoading,
                  onPressed: controller.isLoading ? null : _submit,
                ),

                SizedBox(height: 3.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label, {required bool required}) {
    return Row(
      children: [
        Container(
            width: 3,
            height: 16,
            decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(2))),
        SizedBox(width: 2.w),
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.sp,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        if (required) ...[
          SizedBox(width: 1.w),
          Text('*',
              style: TextStyle(
                  color: AppColors.error,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700)),
        ],
      ],
    );
  }
}

// ── Photo Picker ───────────────────────────────────────────────────────────────

class _PhotoPicker extends StatelessWidget {
  final File? imageFile;
  final VoidCallback onTap;
  const _PhotoPicker({required this.imageFile, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasImage = imageFile != null;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 28.w,
            height: 28.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: hasImage ? null : AppColors.bgBase,
              border: Border.all(
                color: hasImage ? AppColors.primary : AppColors.border,
                width: hasImage ? 2.5 : 1.5,
              ),
              boxShadow: hasImage ? AppColors.cardShadow : AppColors.subtleShadow,
              image: hasImage
                  ? DecorationImage(
                      image: FileImage(imageFile!), fit: BoxFit.cover)
                  : null,
            ),
            child: !hasImage
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.person_outline_rounded,
                          size: 10.w, color: AppColors.textMuted),
                      SizedBox(height: 0.5.h),
                      Text('Photo',
                          style: TextStyle(
                              fontSize: 9.sp,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w500)),
                    ],
                  )
                : null,
          ),
          SizedBox(height: 1.5.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 0.8.h),
            decoration: BoxDecoration(
              color: hasImage ? AppColors.primary : AppColors.bgBase,
              borderRadius: BorderRadius.circular(20),
              border:
                  Border.all(color: hasImage ? AppColors.primary : AppColors.border),
              boxShadow: hasImage
                  ? [
                      BoxShadow(
                          color: AppColors.primary.withOpacity(0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4))
                    ]
                  : [],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  hasImage ? Icons.edit_rounded : Icons.camera_alt_outlined,
                  color: hasImage ? Colors.white : AppColors.textSecondary,
                  size: 3.5.w,
                ),
                SizedBox(width: 1.5.w),
                Text(
                  hasImage ? 'Change Photo' : 'Upload Photo',
                  style: TextStyle(
                    color: hasImage ? Colors.white : AppColors.textSecondary,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Field Card ─────────────────────────────────────────────────────────────────

class _FieldCard extends StatelessWidget {
  final List<Widget> children;
  const _FieldCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.subtleShadow,
      ),
      child: Column(children: children),
    );
  }
}

// ── Submit Button ──────────────────────────────────────────────────────────────

class _SubmitButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback? onPressed;
  const _SubmitButton({required this.isLoading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 6.5.h,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primary.withOpacity(0.5),
          elevation: isLoading ? 0 : 6,
          shadowColor: AppColors.primary.withOpacity(0.35),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: isLoading
              ? SizedBox(
                  key: const ValueKey('loader'),
                  width: 5.w,
                  height: 5.w,
                  child: const CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Row(
                  key: const ValueKey('label'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_rounded, size: 4.5.w),
                    SizedBox(width: 2.w),
                    Text(
                      'Save Dependent',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.sp,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

