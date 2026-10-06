import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/controller/access_cards_controller.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/state/access_cards_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class CardRequestScreen extends ConsumerWidget {
  const CardRequestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(accessCardsControllerProvider);
    final inventoryState = ref.watch(cardInventoryProvider);
    final inventory = inventoryState.value;
    final isAutomatedPayments = ref.watch(estateProvider).estate.valueOrNull?.isAutomatedPayments ?? true;

    final bool hasInventorySystem = inventory != null;
    final bool isClosed = hasInventorySystem && !inventory.isActive;
    final bool isSoldOut = !hasInventorySystem || inventory.availableCards <= 0;
    final bool canRequest = hasInventorySystem && (!isClosed && !isSoldOut);
    final priceLabel = inventory != null
        ? '₦${NumberFormat('#,###').format(inventory.cardPrice)}'
        : '₦5,000';

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
          title: 'REQUEST CARD', subtitle: 'Access Card Management'),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Info Banner ───────────────────────────────
              if (!canRequest) ...[
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(4.w),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: Colors.amber.shade800, size: 20),
                      SizedBox(width: 3.w),
                      Expanded(
                        child: Text(
                          'Access cards are currently unavailable for your estate. Please check back later or contact estate management for assistance.',
                          style: TextStyle(
                            fontSize: 10.rf,
                            color: Colors.amber.shade900,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 2.h),
              ],
              SizedBox(height: 1.h),

              // ── Main Card ─────────────────────────────────
              _MainCard(priceLabel: priceLabel),
              SizedBox(height: 3.h),

              // ── What to Expect ────────────────────────────
              _StepsSection(
                isAutomatedPayments: isAutomatedPayments,
                priceLabel: priceLabel,
              ),
              SizedBox(height: 4.h),

              // ── Submit ────────────────────────────────────
              _SubmitButton(
                isLoading: controller.isLoading,
                buttonText: canRequest ? 'Confirm Request' : 'Cards Unavailable',
                onPressed: (!canRequest || controller.isLoading)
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
}

// ── Main Card ──────────────────────────────────────────────────────────────────

class _MainCard extends ConsumerWidget {
  final String priceLabel;
  const _MainCard({required this.priceLabel});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),

      ),
      child: Column(
        children: [
          // ── Header band ──────────────────────────────────
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 4.h),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.navy, const Color(0xFF1E3A5F)],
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
                    color: Colors.white.withValues(alpha: 0.08),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15), width: 1.5),

                  ),
                  child:
                      Icon(Icons.nfc_rounded, color: Colors.white, size: 9.w),
                ),
                SizedBox(height: 2.h),
                Text(
                  'Personal Access Card',
                  style: TextStyle(
                    fontSize: 15.rf,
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
                      fontSize: 10.5.rf,
                      color: Colors.white.withValues(alpha: 0.65),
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
                color: AppColors.goldLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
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
                          color: AppColors.gold.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.receipt_long_outlined,
                            color: AppColors.gold, size: 4.w),
                      ),
                      SizedBox(width: 3.w),
                      Text(
                        'Processing Fee',
                        style: TextStyle(
                            fontSize: 11.rf,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  Text(
                    priceLabel,
                    style: TextStyle(
                      fontSize: 16.rf,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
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
  final bool isAutomatedPayments;
  final String priceLabel;
  
  const _StepsSection({
    required this.isAutomatedPayments,
    required this.priceLabel,
  });

  List<(IconData, String, String)> get _steps => [
    (
      Icons.send_rounded,
      'Submit Request',
      'Your request is sent to the estate management.'
    ),
    (
      Icons.payments_outlined,
      isAutomatedPayments ? 'Pay the Fee' : 'Settle the Fee',
      isAutomatedPayments ? '$priceLabel processing fee is generated for payment.' : '$priceLabel processing fee must be settled with the estate manager.'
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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),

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
                      fontSize: 12.rf,
                      color: AppColors.textPrimary)),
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

                ),
                child: Center(
                  child: Text(
                    '$stepNumber',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.rf,
                        fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.5,
                    margin: EdgeInsets.symmetric(vertical: 0.5.h),
                    color: AppColors.border,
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
                          fontSize: 12.rf,
                          color: AppColors.textPrimary)),
                  SizedBox(height: 0.3.h),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 10.rf,
                          color: AppColors.textSecondary,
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
  final String buttonText;
  const _SubmitButton({required this.isLoading, required this.onPressed, this.buttonText = 'Confirm Request'});

  @override
  Widget build(BuildContext context) {
    return AppButton.solid(
      text: buttonText,
      isLoading: isLoading,
      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
      onPressed: onPressed,
    );
  }
}

