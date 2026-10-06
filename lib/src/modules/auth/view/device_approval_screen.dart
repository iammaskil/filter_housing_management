import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/services/device_session_monitor.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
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
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _challengeSub;
  bool _isDeniedSuccess = false;
  bool _isApproving = false;
  Map<String, dynamic>? _challengeData;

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
      if (!snapshot.exists || !mounted) return;
      final data = snapshot.data();
      if (data == null) return;

      setState(() {
        _challengeData = data;
      });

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
          await ref.read(authControllerProvider.notifier).signOut();
        }
      } else if (status == 'cancelled' ||
          status == 'expired' ||
          (status == 'approved' && !_isApproving)) {
        if (mounted && !_isDeniedSuccess) {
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
    if (action == 'approve') {
      _isApproving = true;
    }
    LoadingWidget.show(context, message: action == 'approve' ? 'Authorizing...' : 'Denying access...');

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
          LoadingWidget.hide(context);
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
          LoadingWidget.hide(context);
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
          LoadingWidget.hide(context);
          showSuccessSnack(
            context: context,
            message: 'Login approved. Signing out this device...',
          );
          await ref.read(authControllerProvider.notifier).signOut();
        }
      } else {
        await challengeRef.update({
          'status': 'rejected',
          'responded_at': FieldValue.serverTimestamp(),
        });

        if (mounted) {
          LoadingWidget.hide(context);
          setState(() {
            _isDeniedSuccess = true;
          });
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
          LoadingWidget.hide(context);
          if (action == 'approve') {
            showSuccessSnack(
              context: context,
              message: 'Login approved. Signing out this device...',
            );
            await ref.read(authControllerProvider.notifier).signOut();
          } else {
            setState(() {
              _isDeniedSuccess = true;
            });
          }
        }
      } catch (err) {
        if (mounted) {
          LoadingWidget.hide(context);
          showErrorSnack(
            context: context,
            errorMessage: 'Failed to process request: $err',
          );
        }
      }
    } finally {
      if (mounted) {
        if (action != 'approve') {
          ref.read(activationControllerProvider).isTransferring = false;
        } else {
          // If approve fails, reset flag so listener works again
          _isApproving = false; 
        }
      } else {
        ref.read(activationControllerProvider).isTransferring = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false, // We'll handle custom close logic
        actions: [
           if (!_isDeniedSuccess)
             IconButton(
               icon: Container(
                 width: 36,
                 height: 36,
                 decoration: BoxDecoration(
                   color: Colors.white,
                   shape: BoxShape.circle,
                   border: Border.all(color: const Color(0xFFE8EDF4)),
                 ),
                 child: Icon(Icons.close,
                     size: 16, color: AppColors.textPrimary),
               ),
               onPressed: () => context.pop(),
             ),
           const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: _isDeniedSuccess ? _buildDeniedSuccess() : _buildApprovalPrompt(),
        ),
      ),
    );
  }

  Widget _buildApprovalPrompt() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 32),
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.security_rounded, size: 28, color: AppColors.primary),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Is this you trying to sign in?',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          "Someone is trying to sign in to your account from another device. If this is you, approve the request.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8EDF4)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE8EDF4)),
                    ),
                    child: Icon(
                      _getDeviceIcon(_challengeData?['requester_device_name'] ?? widget.requesterDeviceName),
                      size: 24,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Device", style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        Text(
                          _challengeData?['requester_device_name'] ?? widget.requesterDeviceName,
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(color: Color(0xFFE8EDF4)),
              ),
              Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 16, color: Colors.blueGrey),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Location Info", style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        Text(
                          _challengeData?['requester_location'] ?? 'Fetching location...',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                        if (_challengeData?['requester_ip'] != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            "IP: ${_challengeData?['requester_ip']}",
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary, fontFamily: 'monospace'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Approving this request will sign you out of this current device.",
                  style: const TextStyle(color: Color(0xFF92400E), fontSize: 13, height: 1.4, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 48),
        AppButton.solid(
          onPressed: () => _handleResponse('approve'),
          text: "Yes, it's me — Approve",
          icon: const Icon(Icons.check, size: 18, color: Colors.white),
        ),
        const SizedBox(height: 16),
        AppButton.outline(
          onPressed: () => _handleResponse('reject'),
          text: "No, deny access",
          textColor: AppColors.error,
          borderColor: const Color(0xFFE8EDF4),
        ),
      ],
    );
  }

  Widget _buildDeniedSuccess() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 64),
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.error,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.error.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(Icons.close, size: 40, color: Colors.white),
        ),
        const SizedBox(height: 32),
        Text(
          'Sign-in denied',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 12),
        Text(
          "You denied access from your other device. Your account remains secure.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: AppColors.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 48),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8EDF4)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE8EDF4)),
                    ),
                    child: Icon(
                      _getDeviceIcon(_challengeData?['requester_device_name'] ?? widget.requesterDeviceName),
                      size: 24,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Device", style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        Text(
                          _challengeData?['requester_device_name'] ?? widget.requesterDeviceName,
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.cancel, color: AppColors.error, size: 24),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(color: Color(0xFFE8EDF4)),
              ),
              Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 16, color: Colors.blueGrey),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Location Info", style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        Text(
                          _challengeData?['requester_location'] ?? 'Fetching location...',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                        if (_challengeData?['requester_ip'] != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            "IP: ${_challengeData?['requester_ip']}",
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary, fontFamily: 'monospace'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "If you didn't request this sign-in, we recommend changing your password to ensure your account stays safe.",
                  style: const TextStyle(color: Color(0xFF92400E), fontSize: 13, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 48),
        AppButton.solid(
          onPressed: () => context.pop(),
          text: 'Done',
        ),
      ],
    );
  }

  IconData _getDeviceIcon(String deviceName) {
    final lower = deviceName.toLowerCase();
    if (lower.contains('ipad') || lower.contains('tablet')) {
      return Icons.tablet_mac_rounded;
    } else if (lower.contains('mac') ||
        lower.contains('windows') ||
        lower.contains('linux') ||
        lower.contains('chrome') ||
        lower.contains('desktop')) {
      return Icons.laptop_mac_rounded;
    }
    return Icons.smartphone_rounded;
  }
}
