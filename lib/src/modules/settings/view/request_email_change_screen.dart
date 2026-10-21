import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/email_change_request.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/email_change_controller.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class RequestEmailChangeScreen extends ConsumerStatefulWidget {
  final EstateUser user;
  final String estateName;

  const RequestEmailChangeScreen({
    super.key,
    required this.user,
    this.estateName = '',
  });

  @override
  ConsumerState<RequestEmailChangeScreen> createState() =>
      _RequestEmailChangeScreenState();
}

class _RequestEmailChangeScreenState
    extends ConsumerState<RequestEmailChangeScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _currentEmailController;
  late TextEditingController _newEmailController;
  late TextEditingController _confirmEmailController;
  late TextEditingController _reasonController;
  late TextEditingController _passwordController;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _currentEmailController =
        TextEditingController(text: widget.user.email ?? '');
    _newEmailController = TextEditingController();
    _confirmEmailController = TextEditingController();
    _reasonController = TextEditingController();
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _currentEmailController.dispose();
    _newEmailController.dispose();
    _confirmEmailController.dispose();
    _reasonController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _prefillFromRequest(EmailChangeRequest request) {
    _newEmailController.text = request.newEmail;
    _confirmEmailController.text = request.newEmail;
    _reasonController.text = request.reason;
    _passwordController.clear();
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    // Verify current password first
    try {
      final authUser = FirebaseAuth.instance.currentUser;
      if (authUser == null || authUser.email == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('No active session found. Please re-login.'),
            backgroundColor: Colors.red.shade700,
          ),
        );
        return;
      }
      final cred = EmailAuthProvider.credential(
        email: authUser.email!,
        password: _passwordController.text.trim(),
      );
      await authUser.reauthenticateWithCredential(cred);
    } on FirebaseAuthException catch (e) {
      final msg = (e.code == 'wrong-password' || e.code == 'invalid-credential')
          ? 'Current password is incorrect. Please check and try again.'
          : (e.message ?? 'Password verification failed.');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Password verification failed: $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    final controller = ref.read(emailChangeControllerProvider.notifier);
    final result = await controller.submitEmailChangeRequest(
      uid: widget.user.uid,
      estateId: widget.user.estateId,
      estateName: widget.estateName.isNotEmpty
          ? widget.estateName
          : widget.user.address,
      userName: widget.user.name,
      userPhone: widget.user.phoneNumber,
      currentEmail: widget.user.email ?? '',
      newEmail: _newEmailController.text.trim(),
      reason: _reasonController.text.trim(),
    );

    if (!mounted) return;

    result.fold(
      (_) {
        setState(() {
          _isEditing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Email change request submitted for Super Admin verification!',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.teal,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      },
      (errorMsg) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline_rounded,
                    color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    errorMsg,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmCancelRequest() async {
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Cancel Email Request?',
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 14.rf,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to withdraw your pending email change request?',
          style: AppTextStyles.hintText.copyWith(
            fontSize: 11.rf,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Keep Request',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Cancel Request'),
          ),
        ],
      ),
    );

    if (shouldCancel == true && mounted) {
      final controller = ref.read(emailChangeControllerProvider.notifier);
      final result =
          await controller.cancelEmailChangeRequest(widget.user.uid);

      if (!mounted) return;
      result.fold(
        (_) {
          setState(() {
            _isEditing = false;
            _newEmailController.clear();
            _confirmEmailController.clear();
            _reasonController.clear();
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Email change request cancelled.'),
              backgroundColor: AppColors.teal,
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
        (err) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(err),
              backgroundColor: Colors.red.shade700,
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final requestAsync = ref.watch(emailChangeStreamProvider(widget.user.uid));
    final isLoading = ref.watch(emailChangeControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: const CustomAppBar(
        title: 'EMAIL UPDATE',
        subtitle: 'Request Email Change',
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: requestAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Error loading request: $err'),
                ),
              ),
              data: (request) {
                final hasPending = request != null && request.isPending;
                final hasRejected = request != null && request.isRejected;
                final hasApproved = request != null && request.isApproved;

                final showForm = (request == null) ||
                    _isEditing ||
                    (hasRejected && _isEditing) ||
                    (hasApproved && _isEditing);

                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── Account Info Banner ──────────────────────────────
                      _buildAccountHeaderCard(),
                      const SizedBox(height: 20),

                      // ── Status Cards or Form ─────────────────────────────
                      if (!showForm) ...[
                        if (hasPending) _buildPendingCard(request),
                        if (hasRejected) _buildRejectedCard(request),
                        if (hasApproved) _buildApprovedCard(request),
                      ] else ...[
                        _buildFormCard(isLoading, hasPending, request),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAccountHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.tealLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.email_outlined,
                color: AppColors.teal, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CURRENT REGISTERED EMAIL',
                  style: TextStyle(
                    fontSize: 9.rf,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.user.email ?? 'No email registered',
                  style: TextStyle(
                    fontSize: 12.rf,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingCard(EmailChangeRequest request) {
    final formattedDate =
        DateFormat('MMM d, y • h:mm a').format(request.submittedAt);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF57F17).withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF57F17).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.hourglass_top_rounded,
                  color: const Color(0xFFF57F17), size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Email Verification Pending',
                  style: TextStyle(
                    fontSize: 13.rf,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFF57F17),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF57F17),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'PENDING',
                  style: TextStyle(
                    fontSize: 8.5.rf,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Your email change request has been submitted to Filter Super Admin for verification. Once approved, your login email will be updated automatically.',
            style: TextStyle(
              fontSize: 10.5.rf,
              color: AppColors.textPrimary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Submitted: $formattedDate',
            style: TextStyle(
              fontSize: 9.5.rf,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),

          // ── Summary container ──────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _buildDetailRow('Current Email', request.currentEmail),
                Divider(height: 16, color: AppColors.border),
                _buildDetailRow('Requested Email', request.newEmail,
                    isHighlighted: true),
                if (request.reason.isNotEmpty) ...[
                  Divider(height: 16, color: AppColors.border),
                  _buildDetailRow('Reason', request.reason),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Actions ────────────────────────────────────────
          AppButton.outline(
            text: 'Edit & Resend Request',
            icon: const Icon(Icons.edit_note_rounded, size: 18),
            borderColor: const Color(0xFFF57F17),
            textColor: const Color(0xFFF57F17),
            onPressed: () {
              setState(() {
                _isEditing = true;
                _prefillFromRequest(request);
              });
            },
          ),
          const SizedBox(height: 10),
          AppButton.outline(
            text: 'Cancel Request',
            icon: const Icon(Icons.close_rounded, size: 18),
            borderColor: Colors.red.shade400,
            textColor: Colors.red.shade600,
            onPressed: _confirmCancelRequest,
          ),
        ],
      ),
    );
  }

  Widget _buildRejectedCard(EmailChangeRequest request) {
    final rejectionReason =
        request.rejectionReason ?? 'Verification could not be completed.';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline_rounded,
                  color: Colors.red.shade700, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Request Not Approved',
                  style: TextStyle(
                    fontSize: 13.rf,
                    fontWeight: FontWeight.w700,
                    color: Colors.red.shade800,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red.shade700,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'REJECTED',
                  style: TextStyle(
                    fontSize: 8.5.rf,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Admin note:',
            style: TextStyle(
              fontSize: 10.5.rf,
              fontWeight: FontWeight.w600,
              color: Colors.red.shade900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            rejectionReason,
            style: TextStyle(
              fontSize: 11.rf,
              color: Colors.red.shade900,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          AppButton.solid(
            text: 'Submit New Request',
            backgroundColor: Colors.red.shade700,
            icon: const Icon(Icons.refresh_rounded, size: 18, color: Colors.white),
            onPressed: () {
              setState(() {
                _isEditing = true;
                _prefillFromRequest(request);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildApprovedCard(EmailChangeRequest request) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.tealLight.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.teal.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_rounded, color: AppColors.teal, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Email Verified & Active',
                  style: TextStyle(
                    fontSize: 13.rf,
                    fontWeight: FontWeight.w700,
                    color: AppColors.teal,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.teal,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'APPROVED',
                  style: TextStyle(
                    fontSize: 8.5.rf,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Your login email was successfully updated to ${request.newEmail}.',
            style: TextStyle(
              fontSize: 11.rf,
              color: AppColors.textPrimary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          AppButton.outline(
            text: 'Request Another Change',
            borderColor: AppColors.teal,
            textColor: AppColors.teal,
            onPressed: () {
              setState(() {
                _isEditing = true;
                _newEmailController.clear();
                _confirmEmailController.clear();
                _reasonController.clear();
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard(
      bool isLoading, bool hasPending, EmailChangeRequest? request) {
    final currentEmail = widget.user.email ?? '';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lock_reset_rounded,
                    color: AppColors.teal, size: 22),
                const SizedBox(width: 10),
                Text(
                  _isEditing && hasPending
                      ? 'EDIT EMAIL REQUEST'
                      : 'REQUEST NEW EMAIL',
                  style: TextStyle(
                    fontSize: 11.rf,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Enter the new email address you want to use for your resident account. Filter Super Admin will verify and activate your new email.',
              style: TextStyle(
                fontSize: 10.rf,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),

            // ── Current Email (Read-only) ────────────────────
            AppTextFormField(
              enabled: false,
              title: 'Current Email',
              hint: 'Current Email',
              controller: _currentEmailController,
            ),
            const SizedBox(height: 16),

            // ── New Email ────────────────────────────────────
            AppTextFormField(
              title: 'New Email Address',
              hint: 'Enter your new email address',
              controller: _newEmailController,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'New email address cannot be empty';
                }
                final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                if (!emailRegex.hasMatch(val.trim())) {
                  return 'Please enter a valid email address';
                }
                if (val.trim().toLowerCase() == currentEmail.trim().toLowerCase()) {
                  return 'New email must be different from current email';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // ── Confirm New Email ────────────────────────────
            AppTextFormField(
              title: 'Confirm New Email Address',
              hint: 'Re-enter your new email address',
              controller: _confirmEmailController,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please confirm your new email';
                }
                if (val.trim().toLowerCase() !=
                    _newEmailController.text.trim().toLowerCase()) {
                  return 'Email addresses do not match';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // ── Reason for change ────────────────────────────
            AppTextFormField(
              title: 'Reason for Change',
              hint: 'e.g. Lost access to old email, changed provider',
              controller: _reasonController,
              minLines: 2,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please provide a brief reason for this change';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // ── Current Password ─────────────────────────────
            AppTextFormField(
              title: 'Current Password',
              hint: 'Enter your password to authorize',
              controller: _passwordController,
              obscureText: true,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Password is required to request email change';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),

            // ── Action Buttons ───────────────────────────────
            AppButton.solid(
              text: _isEditing && hasPending
                  ? 'Update & Resend Request'
                  : 'Submit Request for Verification',
              isLoading: isLoading,
              icon: const Icon(Icons.send_rounded, size: 18, color: Colors.white),
              onPressed: isLoading ? null : _submitRequest,
            ),

            if (_isEditing && (hasPending || request != null)) ...[
              const SizedBox(height: 10),
              AppButton.outline(
                text: 'Cancel Editing',
                onPressed: () {
                  setState(() {
                    _isEditing = false;
                  });
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value,
      {bool isHighlighted = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10.rf,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 11.rf,
              fontWeight: isHighlighted ? FontWeight.w800 : FontWeight.w600,
              color: isHighlighted ? AppColors.teal : AppColors.textColor,
            ),
          ),
        ),
      ],
    );
  }
}
