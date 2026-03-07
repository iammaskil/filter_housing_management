import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/controller/access_cards_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';

// ── Design Tokens ──────────────────────────────────────────────────────────────

class _DS {
  static const bgBase = Color(0xFFF7F8FC);
  static const surface = Colors.white;
  static const accent = Color(0xFF2563EB);
  static const accentLight = Color(0xFFEFF4FF);
  static const navy = Color(0xFF0D1B2A);
  static const gold = Color(0xFFD4A843);
  static const goldLight = Color(0xFFFEF9EC);
  static const textPrimary = Color(0xFF0D1B2A);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted = Color(0xFFADB8C7);
  static const border = Color(0xFFE8EDF4);

  static List<BoxShadow> cardShadow = [
    BoxShadow(
        color: const Color(0xFF0D1B2A).withOpacity(0.07),
        blurRadius: 24,
        offset: const Offset(0, 8)),
    BoxShadow(
        color: const Color(0xFF0D1B2A).withOpacity(0.03),
        blurRadius: 6,
        offset: const Offset(0, 2)),
  ];
  static List<BoxShadow> subtleShadow = [
    BoxShadow(
        color: const Color(0xFF0D1B2A).withOpacity(0.04),
        blurRadius: 12,
        offset: const Offset(0, 4)),
  ];
}

// ── Screen ─────────────────────────────────────────────────────────────────────

class CardRequestScreen extends ConsumerWidget {
  const CardRequestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(accessCardsControllerProvider);

    return Scaffold(
      backgroundColor: _DS.bgBase,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Info Banner ───────────────────────────────
              _InfoBanner(),
              SizedBox(height: 3.h),

              // ── Main Card ─────────────────────────────────
              _MainCard(),
              SizedBox(height: 3.h),

              // ── What to Expect ────────────────────────────
              _StepsSection(),
              SizedBox(height: 4.h),

              // ── Submit ────────────────────────────────────
              _SubmitButton(
                isLoading: controller.isLoading,
                onPressed: controller.isLoading
                    ? null
                    : () async {
                        final success = await controller.requestMyCard();
                        if (success && context.mounted) context.pop();
                      },
              ),
              SizedBox(height: 4.h),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: _DS.bgBase,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleSpacing: 0,
      title: Column(
        children: [
          Text(
            'REQUEST CARD',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.sp,
              color: _DS.textPrimary,
              letterSpacing: 2.5,
            ),
          ),
          Text(
            'Access Card Management',
            style: TextStyle(
              fontSize: 9.sp,
              color: _DS.textSecondary,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
      leading: Padding(
        padding: EdgeInsets.only(left: 3.w),
        child: GestureDetector(
          onTap: () => context.pop(),
          child: Container(
            width: 9.w,
            height: 9.w,
            decoration: BoxDecoration(
              color: _DS.surface,
              shape: BoxShape.circle,
              border: Border.all(color: _DS.border),
              boxShadow: _DS.subtleShadow,
            ),
            child: Icon(Icons.arrow_back_ios_new_rounded,
                color: _DS.textPrimary, size: 4.w),
          ),
        ),
      ),
    );
  }
}

// ── Info Banner ────────────────────────────────────────────────────────────────

class _InfoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(3.5.w),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 8.w,
            height: 8.w,
            decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.12), shape: BoxShape.circle),
            child: Icon(Icons.nfc_rounded, color: AppColors.primary, size: 4.w),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Text(
              'Request your personal access card. Pay the processing fee to complete your request and receive your card.',
              style: TextStyle(
                  fontSize: 10.5.sp,
                  color: AppColors.primary,
                  height: 1.5,
                  fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Main Card ──────────────────────────────────────────────────────────────────

class _MainCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _DS.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _DS.border),
        boxShadow: _DS.cardShadow,
      ),
      child: Column(
        children: [
          // ── Header band ──────────────────────────────────
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 4.h),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_DS.navy, const Color(0xFF1E3A5F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                // NFC icon with glow
                Container(
                  width: 18.w,
                  height: 18.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.08),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.15), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.primary.withOpacity(0.4),
                          blurRadius: 24,
                          spreadRadius: 2),
                    ],
                  ),
                  child:
                      Icon(Icons.nfc_rounded, color: Colors.white, size: 9.w),
                ),
                SizedBox(height: 2.h),
                Text(
                  'Personal Access Card',
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 0.8.h),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                  child: Text(
                    'A physical card linked to your profile for secure estate entry.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5.sp,
                      color: Colors.white.withOpacity(0.65),
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Fee Row ───────────────────────────────────────
          Padding(
            padding: EdgeInsets.all(5.w),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
              decoration: BoxDecoration(
                color: _DS.goldLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _DS.gold.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8.w,
                        height: 8.w,
                        decoration: BoxDecoration(
                          color: _DS.gold.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.receipt_long_outlined,
                            color: _DS.gold, size: 4.w),
                      ),
                      SizedBox(width: 3.w),
                      Text(
                        'Processing Fee',
                        style: TextStyle(
                            fontSize: 11.sp,
                            color: _DS.textSecondary,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  Text(
                    '₦5,000',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w800,
                      color: _DS.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Steps Section ──────────────────────────────────────────────────────────────

class _StepsSection extends StatelessWidget {
  static const _steps = [
    (
      Icons.send_rounded,
      'Submit Request',
      'Your request is sent to the estate management.'
    ),
    (
      Icons.payments_outlined,
      'Pay the Fee',
      '₦5,000 processing fee is generated for payment.'
    ),
    (
      Icons.credit_card_rounded,
      'Collect Your Card',
      'Your physical card is issued and ready for pickup.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.5.w),
      decoration: BoxDecoration(
        color: _DS.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _DS.border),
        boxShadow: _DS.subtleShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                  width: 3,
                  height: 16,
                  decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(2))),
              SizedBox(width: 2.w),
              Text('What Happens Next',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.sp,
                      color: _DS.textPrimary)),
            ],
          ),
          SizedBox(height: 2.h),
          ..._steps.asMap().entries.map((entry) {
            final i = entry.key;
            final step = entry.value;
            final isLast = i == _steps.length - 1;
            return _StepRow(
              icon: step.$1,
              title: step.$2,
              subtitle: step.$3,
              stepNumber: i + 1,
              isLast: isLast,
            );
          }),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final int stepNumber;
  final bool isLast;

  const _StepRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.stepNumber,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step number + connector line
          Column(
            children: [
              Container(
                width: 8.w,
                height: 8.w,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: AppColors.primary.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3))
                  ],
                ),
                child: Center(
                  child: Text(
                    '$stepNumber',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.5,
                    margin: EdgeInsets.symmetric(vertical: 0.5.h),
                    color: _DS.border,
                  ),
                ),
            ],
          ),
          SizedBox(width: 3.5.w),
          // Content
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 2.5.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.sp,
                          color: _DS.textPrimary)),
                  SizedBox(height: 0.3.h),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 10.sp,
                          color: _DS.textSecondary,
                          height: 1.4)),
                ],
              ),
            ),
          ),
        ],
      ),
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
          elevation: 6,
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
                      color: Colors.white, strokeWidth: 2),
                )
              : Row(
                  key: const ValueKey('label'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_rounded, size: 4.5.w),
                    SizedBox(width: 2.w),
                    Text(
                      'Confirm Request',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.sp,
                          letterSpacing: 0.2),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
