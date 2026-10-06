import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/modules/auth/controller/auth_controller.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/settings_controller.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';

import '../../../common/widgets/loading_widget.dart';
import '../../../common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  bool _isProcessing = false;

  Future<void> _handleDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => const ManagerActionConfirmDialog(
        title: 'Delete Account',
        subtitle: 'Account Settings',
        description:
            'This action cannot be undone. Your account will be deactivated immediately and permanently deleted after 30 days.\n\nAre you sure you want to proceed?',
        confirmText: 'Yes, Delete',
        cancelText: 'Keep Account',
        isDelete: true,
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isProcessing = true);

    final settingsController = ref.read(settingsControllerProvider.notifier);
    final success = await settingsController.requestAccountDeletion(context);

    if (!mounted) return;

    if (success) {
      final authNotifier = ref.read(authControllerProvider.notifier);
      await authNotifier.signOut();
      if (mounted) {
        context.go(AppRoutes.login);
      }
    } else {
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.bgBase,
          appBar: CustomAppBar(
            title: 'DELETE ACCOUNT',
            subtitle: 'Account Settings',
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding:
                      EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                                            SizedBox(height: 3.h),

                      // ── Warning Icon ──────────────────────────
                      Container(
                        width: 20.w,
                        height: 20.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.statusErrorLight,
                        ),
                        child: Icon(Icons.warning_amber_rounded,
                            size: 10.w, color: AppColors.error),
                      ),
                      SizedBox(height: 3.h),

                      Text(
                        'Are you sure you want to\ndelete your account?',
                        style: TextStyle(
                          fontSize: 15.rf,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                          height: 1.3,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 1.5.h),

                      Text(
                        'Once you request account deletion, the following will happen:',
                        style: TextStyle(
                          fontSize: 11.rf,
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 3.h),

                      // ── Deactivation Info Card ──────────────
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(4.w),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: AppColors.accentLight,
                          border: Border.all(
                              color: AppColors.accent.withValues(alpha: 0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Container(
                                width: 8.w,
                                height: 8.w,
                                decoration: BoxDecoration(
                                    color: AppColors.accent.withValues(alpha: 0.12),
                                    shape: BoxShape.circle),
                                child: Icon(Icons.schedule_rounded,
                                    color: AppColors.accent, size: 4.w),
                              ),
                              SizedBox(width: 2.w),
                              Expanded(
                                child: Text(
                                  '30-Day Deactivation Period',
                                  style: TextStyle(
                                    fontSize: 12.rf,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ),
                            ]),
                            SizedBox(height: 1.5.h),
                            Text(
                              'Your account will first be deactivated for 30 days before it is permanently deleted.',
                              style: TextStyle(
                                fontSize: 10.5.rf,
                                color: AppColors.accent,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 2.h),

                      // ── Bullet Points Card ──────────────────
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(4.w),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: AppColors.surface,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'During the deactivation period:',
                              style: TextStyle(
                                fontSize: 12.rf,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            _buildBulletPoint(Icons.block_rounded,
                                'You will not be able to log into your account'),
                            SizedBox(height: 1.5.h),
                            _buildBulletPoint(Icons.save_outlined,
                                'Your data will be preserved during this period'),
                            SizedBox(height: 1.5.h),
                            _buildBulletPoint(Icons.support_agent_rounded,
                                'You can contact support to cancel the deletion request'),
                            SizedBox(height: 1.5.h),
                            _buildBulletPoint(Icons.delete_forever_rounded,
                                'After 30 days, your account and all data will be permanently deleted'),
                          ],
                        ),
                      ),
                      SizedBox(height: 3.h),
                    ],
                  ),
                ),
              ),

              // ── Sticky Bottom Action ─────────────────────────────
              Container(
                padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 4.h),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border:
                      Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Column(
                  children: [
                    AppButton.solid(
                      text: 'Delete My Account',
                      backgroundColor: AppColors.error,
                      isLoading: _isProcessing,
                      onPressed: _isProcessing ? null : _handleDeleteAccount,
                    ),
                    SizedBox(height: 1.5.h),
                    AppButton.outline(
                      text: 'Cancel',
                      borderColor: AppColors.border,
                      textColor: AppColors.textSecondary,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_isProcessing) const LoadingWidget(),
      ],
    );
  }

  Widget _buildBulletPoint(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 7.w,
          height: 7.w,
          decoration: BoxDecoration(
            color: AppColors.bgBase,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 3.5.w, color: AppColors.textMuted),
        ),
        SizedBox(width: 2.5.w),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 10.5.rf,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
