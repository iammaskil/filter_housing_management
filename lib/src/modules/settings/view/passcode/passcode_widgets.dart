import 'dart:math';
import 'package:flutter/material.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';

// ── Passcode Safe & Asterisks Illustration ────────────────────────────────────

class PasscodeSafeIllustration extends StatelessWidget {
  final double? size;
  const PasscodeSafeIllustration({super.key, this.size});

  @override
  Widget build(BuildContext context) {
    final s = size ?? 140.0;
    return SizedBox(
      height: s,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // Background soft glow
            Container(
              width: s * 0.9,
              height: s * 0.9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: 0.18),
                    AppColors.primary.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),

            // Safe Vault Box
            Container(
              width: s * 0.65,
              height: s * 0.65,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.navyMid,
                    AppColors.navy,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: 0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.15),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Container(
                  width: s * 0.35,
                  height: s * 0.35,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.6),
                      width: 2.5,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.lock_rounded,
                      color: AppColors.primary,
                      size: s * 0.18,
                    ),
                  ),
                ),
              ),
            ),

            // Asterisks Badge above safe: [ * ] [ * ] [ * ] [ * ]
            Positioned(
              top: s * 0.02,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(
                    color: AppColors.border,
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    4,
                    (index) => Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: AppColors.statusSuccess.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.statusSuccess,
                          width: 1.2,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '✱',
                          style: TextStyle(
                            fontSize: 10.rf,
                            fontWeight: FontWeight.w900,
                            color: AppColors.statusSuccess,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Passcode Key & Padlock Illustration ───────────────────────────────────────

class PasscodePadlockIllustration extends StatelessWidget {
  final double? size;
  const PasscodePadlockIllustration({super.key, this.size});

  @override
  Widget build(BuildContext context) {
    final s = size ?? 110.0;
    return SizedBox(
      height: s,
      child: Center(
        child: Container(
          width: s * 0.85,
          height: s * 0.85,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primaryLight,
                AppColors.primary.withValues(alpha: 0.12),
              ],
            ),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.25),
              width: 1.5,
            ),
          ),
          child: Center(
            child: Icon(
              Icons.vpn_key_rounded,
              color: AppColors.primary,
              size: s * 0.42,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Passcode 4-Digit Box/Dot Indicators ───────────────────────────────────────

class PasscodeDotIndicator extends StatelessWidget {
  final int length;
  final int totalDigits;
  final bool isError;
  final Animation<double>? shakeAnimation;

  const PasscodeDotIndicator({
    super.key,
    required this.length,
    this.totalDigits = 4,
    this.isError = false,
    this.shakeAnimation,
  });

  @override
  Widget build(BuildContext context) {
    Widget row = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalDigits, (index) {
        final isFilled = index < length;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: 52,
          height: 56,
          decoration: BoxDecoration(
            color: isError
                ? AppColors.statusBlocked.withValues(alpha: 0.08)
                : isFilled
                    ? AppColors.primaryLight
                    : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isError
                  ? AppColors.statusBlocked
                  : isFilled
                      ? AppColors.primary
                      : AppColors.border,
              width: isFilled || isError ? 2.0 : 1.5,
            ),
            boxShadow: isFilled
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: AnimatedScale(
              duration: const Duration(milliseconds: 180),
              scale: isFilled ? 1.0 : 0.0,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isError ? AppColors.statusBlocked : AppColors.primary,
                ),
              ),
            ),
          ),
        );
      }),
    );

    if (shakeAnimation != null) {
      return AnimatedBuilder(
        animation: shakeAnimation!,
        builder: (context, child) {
          final offset = sin(shakeAnimation!.value * pi * 3) * 12;
          return Transform.translate(
            offset: Offset(offset, 0),
            child: child,
          );
        },
        child: row,
      );
    }

    return row;
  }
}

// ── Passcode Numeric Keypad ───────────────────────────────────────────────────

class PasscodeNumericKeypad extends StatelessWidget {
  final ValueChanged<String> onDigitPressed;
  final VoidCallback onDeletePressed;
  final VoidCallback? onBiometricPressed;
  final bool showBiometric;

  const PasscodeNumericKeypad({
    super.key,
    required this.onDigitPressed,
    required this.onDeletePressed,
    this.onBiometricPressed,
    this.showBiometric = false,
  });

  static const Map<String, String> _letters = {
    '1': '',
    '2': 'ABC',
    '3': 'DEF',
    '4': 'GHI',
    '5': 'JKL',
    '6': 'MNO',
    '7': 'PQRS',
    '8': 'TUV',
    '9': 'WXYZ',
    '0': '+',
  };

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildRow(['1', '2', '3']),
              const SizedBox(height: 12),
              _buildRow(['4', '5', '6']),
              const SizedBox(height: 12),
              _buildRow(['7', '8', '9']),
              const SizedBox(height: 12),
              _buildBottomRow(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(List<String> digits) {
    return Row(
      children: [
        Expanded(child: _buildKey(digits[0])),
        const SizedBox(width: 12),
        Expanded(child: _buildKey(digits[1])),
        const SizedBox(width: 12),
        Expanded(child: _buildKey(digits[2])),
      ],
    );
  }

  Widget _buildKey(String digit) {
    final sub = _letters[digit] ?? '';
    return _KeypadButton(
      onTap: () => onDigitPressed(digit),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            digit,
            style: TextStyle(
              fontSize: 18.rf,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.0,
            ),
          ),
          if (sub.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              sub,
              style: TextStyle(
                fontSize: 6.5.rf,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary.withValues(alpha: 0.7),
                letterSpacing: 1.2,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomRow() {
    return Row(
      children: [
        // Biometric / Empty Left Slot
        Expanded(
          child: showBiometric && onBiometricPressed != null
              ? _KeypadButton(
                  onTap: onBiometricPressed,
                  child: Icon(
                    Icons.fingerprint_rounded,
                    color: AppColors.primary,
                    size: 28,
                  ),
                )
              : const SizedBox(height: 58),
        ),
        const SizedBox(width: 12),

        // Zero
        Expanded(child: _buildKey('0')),
        const SizedBox(width: 12),

        // Backspace Right Slot
        Expanded(
          child: _KeypadButton(
            onTap: onDeletePressed,
            child: Icon(
              Icons.backspace_outlined,
              color: AppColors.textPrimary,
              size: 24,
            ),
          ),
        ),
      ],
    );
  }
}

class _KeypadButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _KeypadButton({required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          splashColor: AppColors.primary.withValues(alpha: 0.12),
          highlightColor: AppColors.primary.withValues(alpha: 0.05),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.8),
                width: 1.0,
              ),
            ),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
