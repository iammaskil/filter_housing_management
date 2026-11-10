
// ignore_for_file: avoid_print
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
import 'package:filter_housing_management_app/src/common/services/notifications/onesignal_service.dart';
import 'package:pinput/pinput.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

enum FlowStep { wait, emailIntro, otpInput, successApproved, successEmail, denied, expired }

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
  
  FlowStep _currentStep = FlowStep.wait;
  
  bool _isProcessing = false;
  String _maskedEmail = '';
  int _resendCooldown = 0;
  Timer? _cooldownTimer;
  Timer? _expiryTimer;
  int _remainingSeconds = 300; // 5 minutes
  final TextEditingController _otpController = TextEditingController();
  
  String _otpError = '';
  int _otpAttempts = 0;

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
        if (mounted && _currentStep == FlowStep.wait) {
          setState(() {
            _remainingSeconds = 0;
            _currentStep = FlowStep.expired;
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
      if (!snapshot.exists || _isProcessing || !mounted) return;

      final data = snapshot.data();
      if (data == null) return;

      final status = data['status'];
      if (status == 'approved' || status == 'claimed') {
        _isProcessing = true;
        _expiryTimer?.cancel();
        _challengeSubscription?.cancel();
        
        LoadingWidget.show(context, message: 'Finalizing login...');
        try {
          final deviceService = ref.read(deviceSessionServiceProvider);
          final deviceId = await deviceService.getDeviceId();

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
            if (mounted) {
              setState(() {
                _currentStep = FlowStep.successApproved;
              });
            }
          } else {
            throw Exception('Empty custom token returned.');
          }
        } catch (e) {
          print('[DEVICE CHALLENGE] Error claiming approved session: $e');
          if (mounted) {
            setState(() {
              _isProcessing = false;
            });
            showErrorSnack(
              context: context,
              errorMessage: 'Session claim failed. Please try again.',
            );
          }
        } finally {
          if (mounted) LoadingWidget.hide(context);
        }
      } else if (status == 'rejected') {
        _challengeSubscription?.cancel();
        _expiryTimer?.cancel();
        if (mounted) {
          setState(() {
             _currentStep = FlowStep.denied;
          });
        }
      }
    });
  }

  Future<void> _completeLoginSuccess() async {
    final authRepo = ref.read(authRepositoryProvider);
    await authRepo.saveToken(widget.estateId, widget.uid);
    await ref.read(userProvider.notifier).getUser();
    _invalidateDataProviders(ref);
    ref.invalidate(userActiveDeviceStreamProvider);
    OneSignal.login(widget.uid);
    ref.read(deviceSessionMonitorProvider).startMonitoring(
          uid: widget.uid,
          onSessionRevoked: () =>
              ref.read(authControllerProvider.notifier).signOut(),
        );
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
  }

  void _invalidateDataProviders(WidgetRef ref) {
    ref.invalidate(userProvider);
    ref.invalidate(estateProvider);
  }

  void _navigateToDashboard() async {
    final destination = await resolveAppDestination(ref);
    if (mounted) {
      if (destination == AppDestination.welcomeTerms) {
        context.go(AppRoutes.welcomeTerms);
      } else {
        context.go(AppRoutes.dashboard);
      }
    }
  }

  Future<void> _requestEmailOtp() async {
    LoadingWidget.show(context, message: 'Sending code...');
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
        _currentStep = FlowStep.otpInput;
        _resendCooldown = 60;
        _otpError = '';
        _otpController.clear();
      });

      _startCooldownTimer();
    } catch (e) {
      if (mounted) {
        showErrorSnack(
            context: context,
            errorMessage: 'Failed to send verification code: $e');
      }
    } finally {
      if (mounted) LoadingWidget.hide(context);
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

  Future<void> _resendChallengeNotification() async {
    if (_resendCooldown > 0) return;
    LoadingWidget.show(context, message: 'Resending request...');
    try {
      final deviceService = ref.read(deviceSessionServiceProvider);
      final deviceName = await deviceService.getDeviceName();
      await OneSignalService.instance.sendChallengeNotification(
        targetUid: widget.uid,
        challengeId: widget.challengeId,
        requesterDeviceName: deviceName,
      );
      if (mounted) {
        showSuccessSnack(
          context: context,
          message: 'Sign-in request resent to ${widget.activeDeviceName}',
        );
        setState(() {
          _resendCooldown = 60;
        });
        _startCooldownTimer();
      }
    } catch (e) {
      if (mounted) {
        showErrorSnack(
          context: context,
          errorMessage: 'Failed to resend request: $e',
        );
      }
    } finally {
      if (mounted) LoadingWidget.hide(context);
    }
  }

  Future<void> _verifyOtp(String otp) async {
    if (otp.length != 6) return;

    FocusScope.of(context).unfocus();
    LoadingWidget.show(context, message: 'Verifying...');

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
        _isProcessing = true;
        _expiryTimer?.cancel();
        _challengeSubscription?.cancel();
        await _completeLoginSuccess();
        if (mounted) {
          setState(() {
            _currentStep = FlowStep.successEmail;
          });
        }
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
          _isProcessing = true;
          _expiryTimer?.cancel();
          _challengeSubscription?.cancel();
          await _completeLoginSuccess();
          if (mounted) {
            setState(() {
              _currentStep = FlowStep.successEmail;
            });
          }
          recovered = true;
        }
      } catch (_) {
        recovered = false;
      }

      if (!recovered && mounted) {
        setState(() {
          _otpAttempts++;
          final remaining = 3 - _otpAttempts;
          if (remaining > 0) {
            _otpError = 'Incorrect code. $remaining attempts remaining.';
          } else {
             _otpError = 'Verification locked. Please try again later.';
          }
        });
        _otpController.clear();
      }
    } finally {
      if (mounted) LoadingWidget.hide(context);
    }
  }

  Future<void> _cancelAndSignOut() async {
    LoadingWidget.show(context, message: 'Canceling request...');
    _challengeSubscription?.cancel();
    try {
      try {
        final callable = FirebaseFunctions.instance
            .httpsCallable('cancelDeviceLoginChallenge');
        await callable.call({'challengeId': widget.challengeId});
      } catch (_) {}
      await ref
          .read(authRepositoryProvider)
          .signOut(clearServerActiveDevice: false);
    } finally {
      if (mounted) {
        LoadingWidget.hide(context);
        context.go(AppRoutes.login);
      }
    }
  }

  Widget _buildTopNav() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFE8EDF4)),
          ),
          child: Icon(Icons.arrow_back_ios_new_rounded,
              size: 16, color: AppColors.textPrimary),
        ),
        onPressed: _cancelAndSignOut,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget content;
    switch (_currentStep) {
      case FlowStep.wait:
        content = _buildWaitScreen();
        break;
      case FlowStep.emailIntro:
        content = _buildEmailIntroScreen();
        break;
      case FlowStep.otpInput:
        content = _buildOtpInputScreen();
        break;
      case FlowStep.successApproved:
        content = _buildSuccessScreen(isEmail: false);
        break;
      case FlowStep.successEmail:
        content = _buildSuccessScreen(isEmail: true);
        break;
      case FlowStep.denied:
        content = _buildDeniedScreen();
        break;
      case FlowStep.expired:
        content = _buildExpiredScreen();
        break;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: (_currentStep == FlowStep.wait || _currentStep == FlowStep.emailIntro || _currentStep == FlowStep.otpInput || _currentStep == FlowStep.denied || _currentStep == FlowStep.expired)
          ? PreferredSize(
              preferredSize: const Size.fromHeight(kToolbarHeight),
              child: _buildTopNav())
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: content,
        ),
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildIconHeader(IconData icon, Color color, {Color? bgColor}) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: bgColor ?? color.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 28, color: color),
        ),
      ),
    );
  }

  Widget _buildWaitScreen() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 32),
        _buildIconHeader(Icons.phone_android_rounded, AppColors.primary),
        const SizedBox(height: 24),
        Text(
          'Waiting for approval',
          style: AppTextStyles.titleRegular.copyWith(fontSize: 22.rf),
        ),
        const SizedBox(height: 12),
        Text(
          "We've sent a sign-in request to your other device. Approve it there to continue.",
          textAlign: TextAlign.center,
          style: AppTextStyles.subtitleRegular.copyWith(height: 1.5),
        ),
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0xFFE8EDF4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.phone_iphone, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Text(
                '${widget.activeDeviceName} • Ends in $_formattedTime',
                style: AppTextStyles.subtitleRegular,
              ),
            ],
          ),
        ),
        const SizedBox(height: 48),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textSecondary),
            ),
            const SizedBox(width: 12),
            Text(
              'Checking for approval...',
              style: AppTextStyles.subtitleRegular,
            ),
          ],
        ),
        const SizedBox(height: 64),
        AppButton.outline(
          onPressed: _resendCooldown == 0 ? _resendChallengeNotification : null,
          text: _resendCooldown == 0
              ? 'Resend request'
              : 'Resend request (${_resendCooldown}s)',
          icon: Icon(
            Icons.refresh,
            size: 18,
            color: _resendCooldown == 0
                ? AppColors.textPrimary
                : AppColors.textMuted,
          ),
          textColor: _resendCooldown == 0
              ? AppColors.textPrimary
              : AppColors.textMuted,
          borderColor: const Color(0xFFE8EDF4),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () {
            setState(() {
              _currentStep = FlowStep.emailIntro;
            });
          },
          child: Text(
            'Try another way',
            style: AppTextStyles.titleRegular.copyWith(fontSize: 16.rf, color: AppColors.primary),
          ),
        ),
      ],
    );
  }

  Widget _buildEmailIntroScreen() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 32),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.email_outlined, color: Colors.white, size: 32),
        ),
        const SizedBox(height: 24),
        Text(
          'Verify with email',
          style: AppTextStyles.titleRegular.copyWith(fontSize: 22.rf),
        ),
        const SizedBox(height: 12),
        Text(
          "We'll send a 6-digit verification code to your email address to confirm it's you.",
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
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFE8EDF4)),
                ),
                child: const Icon(Icons.alternate_email, size: 20, color: Colors.black87),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sending code to', style: AppTextStyles.subtitleRegular),
                  const SizedBox(height: 2),
                  Text(_maskedEmail, style: AppTextStyles.titleRegular.copyWith(fontSize: 15.rf)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info, color: AppColors.primary, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "The code will expire 10 minutes after it's sent. Make sure to check your spam folder if you don't see it.",
                  style: AppTextStyles.subtitleRegular.copyWith(color: AppColors.primary.withValues(alpha: 0.8), height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 48),
        AppButton.solid(
          onPressed: _requestEmailOtp,
          text: 'Send code',
          icon: const Icon(Icons.send_rounded, size: 18, color: Colors.white),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () {
            setState(() {
              _currentStep = FlowStep.wait;
            });
          },
          child: Text(
            'Use a different verification method',
            style: AppTextStyles.titleRegular.copyWith(fontSize: 15.rf, color: Color(0xFF64748B)),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpInputScreen() {
    final defaultPinTheme = PinTheme(
      width: 56,
      height: 64,
      textStyle: AppTextStyles.titleRegular.copyWith(fontSize: 22.rf),
      decoration: BoxDecoration(
        color: _otpError.isNotEmpty ? AppColors.errorLight : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _otpError.isNotEmpty ? AppColors.error : const Color(0xFFE8EDF4)),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration!.copyWith(
        border: Border.all(color: _otpError.isNotEmpty ? AppColors.error : AppColors.primary, width: 2),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 32),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: _otpError.isNotEmpty ? AppColors.error : AppColors.primary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(_otpError.isNotEmpty ? Icons.security : Icons.password, color: Colors.white, size: 32),
        ),
        const SizedBox(height: 24),
        Text(
          'Enter verification code',
          style: AppTextStyles.titleRegular.copyWith(fontSize: 22.rf),
        ),
        const SizedBox(height: 12),
        Text(
          "We sent a 6-digit code to $_maskedEmail.\nEnter it below to continue.",
          textAlign: TextAlign.center,
          style: AppTextStyles.subtitleRegular.copyWith(height: 1.5),
        ),
        const SizedBox(height: 32),
        Pinput(
          length: 6,
          controller: _otpController,
          defaultPinTheme: defaultPinTheme,
          focusedPinTheme: focusedPinTheme,
          keyboardType: TextInputType.number,
          onCompleted: (pin) => _verifyOtp(pin),
          onChanged: (v) {
            setState(() {
              if (_otpError.isNotEmpty) {
                _otpError = '';
              }
            });
          },
        ),
        if (_otpError.isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error, color: AppColors.error, size: 16),
              const SizedBox(width: 8),
              Text(
                _otpError,
                style: AppTextStyles.subtitleRegular.copyWith(color: AppColors.error),
              ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text("Didn't get the code? ", style: AppTextStyles.subtitleRegular),
            GestureDetector(
              onTap: _resendCooldown == 0 ? _requestEmailOtp : null,
              child: Text(
                _resendCooldown == 0 ? 'Resend code' : 'Resend in 0:${_resendCooldown.toString().padLeft(2, '0')}',
                style: AppTextStyles.subtitleRegular.copyWith(color: _resendCooldown == 0 ? AppColors.primary : AppColors.textMuted),
              ),
            ),
          ],
        ),
        if (_otpError.isNotEmpty) ...[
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
                     "After 3 failed attempts, this verification method will be locked for 30 minutes for your security.",
                     style: AppTextStyles.subtitleRegular.copyWith(color: Color(0xFF92400E), height: 1.4),
                   ),
                 ),
               ],
             ),
           ),
        ],
        const SizedBox(height: 48),
        AppButton.solid(
          onPressed: _otpController.text.length == 6 ? () => _verifyOtp(_otpController.text) : null,
          text: 'Verify and continue',
          backgroundColor: _otpController.text.length == 6 ? AppColors.primary : const Color(0xFFE2E8F0),
          textColor: _otpController.text.length == 6 ? Colors.white : const Color(0xFF94A3B8),
          icon: _otpController.text.length == 6 ? const Icon(Icons.check, size: 18, color: Colors.white) : const Icon(Icons.check, size: 18, color: Color(0xFF94A3B8)),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () {
            setState(() {
              _currentStep = FlowStep.wait;
            });
          },
          child: Text(
            'Try another way',
            style: AppTextStyles.titleRegular.copyWith(fontSize: 15.rf, color: Color(0xFF64748B)),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessScreen({required bool isEmail}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 64),
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: AppColors.statusSuccess.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.statusSuccess,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, size: 40, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          isEmail ? 'Email verified' : "You're signed in",
          style: AppTextStyles.titleRegular.copyWith(fontSize: 22.rf),
        ),
        const SizedBox(height: 12),
        Text(
          isEmail 
            ? "Your identity has been confirmed. You're now signed in to your account on this device."
            : "Sign-in was approved from your other device. This device now has access to your account.",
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
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE8EDF4)),
                ),
                child: const Icon(Icons.laptop_chromebook, size: 24, color: Colors.black87),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("This Device", style: AppTextStyles.titleRegular.copyWith(fontSize: 15.rf)),
                    const SizedBox(height: 4),
                    Text(isEmail ? "Verified via email • Just now" : "Approved just now", style: AppTextStyles.subtitleRegular),
                  ],
                ),
              ),
              Icon(Icons.check_circle, color: AppColors.statusSuccess, size: 24),
            ],
          ),
        ),
        const SizedBox(height: 64),
        AppButton.solid(
          onPressed: _navigateToDashboard,
          text: 'Continue',
          icon: const Icon(Icons.arrow_forward, size: 18, color: Colors.white),
        ),
      ],
    );
  }

  Widget _buildDeniedScreen() {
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
          "Your sign-in request was denied by the active device. That device did not authorize access.",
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
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE8EDF4)),
                ),
                child: const Icon(Icons.laptop_chromebook, size: 24, color: Colors.black87),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("This Device", style: AppTextStyles.titleRegular.copyWith(fontSize: 15.rf)),
                    const SizedBox(height: 4),
                    Text("Denied just now", style: AppTextStyles.subtitleRegular),
                  ],
                ),
              ),
              Icon(Icons.cancel, color: AppColors.error, size: 24),
            ],
          ),
        ),
        const SizedBox(height: 64),
        AppButton.solid(
          onPressed: _cancelAndSignOut,
          text: 'Back to Login',
          backgroundColor: AppColors.navy,
        ),
      ],
    );
  }

  Widget _buildExpiredScreen() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 64),
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.access_time, size: 40, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 32),
        Text(
          'This request expired',
          style: AppTextStyles.titleRegular.copyWith(fontSize: 22.rf),
        ),
        const SizedBox(height: 12),
        Text(
          "The sign-in request timed out for security reasons. Start a new sign-in attempt from your other device.",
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
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE8EDF4)),
                ),
                child: const Icon(Icons.laptop_chromebook, size: 24, color: Colors.black87),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("This Device", style: AppTextStyles.titleRegular.copyWith(fontSize: 15.rf)),
                    const SizedBox(height: 4),
                    Text("Expired • 5 minutes ago", style: AppTextStyles.subtitleRegular),
                  ],
                ),
              ),
              const Icon(Icons.error, color: Color(0xFF94A3B8), size: 24),
            ],
          ),
        ),
        const SizedBox(height: 64),
        AppButton.solid(
          onPressed: _cancelAndSignOut,
          text: 'Send a new request',
          icon: const Icon(Icons.refresh, size: 18, color: Colors.white),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: _cancelAndSignOut,
          child: Text(
            'Try another way',
            style: AppTextStyles.titleRegular.copyWith(fontSize: 15.rf, color: Color(0xFF64748B)),
          ),
        ),
      ],
    );
  }
}
