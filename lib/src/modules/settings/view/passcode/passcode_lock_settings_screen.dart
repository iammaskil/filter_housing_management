import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/services/passcode_service.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_switch.dart';
import 'package:oktoast/oktoast.dart';

import 'passcode_setup_flow_screen.dart';
import 'passcode_widgets.dart';

class PasscodeLockSettingsScreen extends ConsumerStatefulWidget {
  const PasscodeLockSettingsScreen({super.key});

  @override
  ConsumerState<PasscodeLockSettingsScreen> createState() =>
      _PasscodeLockSettingsScreenState();
}

class _PasscodeLockSettingsScreenState
    extends ConsumerState<PasscodeLockSettingsScreen> {
  bool _biometricUnlock = false;
  int _autoLockSeconds = PasscodeService.defaultAutoLockSeconds;
  bool _hasBiometricsHardware = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final service = ref.read(passcodeServiceProvider);
    final bio = await service.isBiometricUnlockEnabled();
    final duration = await service.getAutoLockSeconds();
    final canBio = await service.canUseBiometrics();

    if (mounted) {
      setState(() {
        _biometricUnlock = bio;
        _autoLockSeconds = duration;
        _hasBiometricsHardware = canBio;
      });
    }
  }

  Future<void> _toggleBiometrics(bool val) async {
    final service = ref.read(passcodeServiceProvider);
    if (val) {
      final success = await service.authenticateBiometrics(
        reason: 'Confirm biometrics to enable fingerprint unlock',
      );
      if (success) {
        await service.setBiometricUnlockEnabled(true);
        if (mounted) setState(() => _biometricUnlock = true);
      }
    } else {
      await service.setBiometricUnlockEnabled(false);
      if (mounted) setState(() => _biometricUnlock = false);
    }
  }

  void _showAutoLockPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        int selected = _autoLockSeconds;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final options = [
              {'label': 'Disabled', 'val': -1},
              {'label': 'Immediately', 'val': 0},
              {'label': 'in 1 minute', 'val': 60},
              {'label': 'in 5 minutes', 'val': 300},
              {'label': 'in 15 minutes', 'val': 900},
              {'label': 'in 1 hour', 'val': 3600},
            ];

            return Align(
              alignment: Alignment.bottomCenter,
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Handle
                          Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.border,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),

                          const SizedBox(height: 16),

                          Text(
                            'Auto-lock',
                            style: TextStyle(
                              fontSize: 15.rf,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Options List
                          ...options.map((opt) {
                            final val = opt['val'] as int;
                            final label = opt['label'] as String;
                            final isSelected = selected == val;

                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  setModalState(() => selected = val);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.primaryLight
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        label,
                                        style: TextStyle(
                                          fontSize: 11.5.rf,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: isSelected
                                              ? AppColors.primary
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                      if (isSelected)
                                        Icon(
                                          Icons.check_rounded,
                                          color: AppColors.primary,
                                          size: 20,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),

                          const SizedBox(height: 16),

                          // Done Button
                          AppButton.solid(
                            onPressed: () async {
                              Navigator.pop(sheetContext);
                              final service = ref.read(passcodeServiceProvider);
                              await service.setAutoLockSeconds(selected);
                              if (mounted) {
                                setState(() => _autoLockSeconds = selected);
                              }
                            },
                            text: 'Done',
                            backgroundColor: AppColors.primary,
                            borderRadius: 14,
                            height: 50,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmTurnOffPasscode() {
    showDialog(
      context: context,
      builder: (dialogCtx) => Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              'Turn off passcode?',
              style: TextStyle(
                fontSize: 14.rf,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            content: Text(
              'Disabling passcode will remove app lock protection and biometric unlock.',
              style: TextStyle(
                fontSize: 11.rf,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(dialogCtx);
                  final service = ref.read(passcodeServiceProvider);
                  await service.disablePasscode();
                  showToast(
                    ' Passcode turned off ',
                    position: ToastPosition.top,
                    backgroundColor: AppColors.statusBlocked,
                  );
                  if (mounted) {
                    Navigator.pop(context);
                  }
                },
                child: Text(
                  'Turn Off',
                  style: TextStyle(
                    color: AppColors.statusBlocked,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: const CustomAppBar(
        title: 'PASSCODE LOCK',
        subtitle: 'Account Security',
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Mascot Safe & Asterisks Illustration
                  const PasscodeSafeIllustration(),

                  const SizedBox(height: 20),

                  // Subtitle caption matching Screenshot 2
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Your app is secured with a 4-digit passcode and biometric unlock.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5.rf,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── SETTINGS CARD 1 ───────────────────────────────────────────
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.border,
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Change Passcode
                        _SettingsNavTile(
                          icon: Icons.pin_outlined,
                          title: 'Change Passcode',
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const PasscodeSetupFlowScreen(
                                  isChangingPasscode: true,
                                ),
                              ),
                            );
                          },
                        ),

                        Divider(
                          height: 1,
                          indent: 56,
                          endIndent: 16,
                          color: AppColors.border.withValues(alpha: 0.7),
                        ),

                        // Unlock with Fingerprint
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.fingerprint_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  'Unlock with Fingerprint',
                                  style: TextStyle(
                                    fontSize: 11.5.rf,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              CustomSwitch(
                                value: _biometricUnlock,
                                onChanged: _hasBiometricsHardware
                                    ? _toggleBiometrics
                                    : null,
                              ),
                            ],
                          ),
                        ),

                        Divider(
                          height: 1,
                          indent: 56,
                          endIndent: 16,
                          color: AppColors.border.withValues(alpha: 0.7),
                        ),

                        // Auto-lock
                        _SettingsNavTile(
                          icon: Icons.timer_outlined,
                          title: 'Auto-lock',
                          trailingText:
                              PasscodeService.getAutoLockLabel(_autoLockSeconds),
                          onTap: _showAutoLockPicker,
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    child: Text(
                      'Require passcode if away for some time.',
                      style: TextStyle(
                        fontSize: 9.5.rf,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),

                  // ── SETTINGS CARD 2: TURN OFF PASSCODE ─────────────────────────
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.border,
                        width: 1.0,
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: _confirmTurnOffPasscode,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: AppColors.statusBlocked
                                      .withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.lock_open_rounded,
                                  color: AppColors.statusBlocked,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  'Turn Passcode Off',
                                  style: TextStyle(
                                    fontSize: 11.5.rf,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.statusBlocked,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsNavTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailingText;
  final VoidCallback onTap;

  const _SettingsNavTile({
    required this.icon,
    required this.title,
    this.trailingText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 11.5.rf,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (trailingText != null) ...[
                Text(
                  trailingText!,
                  style: TextStyle(
                    fontSize: 11.rf,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary.withValues(alpha: 0.6),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
