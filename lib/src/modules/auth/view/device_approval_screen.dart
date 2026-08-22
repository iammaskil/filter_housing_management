import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/services/device_session_monitor.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/modules/activation_guard/activation_guard_provider.dart';
import 'package:filter_housing_management_app/src/modules/auth/controller/auth_controller.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class DeviceApprovalScreen extends ConsumerStatefulWidget {
  final String challengeId;
  final String requesterDeviceName;
  final String uid;

  const DeviceApprovalScreen({
    super.key,
    required this.challengeId,
    required this.requesterDeviceName,
    required this.uid,
  });

  @override
  ConsumerState<DeviceApprovalScreen> createState() =>
      _DeviceApprovalScreenState();
}

class _DeviceApprovalScreenState extends ConsumerState<DeviceApprovalScreen> {
  bool _isLoading = false;
  String? _loadingMessage;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _challengeSub;

  @override
  void initState() {
    super.initState();
    _listenToChallenge();
  }

  void _listenToChallenge() {
    _challengeSub = FirebaseFirestore.instance
        .collection('login_challenges')
        .doc(widget.challengeId)
        .snapshots()
        .where((snapshot) => !snapshot.metadata.isFromCache)
        .listen((snapshot) async {
      if (!snapshot.exists || !mounted || _isLoading) return;
      final data = snapshot.data();
      if (data == null) return;

      final status = data['status'] as String?;
      if (status == 'claimed') {
        // Claimed remotely (e.g. through email OTP on Device B)
        ref.read(activationControllerProvider).isTransferring = true;
        ref.read(deviceSessionMonitorProvider).stopMonitoring();
        ref.invalidate(userActiveDeviceStreamProvider);

        if (mounted) {
          showSuccessSnack(
            context: context,
            message: 'Login was verified on your new device. Signing out this device...',
          );
          await ref.read(authControllerProvider.notifier).signOut(ref);
        }
      } else if (status == 'cancelled' ||
          status == 'expired' ||
          status == 'approved' ||
          status == 'rejected') {
        if (mounted) {
          showErrorSnack(
            context: context,
            errorMessage: 'Authorization expired.',
          );
          context.pop();
        }
      }
    });
  }

  @override
  void dispose() {
    _challengeSub?.cancel();
    ref.read(activationControllerProvider).isTransferring = false;
    super.dispose();
  }

  Future<void> _handleResponse(String action) async {
    setState(() {
      _isLoading = true;
      _loadingMessage =
          action == 'approve' ? 'Authorizing...' : 'Cancelling...';
    });

    if (action == 'approve') {
      ref.read(activationControllerProvider).isTransferring = true;
      ref.read(deviceSessionMonitorProvider).stopMonitoring();
      ref.invalidate(userActiveDeviceStreamProvider);
    }

    try {
      final challengeRef = FirebaseFirestore.instance
          .collection('login_challenges')
          .doc(widget.challengeId);

      final challengeSnap = await challengeRef.get();
      if (!challengeSnap.exists) {
        if (mounted) {
          showErrorSnack(
            context: context,
            errorMessage:
                'This login request was cancelled or no longer exists.',
          );
          context.pop();
        }
        return;
      }

      final cData = challengeSnap.data() ?? {};
      final expiresAt = cData['expires_at'] as Timestamp?;
      final currentStatus = cData['status'] as String? ?? 'pending';

      final isExpired =
          expiresAt != null && expiresAt.toDate().isBefore(DateTime.now());
      if (isExpired ||
          currentStatus == 'expired' ||
          currentStatus == 'cancelled') {
        if (currentStatus == 'pending') {
          await challengeRef.update({'status': 'expired'});
        }
        if (mounted) {
          showErrorSnack(
            context: context,
            errorMessage: 'This login authorization request has expired.',
          );
          context.pop();
        }
        return;
      }

      if (action == 'approve') {
        final newDeviceId =
            cData['new_device_id'] ?? cData['requester_device_id'];
        final newDeviceName = cData['new_device_name'] ??
            cData['requester_device_name'] ??
            'New Device';

        final batch = FirebaseFirestore.instance.batch();
        batch.update(challengeRef, {
          'status': 'approved',
          'responded_at': FieldValue.serverTimestamp(),
        });

        if (widget.uid.isNotEmpty && newDeviceId != null) {
          final userRef =
              FirebaseFirestore.instance.collection('users').doc(widget.uid);
          batch.update(userRef, {
            'active_device_id': newDeviceId,
            'active_device_name': newDeviceName,
            'last_active_at': FieldValue.serverTimestamp(),
          });
        }
        await batch.commit();

        if (mounted) {
          showSuccessSnack(
            context: context,
            message: 'Login approved. Signing out this device...',
          );
          await ref.read(authControllerProvider.notifier).signOut(ref);
        }
      } else {
        await challengeRef.update({
          'status': 'rejected',
          'responded_at': FieldValue.serverTimestamp(),
        });

        if (mounted) {
          showSuccessSnack(
            context: context,
            message: 'Sign-in attempt denied.',
          );
          context.pop();
        }
      }
    } catch (e) {
      // Fallback to Cloud Function if direct Firestore fails
      try {
        final callable = FirebaseFunctions.instance
            .httpsCallable('respondDeviceLoginChallenge');
        await callable.call({
          'challengeId': widget.challengeId,
          'action': action,
          'uid': widget.uid,
        });

        if (mounted) {
          if (action == 'approve') {
            showSuccessSnack(
              context: context,
              message: 'Login approved. Signing out this device...',
            );
            await ref.read(authControllerProvider.notifier).signOut(ref);
          } else {
            showSuccessSnack(
              context: context,
              message: 'Sign-in attempt denied.',
            );
            context.pop();
          }
        }
      } catch (err) {
        if (mounted) {
          showErrorSnack(
            context: context,
            errorMessage: 'Failed to process request: $err',
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadingMessage = null;
        });
        if (action != 'approve') {
          ref.read(activationControllerProvider).isTransferring = false;
        }
      } else {
        ref.read(activationControllerProvider).isTransferring = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(Icons.close_rounded,
                size: 18, color: AppColors.textPrimary),
          ),
          onPressed: _isLoading ? null : () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 12),

              // Shield Badge Header
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.amberLight,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFFFE0B2),
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.shield_outlined,
                    color: AppColors.amber,
                    size: 40,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Main Google-Style Prompt Titles
              Text(
                'Is it you trying to sign in?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'A new device is requesting access to your resident account.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),

              // Requesting Device Information Card (0 shadow, 0 elevation, crisp border)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border, width: 1.2),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.tealLight,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border, width: 1),
                          ),
                          child: Icon(
                            Icons.phone_android_rounded,
                            color: AppColors.primary,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'REQUESTING DEVICE',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.requesterDeviceName.isNotEmpty
                                    ? widget.requesterDeviceName
                                    : 'New Device',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentLight,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFFBFDBFE),
                            ),
                          ),
                          child: Text(
                            'Pending',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Divider(color: AppColors.border, height: 1),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(Icons.schedule_rounded,
                            size: 16, color: AppColors.textSecondary),
                        const SizedBox(width: 8),
                        Text(
                          'Time of request:',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Just now',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Explanatory Note Box (0 shadow, crisp border)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.amberLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppColors.amber,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Approving will immediately log you out of this current phone and transfer your active session to the requesting device.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF92400E),
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 36),

              // Action Buttons
              if (_isLoading)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _loadingMessage ?? 'Processing...',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                SizedBox(
                  width: double.infinity,
                  child: AppButton(
                    onPressed: () => _handleResponse('approve'),
                    text: "Yes, approve & sign out",
                    height: 50,
                    fontSize: 15,
                    textColor: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton(
                    onPressed: () => _handleResponse('reject'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppColors.error, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                    ),
                    child: Text(
                      "No, don't allow",
                      style: TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
