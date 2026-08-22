import 'dart:async';
import 'dart:io' show Platform;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/services/device_session_service.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/modules/activation_guard/activation_guard_provider.dart';
import 'package:filter_housing_management_app/src/modules/auth/controller/auth_controller.dart';
import 'package:filter_housing_management_app/src/modules/auth/repository/auth_repository.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/splash/resolve_app_destination.dart';
import 'package:filter_housing_management_app/src/modules/token/controller/token_controller.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:filter_housing_management_app/src/common/services/device_session_monitor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:pinput/pinput.dart';

// Design tokens shared with the rest of the app's design system.
// (background #F4F7FB, white cards bordered in #E8EDF4, no box shadows —
// depth is conveyed through border + surface color contrast only.)
const _kBorder = Color(0xFFE8EDF4);
const _kSubtleText = Color(0xFF64748B);
const _kMutedText = Color(0xFF94A3B8);
const _kSurface = Color(0xFFF4F7FB);

class DeviceChallengeWaitScreen extends ConsumerStatefulWidget {
  final String challengeId;
  final String uid;
  final String estateId;
  final String activeDeviceName;
  final String maskedEmail;

  const DeviceChallengeWaitScreen({
    super.key,
    required this.challengeId,
    required this.uid,
    required this.estateId,
    required this.activeDeviceName,
    required this.maskedEmail,
  });

  @override
  ConsumerState<DeviceChallengeWaitScreen> createState() =>
      _DeviceChallengeWaitScreenState();
}

class _DeviceChallengeWaitScreenState
    extends ConsumerState<DeviceChallengeWaitScreen> {
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _challengeSubscription;
  bool _isProcessingApproval = false;
  bool _isEmailOtpMode = false;
  bool _isSendingOtp = false;
  bool _isVerifyingOtp = false;
  String _maskedEmail = '';
  int _resendCooldown = 0;
  Timer? _cooldownTimer;
  Timer? _expiryTimer;
  int _remainingSeconds = 300; // 5 minutes
  final TextEditingController _otpController = TextEditingController();

  bool get _isExpired => _remainingSeconds <= 0;

  String get _formattedTime {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void initState() {
    super.initState();
    _maskedEmail = widget.maskedEmail;
    _startExpiryTimer();
    _listenToChallenge();
  }

  void _startExpiryTimer() {
    _expiryTimer?.cancel();
    _expiryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _challengeSubscription?.cancel();
        _cooldownTimer?.cancel();
        if (mounted) {
          setState(() {
            _remainingSeconds = 0;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _remainingSeconds--;
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    _challengeSubscription?.cancel();
    _cooldownTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _listenToChallenge() {
    _challengeSubscription = FirebaseFirestore.instance
        .collection('login_challenges')
        .doc(widget.challengeId)
        .snapshots()
        .where((snapshot) => !snapshot.metadata.isFromCache)
        .listen((snapshot) async {
      if (!snapshot.exists || _isProcessingApproval || !mounted) return;

      final data = snapshot.data();
      if (data == null) return;

      final status = data['status'];
      if (status == 'approved' || status == 'claimed') {
        _isProcessingApproval = true;
        _expiryTimer?.cancel();
        _challengeSubscription?.cancel();
        try {
          final deviceService = ref.read(deviceSessionServiceProvider);
          final deviceId = await deviceService.getDeviceId();

          // Claim custom token from backend for approved/claimed session
          final callable = FirebaseFunctions.instance
              .httpsCallable('claimApprovedDeviceSession');
          final result = await callable.call({
            'challengeId': widget.challengeId,
            'newDeviceId': deviceId,
          });

          final resData = result.data as Map<dynamic, dynamic>?;
          final customToken = resData?['customToken'] as String?;

          if (customToken != null && customToken.isNotEmpty) {
            await FirebaseAuth.instance.signInWithCustomToken(customToken);
            await _completeLoginSuccess();
          } else {
            throw Exception('Empty custom token returned.');
          }
        } catch (e) {
          print('[DEVICE CHALLENGE] Error claiming approved session: $e');
          if (mounted) {
            setState(() {
              _isProcessingApproval = false;
            });
            showErrorSnack(
              context: context,
              errorMessage: 'Session claim failed. Please try again.',
            );
          }
        }
      } else if (status == 'rejected') {
        _challengeSubscription?.cancel();
        _expiryTimer?.cancel();
        if (mounted) {
          showErrorSnack(
            context: context,
            errorMessage: 'Login request was denied on your active device.',
          );
          await ref.read(authRepositoryProvider).signOut();
          if (mounted) context.go(AppRoutes.login);
        }
      }
    });
  }

  Future<void> _completeLoginSuccess() async {
    try {
      LoadingWidget.show(context, message: 'Finalizing login...');

      final authRepo = ref.read(authRepositoryProvider);
      await authRepo.saveToken(widget.estateId, widget.uid);
      await ref.read(userProvider.notifier).getUser();

      // Resolve destination
      final destination = await resolveAppDestination(ref);

      // Invalidate providers so they rebuild fresh
      _invalidateDataProviders(ref);
      ref.invalidate(userActiveDeviceStreamProvider);

      // Now safe to log into OneSignal on new device
      OneSignal.login(widget.uid);

      // Start continuous real-time session monitor on this active device
      ref.read(deviceSessionMonitorProvider).startMonitoring(
            uid: widget.uid,
            onSessionRevoked: () =>
                ref.read(authControllerProvider.notifier).signOut(ref),
          );

      // Register FCM token
      if (!Platform.isIOS) {
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null) {
          ref.read(tokenControllerProvider).addTokenIfNotExists(
                uid: widget.uid,
                fcmToken: token,
              );
        }
      }

      await ref.read(estateProvider.notifier).getEstateById(widget.estateId);

      if (mounted) {
        LoadingWidget.hide(context);
        showSuccessSnack(
            context: context, message: 'Logged in successfully');
        if (destination == AppDestination.welcomeTerms) {
          context.go(AppRoutes.welcomeTerms);
        } else {
          context.go(AppRoutes.dashboard);
        }
      }
    } catch (e) {
      if (mounted) {
        LoadingWidget.hide(context);
        showErrorSnack(
            context: context, errorMessage: 'Failed to complete login: $e');
      }
    }
  }

  void _invalidateDataProviders(WidgetRef ref) {
    // Invalidate user data to ensure clean state
    ref.invalidate(userProvider);
    ref.invalidate(estateProvider);
  }

  Future<void> _requestEmailOtp() async {
    setState(() => _isSendingOtp = true);
    try {
      final callable =
          FirebaseFunctions.instance.httpsCallable('sendLoginChallengeOtp');
      final result = await callable.call({
        'challengeId': widget.challengeId,
        'uid': widget.uid,
      });

      final data = result.data as Map<dynamic, dynamic>?;
      if (data != null && data['maskedEmail'] != null) {
        setState(() {
          _maskedEmail = data['maskedEmail'].toString();
        });
      }

      setState(() {
        _isEmailOtpMode = true;
        _resendCooldown = 60;
      });

      _startCooldownTimer();

      if (mounted) {
        showSuccessSnack(
          context: context,
          message: '6-digit verification code sent to $_maskedEmail',
        );
      }
    } catch (e) {
      if (mounted) {
        showErrorSnack(
            context: context,
            errorMessage: 'Failed to send verification code: $e');
      }
    } finally {
      if (mounted) setState(() => _isSendingOtp = false);
    }
  }

  void _startCooldownTimer() {
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCooldown <= 1) {
        timer.cancel();
        if (mounted) setState(() => _resendCooldown = 0);
      } else {
        if (mounted) setState(() => _resendCooldown--);
      }
    });
  }

  Future<void> _verifyOtp(String otp) async {
    if (otp.length != 6) return;

    setState(() => _isVerifyingOtp = true);
    FocusScope.of(context).unfocus();

    try {
      final deviceService = ref.read(deviceSessionServiceProvider);
      final deviceId = await deviceService.getDeviceId();
      final deviceName = await deviceService.getDeviceName();

      final callable =
          FirebaseFunctions.instance.httpsCallable('verifyLoginChallengeOtp');
      final result = await callable.call({
        'challengeId': widget.challengeId,
        'uid': widget.uid,
        'otp': otp.trim(),
        'newDeviceId': deviceId,
        'newDeviceName': deviceName,
      });

      final resData = result.data as Map<dynamic, dynamic>?;
      final customToken = resData?['customToken'] as String?;

      if (customToken != null && customToken.isNotEmpty) {
        await FirebaseAuth.instance.signInWithCustomToken(customToken);
        _isProcessingApproval = true;
        _expiryTimer?.cancel();
        _challengeSubscription?.cancel();
        await _completeLoginSuccess();
      } else {
        throw Exception('Empty custom token returned.');
      }
    } catch (e) {
      // Attempt idempotent token recovery if the backend transaction already completed
      bool recovered = false;
      try {
        final deviceService = ref.read(deviceSessionServiceProvider);
        final deviceId = await deviceService.getDeviceId();
        final claimCallable = FirebaseFunctions.instance
            .httpsCallable('claimApprovedDeviceSession');
        final recoveryResult = await claimCallable.call({
          'challengeId': widget.challengeId,
          'newDeviceId': deviceId,
        });
        final recToken = (recoveryResult.data as Map<dynamic, dynamic>?)?['customToken'] as String?;
        if (recToken != null && recToken.isNotEmpty) {
          await FirebaseAuth.instance.signInWithCustomToken(recToken);
          _isProcessingApproval = true;
          _expiryTimer?.cancel();
          _challengeSubscription?.cancel();
          await _completeLoginSuccess();
          recovered = true;
        }
      } catch (_) {
        recovered = false;
      }

      if (!recovered && mounted) {
        setState(() => _isVerifyingOtp = false);
        _isProcessingApproval = false;
        showErrorSnack(
            context: context, errorMessage: 'Verification failed: $e');
        _otpController.clear();
      }
    } finally {
      if (mounted) setState(() => _isVerifyingOtp = false);
    }
  }

  Future<void> _cancelAndSignOut() async {
    _challengeSubscription?.cancel();
    try {
      final callable = FirebaseFunctions.instance
          .httpsCallable('cancelDeviceLoginChallenge');
      await callable.call({'challengeId': widget.challengeId});
    } catch (_) {}
    await ref
        .read(authRepositoryProvider)
        .signOut(clearServerActiveDevice: false);
    if (mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final defaultPinTheme = PinTheme(
      width: 48,
      height: 52,
      textStyle: TextStyle(
        fontSize: 22,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.bold,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration!.copyWith(
        border: Border.all(color: AppColors.teal, width: 2),
        color: Colors.white,
      ),
    );

    return Scaffold(
      backgroundColor: _kSurface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: _kBorder),
            ),
            child: Icon(Icons.arrow_back_ios_new_rounded,
                size: 16, color: AppColors.textPrimary),
          ),
          onPressed: _cancelAndSignOut,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: _isExpired
              ? _buildExpiredView()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 8),
                    _buildHeaderIcon(
                      icon: Icons.security_rounded,
                      color: AppColors.teal,
                    ),
                    const SizedBox(height: 24),

                    Text(
                      _isEmailOtpMode
                          ? 'Email Verification'
                          : 'Approve on Primary Device',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),

                    if (!_isEmailOtpMode) ...[
                      Text(
                        'Your account is currently bound to another device (${widget.activeDeviceName.isNotEmpty ? widget.activeDeviceName : "Primary Phone"}).',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 14, color: _kSubtleText, height: 1.4),
                      ),
                      const SizedBox(height: 28),

                      // Timeline card — border-only depth, no shadow
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: _kBorder),
                        ),
                        child: Column(
                          children: [
                            _buildTimelineStep(
                              step: '1',
                              title: 'Open Filter on your active phone',
                              subtitle: widget.activeDeviceName,
                              isLast: false,
                            ),
                            _buildTimelineStep(
                              step: '2',
                              title: 'Tap "Approve & Sign Out"',
                              subtitle:
                                  'Authorizes this device and transfers session',
                              isLast: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      _buildStatusChip(
                        label: 'Waiting for approval...',
                        color: AppColors.teal,
                      ),
                      const SizedBox(height: 12),
                      _buildExpiryChip(label: 'Expires in $_formattedTime'),
                      const SizedBox(height: 32),

                      // Fallback option — tinted, border only
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.teal.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(14),
                          border:
                              Border.all(color: AppColors.teal.withOpacity(0.15)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Lost, broken, or unavailable phone?',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textPrimary.withOpacity(0.8),
                                  fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 10),
                            TextButton.icon(
                              onPressed:
                                  _isSendingOtp ? null : _requestEmailOtp,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                backgroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: BorderSide(
                                      color: AppColors.teal.withOpacity(0.25)),
                                ),
                              ),
                              icon: _isSendingOtp
                                  ? SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.teal),
                                    )
                                  : Icon(Icons.email_outlined,
                                      size: 18, color: AppColors.teal),
                              label: Text(
                                _isSendingOtp
                                    ? 'Sending code...'
                                    : 'Verify via Email OTP instead',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.teal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      Text(
                        'Enter the 6-digit verification code sent to:\n$_maskedEmail',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 14, color: _kSubtleText, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      _buildExpiryChip(label: 'Code valid for $_formattedTime'),
                      const SizedBox(height: 28),

                      // Pinput Field
                      Pinput(
                        length: 6,
                        controller: _otpController,
                        defaultPinTheme: defaultPinTheme,
                        focusedPinTheme: focusedPinTheme,
                        keyboardType: TextInputType.number,
                        onCompleted: (pin) => _verifyOtp(pin),
                      ),
                      const SizedBox(height: 24),

                      if (_isVerifyingOtp)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: CircularProgressIndicator(
                                color: AppColors.teal),
                          ),
                        )
                      else
                        AppButton(
                          onPressed: () => _verifyOtp(_otpController.text),
                          text: 'Verify Code',
                          height: 48,
                        ),

                      const SizedBox(height: 16),

                      // Resend & Back Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: () =>
                                setState(() => _isEmailOtpMode = false),
                            child: const Text(
                              'Back to phone prompt',
                              style: TextStyle(color: _kSubtleText, fontSize: 13),
                            ),
                          ),
                          TextButton(
                            onPressed: _resendCooldown > 0 || _isSendingOtp
                                ? null
                                : _requestEmailOtp,
                            child: Text(
                              _resendCooldown > 0
                                  ? 'Resend in ${_resendCooldown}s'
                                  : 'Resend Code',
                              style: TextStyle(
                                color: _resendCooldown > 0
                                    ? _kMutedText
                                    : AppColors.teal,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 36),

                    // Cancel — outlined, border only, no fill
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _cancelAndSignOut,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: _kBorder),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text(
                          'Cancel Login',
                          style: TextStyle(
                              color: _kSubtleText,
                              fontSize: 14,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
        ),
      ),
    );
  }

  /// Circular badge used for the screen's leading icon. No shadow —
  /// depth comes from the tinted fill + border only.
  Widget _buildHeaderIcon({required IconData icon, required Color color}) {
    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        shape: BoxShape.circle,
        border: Border.all(color: color.withOpacity(0.25), width: 1.5),
      ),
      child: Icon(icon, color: color, size: 36),
    );
  }

  /// A single step in the numbered timeline, connected to the next
  /// step by a thin vertical rule instead of a boxed divider.
  Widget _buildTimelineStep({
    required String step,
    required String title,
    required String subtitle,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.teal.withOpacity(0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.teal.withOpacity(0.3)),
                ),
                alignment: Alignment.center,
                child: Text(
                  step,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.teal,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.5,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: _kBorder,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: _kSubtleText),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Full-width tinted status pill (e.g. "Waiting for approval...").
  Widget _buildStatusChip({required String label, required Color color}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2, color: color),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
                fontSize: 13, color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  /// Small centered countdown pill.
  Widget _buildExpiryChip({required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule_rounded, size: 14, color: _kSubtleText),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _kSubtleText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpiredView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 24),
        _buildHeaderIcon(
          icon: Icons.timer_off_outlined,
          color: const Color(0xFFDC2626),
        ),
        const SizedBox(height: 24),
        Text(
          'Session Expired',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        const Text(
          'Your 5-minute login authorization window has passed.\nFor your security, this request is no longer valid.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: _kSubtleText, height: 1.5),
        ),
        const SizedBox(height: 36),
        SizedBox(
          width: double.infinity,
          child: AppButton(
            onPressed: _cancelAndSignOut,
            text: 'Back to Login',
            height: 48,
          ),
        ),
      ],
    );
  }
}