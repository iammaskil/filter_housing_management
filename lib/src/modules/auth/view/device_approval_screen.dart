import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/services/device_session_monitor.dart';
import 'package:filter_housing_management_app/src/common/services/notifications/onesignal_service.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/modules/activation_guard/activation_guard_provider.dart';
import 'package:filter_housing_management_app/src/modules/auth/controller/auth_controller.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/safe_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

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
      if (status == 'claimed' || (status == 'approved' && !_isApproving)) {
        // Claimed or approved (e.g. through email OTP on Device B or concurrent approval)
        ref.read(activationControllerProvider).isTransferring = true;
        ref.read(deviceSessionMonitorProvider).stopMonitoring();
        ref.invalidate(userActiveDeviceStreamProvider);

        if (mounted) {
          showSuccessSnack(
            context: context,
            message: 'Login approved for new device. Signing out this device...',
          );
          await ref.read(authControllerProvider.notifier).signOut();
        }
      } else if (status == 'cancelled' || status == 'expired') {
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
    OneSignalService.instance.clearActiveChallengeId(widget.challengeId);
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
          await SafeFirestore.updateDoc(
            FirebaseFirestore.instance,
            challengeRef,
            {'status': 'expired'},
          );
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

        final db = FirebaseFirestore.instance;
        await SafeFirestore.write(db, (tx) async {
          tx.update(challengeRef, {
            'status': 'approved',
            'responded_at': FieldValue.serverTimestamp(),
          });

          if (widget.uid.isNotEmpty && newDeviceId != null) {
            final userRef = db.collection('users').doc(widget.uid);
            tx.update(userRef, {
              'active_device_id': newDeviceId,
              'active_device_name': newDeviceName,
              'last_active_at': FieldValue.serverTimestamp(),
            });
          }
        });

        if (mounted) {
          LoadingWidget.hide(context);
          showSuccessSnack(
            context: context,
            message: 'Login approved. Signing out this device...',
          );
          await ref.read(authControllerProvider.notifier).signOut();
        }
      } else {
        await SafeFirestore.updateDoc(
          FirebaseFirestore.instance,
          challengeRef,
          {
            'status': 'rejected',
            'responded_at': FieldValue.serverTimestamp(),
          },
        );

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
          style: AppTextStyles.titleRegular.copyWith(fontSize: 22.rf),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          "Someone is trying to sign in to your account from another device. If this is you, approve the request.",
          textAlign: TextAlign.center,
          style: AppTextStyles.subtitleRegular.copyWith(height: 1.5),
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
                  _buildDeviceBrandBadge(
                    _challengeData,
                    _challengeData?['requester_device_name'] ?? widget.requesterDeviceName,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Device", style: AppTextStyles.subtitleRegular),
                        const SizedBox(height: 4),
                        Text(
                          _challengeData?['requester_device_name'] ?? widget.requesterDeviceName,
                          style: AppTextStyles.titleRegular,
                        ),
                        if (_challengeData?['requester_os_version'] != null &&
                            (_challengeData!['requester_os_version'] as String).isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            _challengeData!['requester_os_version'] as String,
                            style: AppTextStyles.subtitleRegular.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF1F5F9),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(Icons.location_on_outlined, size: 18, color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Location", style: AppTextStyles.subtitleRegular),
                        const SizedBox(height: 4),
                        Text(
                          () {
                            final rawLoc = _challengeData?['requester_location'] as String?;
                            if (rawLoc == null || rawLoc.isEmpty || rawLoc == 'Unknown Location') {
                              return 'Location Unavailable';
                            }
                            return rawLoc;
                          }(),
                          style: AppTextStyles.titleRegular,
                        ),
                        if (_challengeData?['requester_ip'] != null &&
                            _challengeData!['requester_ip'] != 'Unknown IP') ...[
                          const SizedBox(height: 2),
                          Text(
                            "IP: ${_challengeData!['requester_ip']}",
                            style: AppTextStyles.subtitleRegular.copyWith(
                              fontFamily: 'monospace',
                              color: AppColors.textSecondary,
                            ),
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
                  style: AppTextStyles.subtitleRegular.copyWith(color: Color(0xFF92400E), height: 1.4),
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
          style: AppTextStyles.titleRegular.copyWith(fontSize: 22.rf),
        ),
        const SizedBox(height: 12),
        Text(
          "You denied access from your other device. Your account remains secure.",
          textAlign: TextAlign.center,
          style: AppTextStyles.titleRegular.copyWith(fontSize: 16.rf, color: AppColors.textSecondary, height: 1.5),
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
                  _buildDeviceBrandBadge(
                    _challengeData,
                    _challengeData?['requester_device_name'] ?? widget.requesterDeviceName,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Device", style: AppTextStyles.subtitleRegular),
                        const SizedBox(height: 4),
                        Text(
                          _challengeData?['requester_device_name'] ?? widget.requesterDeviceName,
                          style: AppTextStyles.titleRegular,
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
                        Text("Location Info", style: AppTextStyles.subtitleRegular),
                        const SizedBox(height: 4),
                        Text(
                          _challengeData?['requester_location'] ?? 'Fetching location...',
                          style: AppTextStyles.titleRegular,
                        ),
                        if (_challengeData?['requester_ip'] != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            "IP: ${_challengeData?['requester_ip']}",
                            style: AppTextStyles.subtitleRegular,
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
                  style: AppTextStyles.subtitleRegular.copyWith(color: Color(0xFF92400E), height: 1.4),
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

  Widget _buildDeviceBrandBadge(Map<String, dynamic>? data, String fallbackName) {
    final platform = (data?['requester_platform'] as String?)?.toLowerCase() ?? '';
    final brand = (data?['requester_brand'] as String?)?.toLowerCase() ?? '';
    final deviceType = (data?['requester_device_type'] as String?)?.toLowerCase() ?? '';
    final nameLower = fallbackName.toLowerCase();

    final isApple = platform == 'ios' ||
        platform == 'macos' ||
        brand.contains('apple') ||
        nameLower.contains('iphone') ||
        nameLower.contains('ipad') ||
        nameLower.contains('mac');
    final isAndroid = platform == 'android' ||
        brand.contains('samsung') ||
        brand.contains('google') ||
        brand.contains('xiaomi') ||
        brand.contains('oppo') ||
        brand.contains('vivo') ||
        brand.contains('tecno') ||
        brand.contains('infinix');
    final isDesktop = deviceType == 'desktop' ||
        platform == 'macos' ||
        platform == 'windows' ||
        platform == 'linux' ||
        nameLower.contains('mac') ||
        nameLower.contains('windows') ||
        nameLower.contains('desktop');

    IconData icon;
    Color iconColor;
    Color bgColor;

    if (isApple && !isDesktop) {
      icon = Icons.apple;
      iconColor = const Color(0xFF1E293B);
      bgColor = const Color(0xFFF1F5F9);
    } else if (isAndroid) {
      icon = Icons.android;
      iconColor = const Color(0xFF16A34A);
      bgColor = const Color(0xFFDCFCE7);
    } else if (isDesktop) {
      icon = Icons.laptop_mac_rounded;
      iconColor = const Color(0xFF334155);
      bgColor = const Color(0xFFF1F5F9);
    } else if (deviceType == 'tablet' || nameLower.contains('tablet') || nameLower.contains('ipad')) {
      icon = Icons.tablet_mac_rounded;
      iconColor = const Color(0xFF334155);
      bgColor = const Color(0xFFF1F5F9);
    } else {
      icon = Icons.smartphone_rounded;
      iconColor = AppColors.primary;
      bgColor = AppColors.primary.withValues(alpha: 0.1);
    }

    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Center(
        child: Icon(icon, size: 28, color: iconColor),
      ),
    );
  }
}
