import 'dart:async';
import 'package:filter_housing_management_app/src/modules/payments/widgets/live_countdown_badge.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/housing_plan.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/common/model/resident_billing_doc.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/dues_details_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/optional_bill_details_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/rent_details_screen.dart';
// [MY UNIT FEATURE COMMENTED OUT]
// import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class ResidentBillsScreen extends ConsumerWidget {
  const ResidentBillsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.read(userProvider).user.value;
    final isSubTenant = user?.isMember ?? false;
    final statusAsync = ref.watch(myPaymentStatusProvider);
    final duesStatus = ref.watch(duesOnlyStatusProvider);
    final configAsync = ref.watch(estatePaymentConfigProvider);
    final planAsync = ref.watch(myHousingPlanProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(title: 'MY BILLS', subtitle: 'Payments & Dues'),
      body: statusAsync.when(
        data: (status) => RefreshIndicator(
          onRefresh: () async => ref.refresh(myPaymentStatusProvider),
          color: AppColors.teal,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics()),
            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.5.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 3.h),

                // [MY UNIT FEATURE COMMENTED OUT]
                // if (isSubTenant) ...[_buildUnitBanner(ref), SizedBox(height: 2.h)],

                // ── Estate Dues ──────────────────────────────────────────────
                // Shown for owners & tenants who have a plan with dues (or legacy config).
                // Hidden for sub-tenants/members — they inherit their principal's status.
                if (!isSubTenant)
                  _buildDuesSectionWrapper(
                      context, ref, planAsync, configAsync, status, duesStatus),

                // ── Rent ──────────────────────────────────────
                _buildRentSectionWrapper(context, ref),

                SizedBox(height: 3.h),

                // ── Optional Bills ────────────────────────────
                if (!isSubTenant)
                  _buildOptionalBillsSection(ref, status, isPersonal: false),

                // ── Personal Bills ────────────────────────────
                _buildOptionalBillsSection(ref, status, isPersonal: true),

                SizedBox(height: 3.h),
              ],
            ),
          ),
        ),
        loading: () => _buildBillsShimmer(),
        error: (error, _) => _buildErrorState(ref, error),
      ),
    );
  }

  // [MY UNIT FEATURE COMMENTED OUT]
  // Widget _buildUnitBanner(WidgetRef ref) { ... }

  // ── Sections ────────────────────────────────────────────────────────────────

  /// Resolves whether to show the dues card using plan (primary) or legacy config (fallback).
  Widget _buildDuesSectionWrapper(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<HousingPlan?> planAsync,
    AsyncValue<EstatePaymentConfig?> configAsync,
    ResidentBillingDoc? status,
    PaymentStatusType? duesStatus,
  ) {
    final plan = planAsync.asData?.value;
    final config = configAsync.asData?.value;

    // Plan is primary — userProvider now reads estate-scoped users with housing_plan_id
    if (plan != null && plan.hasDues) {
      return _buildDuesSection(context, ref, config, plan, status, duesStatus);
    }

    // // Legacy fallback
    // if (config != null && config.isConfigured && config.duesAmount > 0) {
    //   return _buildDuesSection(context, ref, config, null, status, duesStatus);
    // }

    // Still loading
    if (planAsync.isLoading || configAsync.isLoading) {
      return _buildLoader();
    }

    return _buildEmptyState();
  }

  Widget _buildRentSectionWrapper(BuildContext context, WidgetRef ref) {
    final rentAsync = ref.watch(myRentConfigProvider);
    return rentAsync.when(
      data: (config) {
        if (config == null) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(top: 3.h),
          child: _buildRentSection(context, ref, config),
        );
      },
      loading: () => Padding(
        padding: EdgeInsets.only(top: 3.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ShimmerSectionLabel(),
            SizedBox(height: 0.5.h),
            const ShimmerBillCard(),
          ],
        ),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildRentSection(
      BuildContext context, WidgetRef ref, ResidentBillingDoc config) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat = DateFormat('MMM d, yyyy');
    final user = ref.watch(userProvider).user.value;

    // Use dynamic time-based status instead of static config.status
    final dynamicStatus = ref.watch(rentOnlyStatusProvider) ?? config.status;
    final props = _getStatusProps(dynamicStatus);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(title: 'RENT'),
        SizedBox(height: .5.h),
        _BillCard(
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const RentDetailsScreen())),
          statusColor: props.$1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BillCardHeader(
                icon: Icons.home_work_outlined,
                title:
                    '${getBillingFrequencyByMonth(config.billingFrequency)} Rent',
                subtitle: user?.address ?? 'No address found',
                statusColor: props.$1,
                statusLabel: props.$2,
                statusIcon: props.$3,
              ),
              SizedBox(height: 5.h),
              _AmountDueRow(
                amount: config.rentAmount ?? 0,
                dueDate: config.nextRentDueDate ?? DateTime.now(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDuesSection(
    BuildContext context,
    WidgetRef ref,
    EstatePaymentConfig? config,
    HousingPlan? plan,
    ResidentBillingDoc? status,
    PaymentStatusType? duesStatus,
  ) {
    // Plan is source of truth for amounts; config is legacy fallback
    final duesAmount =
        plan?.hasDues == true ? plan!.duesAmount : (config?.duesAmount ?? 0);
    final duesFrequency = plan?.hasDues == true
        ? plan!.duesFrequency
        : (config?.billingFrequency ?? BillingFrequency.monthly);

    final actualStatus = duesStatus ?? status?.status;
    // [MY UNIT FEATURE COMMENTED OUT] — unitMultiplier always 1
    const int unitMultiplier = 1;
    final includeOneTimeBill = config?.oneTimeBillEnabled == true &&
        status != null &&
        !status.oneTimeBillPaid;
    final displayAmount = includeOneTimeBill
        ? (duesAmount * unitMultiplier) + (config?.oneTimeBillAmount ?? 0)
        : (duesAmount * unitMultiplier);
    final props = _getStatusProps(actualStatus);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(title: 'ESTATE DUES'),
        SizedBox(height: .5.h),
        _BillCard(
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const DuesDetailsScreen())),
          statusColor: props.$1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BillCardHeader(
                icon: Icons.apartment_rounded,
                title: 'Periodic Dues',
                subtitle: '${duesFrequency.displayName} Maintenance',
                statusColor: props.$1,
                statusLabel: props.$2,
                statusIcon: props.$3,
              ),
              SizedBox(height: 5.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AmountDisplay(amount: displayAmount),
                  if (status != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('DUE DATE',
                            style: TextStyle(
                                fontSize: 9.rf,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textMuted,
                                letterSpacing: 0.5)),
                        SizedBox(height: 0.3.h),
                        Text(
                          status.nextDueDate != null
                              ? DateFormat('MMM d, yyyy').format(status.nextDueDate!)
                              : 'Not set',
                          style: TextStyle(
                              fontSize: 12.rf,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOptionalBillsSection(
      WidgetRef ref, ResidentBillingDoc? status,
      {bool isPersonal = false}) {
    final billsAsync = ref.watch(myOptionalBillsProvider);
    final user = ref.read(userProvider).user.value;
    final userId = user?.uid;
    // [MY UNIT FEATURE COMMENTED OUT] — was: ref.watch(unitMembersProvider)
    final List<EstateUser> members = [];

    return billsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (allBills) {
        final bills = allBills.where((bill) {
          final isResidentTargeted =
              bill.targetType == BillTargetType.specific &&
                  userId != null &&
                  bill.targetResidentIds.contains(userId);
          return isPersonal ? isResidentTargeted : !isResidentTargeted;
        }).toList();
        if (bills.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionLabel(
                title: isPersonal ? 'PERSONAL BILLS' : 'OPTIONAL BILLS'),
            SizedBox(height: .5.h),
            ...bills
                .map((bill) => _buildBillCard(ref.context, ref, bill, members)),
            SizedBox(height: 1.h),
          ],
        );
      },
    );
  }

  Widget _buildBillCard(BuildContext context, WidgetRef ref, OneTimeBill bill,
      List<EstateUser> members) {
    final user = ref.read(userProvider).user.value;
    final userId = user?.uid;
    final isExpired = bill.isExpired;
    final isPaid = userId != null && bill.isPaidByResident(userId);
    // [MY UNIT FEATURE COMMENTED OUT] — multiplier always 1
    const int multiplier = 1;
    final displayAmount = bill.amount * multiplier;

    Color billStatusColor;
    String billStatusLabel;
    IconData billStatusIcon;

    if (isExpired) {
      billStatusColor = AppColors.textMuted;
      billStatusLabel = 'Expired';
      billStatusIcon = Icons.event_busy;
    } else if (userId != null) {
      final props = _getStatusProps(computeBillStatus(bill, userId));
      billStatusColor = props.$1;
      billStatusLabel = props.$2;
      billStatusIcon = props.$3;
    } else {
      billStatusColor = AppColors.textMuted;
      billStatusLabel = 'Unknown';
      billStatusIcon = Icons.help_outline;
    }

    return Container(
      margin: EdgeInsets.only(bottom: 1.5.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        //
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => OptionalBillDetailsScreen(bill: bill))),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.8.h),
            child: Row(
              children: [
                Container(
                  width: 11.w,
                  height: 11.w,
                  decoration: BoxDecoration(
                      color: AppColors.bgBase,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border)),
                  child: Icon(Icons.receipt_long_outlined,
                      color: AppColors.textSecondary, size: 5.w),
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(bill.title,
                          style: TextStyle(
                              fontSize: 13.rf,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      SizedBox(height: 0.3.h),
                      Text(
                        NumberFormat.currency(symbol: '₦', decimalDigits: 0)
                            .format(displayAmount),
                        style: TextStyle(
                            fontSize: 11.rf,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 2.w),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(billStatusLabel.toUpperCase(),
                        style: TextStyle(
                            fontSize: 8.5.rf,
                            fontWeight: FontWeight.w700,
                            color: billStatusColor,
                            letterSpacing: 0.5)),
                    SizedBox(height: 0.3.h),
                    if (bill.isAccessCard && bill.expiryDate != null && !isPaid)
                      _BillExpiryBadge(expiryDate: bill.expiryDate!)
                    else if (bill.isAccessCard && bill.expiryDate != null)
                      Text(
                          'Exp: ${DateFormat('MMM d').format(bill.expiryDate!)}',
                          style: TextStyle(
                              fontSize: 9.rf, color: AppColors.textSecondary))
                    else if (!isPaid &&
                        userId != null &&
                        computeBillStatus(bill, userId) ==
                            PaymentStatusType.grace)
                      Builder(builder: (context) {
                        final baseDate = bill.dueDate ?? bill.createdAt;
                        final graceEndDate = baseDate
                            .add(Duration(days: bill.gracePeriodDays ?? 0));
                        final daysLeft =
                            graceEndDate.difference(DateTime.now()).inDays;
                        if (daysLeft == 0) {
                          return LiveCountdownBadge(
                            targetDate: graceEndDate,
                            badgeColor: AppColors.statusGrace,
                            backgroundColor:
                                AppColors.statusGrace.withValues(alpha: 0.1),
                            isCompact: true,
                            suffix: '',
                          );
                        }
                        return const SizedBox.shrink();
                      }),
                  ],
                ),
                SizedBox(width: 2.w),
                Icon(Icons.chevron_right_rounded,
                    color: AppColors.textMuted, size: 5.w),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  (Color, String, IconData) _getStatusProps(PaymentStatusType? status) {
    switch (status) {
      case PaymentStatusType.active:
        return (AppColors.statusActive, 'Active', Icons.check_circle);
      case PaymentStatusType.grace:
        return (AppColors.statusGrace, 'Grace Period', Icons.timelapse);
      case PaymentStatusType.restricted:
        return (AppColors.statusRestricted, 'Restricted', Icons.block);
      default:
        return (AppColors.textMuted, 'Unknown', Icons.help_outline);
    }
  }

  Widget _buildBillsShimmer() => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.5.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Screen note placeholder
            AppShimmer(
                child: ShimmerBox(
                    width: double.infinity, height: 7.h, radius: 14)),
            SizedBox(height: 3.h),
            // Dues section
            const ShimmerSectionLabel(),
            SizedBox(height: 0.5.h),
            const ShimmerBillCard(),
            // Rent section
            SizedBox(height: 3.h),
            const ShimmerSectionLabel(),
            SizedBox(height: 0.5.h),
            const ShimmerBillCard(),
            SizedBox(height: 3.h),
          ],
        ),
      );

  Widget _buildLoader() => Padding(
        padding: EdgeInsets.symmetric(vertical: 4.h),
        child: Center(
            child: SizedBox(
                width: 5.w,
                height: 5.w,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.teal))),
      );

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: Column(
          children: [
            Container(
              width: 18.w,
              height: 18.w,
              decoration: BoxDecoration(
                  color: AppColors.bgBase,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border)),
              child: Icon(Icons.receipt_long_outlined,
                  size: 8.w, color: AppColors.textMuted),
            ),
            SizedBox(height: 2.h),
            Text('No Bills Configured',
                style: TextStyle(
                    fontSize: 13.rf,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            SizedBox(height: 0.8.h),
            Text('Your estate has not configured any dues yet.',
                style:
                    TextStyle(fontSize: 10.rf, color: AppColors.textSecondary),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(WidgetRef ref, Object error) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(8.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 18.w,
              height: 18.w,
              decoration: BoxDecoration(
                  color: AppColors.bgBase, shape: BoxShape.circle),
              child: Icon(Icons.cloud_off_rounded,
                  color: AppColors.textMuted, size: 8.w),
            ),
            SizedBox(height: 2.5.h),
            Text('Unable to Load Bills',
                style: TextStyle(
                    fontSize: 14.rf,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            SizedBox(height: 0.8.h),
            Text('Please check your internet connection.',
                style:
                    TextStyle(fontSize: 10.rf, color: AppColors.textSecondary),
                textAlign: TextAlign.center),
            SizedBox(height: 3.h),
            GestureDetector(
              onTap: () => ref.refresh(myPaymentStatusProvider),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.5.h),
                decoration: BoxDecoration(
                  color: AppColors.teal,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh_rounded, color: Colors.white, size: 4.w),
                    SizedBox(width: 2.w),
                    Text('Try Again',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.rf)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shared Bill Widgets ────────────────────────────────────────────────────────

class _BillSectionLabel extends StatelessWidget {
  final String label;
  const _BillSectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
            width: 3,
            height: 14,
            decoration: BoxDecoration(
                color: AppColors.teal, borderRadius: BorderRadius.circular(2))),
        SizedBox(width: 2.w),
        Text(label,
            style: TextStyle(
                fontSize: 9.5.rf,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
                color: AppColors.textSecondary)),
      ],
    );
  }
}

class _BillCard extends StatelessWidget {
  final VoidCallback onTap;
  final Color statusColor;
  final Widget child;
  const _BillCard(
      {required this.onTap, required this.statusColor, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Padding(
          padding: EdgeInsets.all(4.w),
          child: child,
        ),
      ),
    );
  }
}

class _BillCardHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color statusColor;
  final String statusLabel;
  final IconData statusIcon;

  const _BillCardHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.statusColor,
    required this.statusLabel,
    required this.statusIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 11.w,
          height: 11.w,
          decoration: BoxDecoration(
              color: AppColors.teal.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: AppColors.teal, size: 5.w),
        ),
        SizedBox(width: 3.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15.rf,
                      color: AppColors.textPrimary)),
              SizedBox(height: 0.3.h),
              Text(subtitle,
                  style: TextStyle(
                      fontSize: 12.rf,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500)),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 2.5.w, vertical: 0.5.h),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: statusColor.withValues(alpha: 0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(statusIcon, color: statusColor, size: 3.w),
              SizedBox(width: 1.w),
              Text(statusLabel,
                  style: TextStyle(
                      fontSize: 9.rf,
                      fontWeight: FontWeight.w700,
                      color: statusColor)),
            ],
          ),
        ),
      ],
    );
  }
}

class _AmountDueRow extends StatelessWidget {
  final int amount;
  final DateTime dueDate;
  const _AmountDueRow({required this.amount, required this.dueDate});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.5.h),
      decoration: BoxDecoration(
        color: AppColors.bgBase,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_wallet,
                  size: 4.5.w, color: AppColors.textSecondary),
              SizedBox(width: 2.w),
              Text(
                  NumberFormat.currency(
                    symbol: '₦',
                  ).format(amount),
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18.rf,
                      color: AppColors.textPrimary)),
            ],
          ),
          Row(
            children: [
              Icon(Icons.calendar_month_outlined,
                  size: 4.w, color: AppColors.textSecondary),
              SizedBox(width: 1.5.w),
              Text('Due ${DateFormat('MMM d').format(dueDate)}',
                  style: TextStyle(
                      fontSize: 12.rf,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AmountDisplay extends StatelessWidget {
  final int amount;
  const _AmountDisplay({required this.amount});

  @override
  Widget build(BuildContext context) {
    final formatted =
        NumberFormat.currency(symbol: '', decimalDigits: 0).format(amount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('DUE AMOUNT',
            style: TextStyle(
                fontSize: 9.rf,
                fontWeight: FontWeight.w800,
                color: AppColors.textMuted,
                letterSpacing: 0.5)),
        SizedBox(height: 0.3.h),
        Text(
          NumberFormat.currency(
            symbol: '₦',
          ).format(amount),
          style: TextStyle(
              fontSize: 18.rf,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary),
        ),
      ],
    );
  }
}

class _MiniStatusChip extends StatelessWidget {
  final Color color;
  final String label;
  const _MiniStatusChip({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.3.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 8.5.rf, fontWeight: FontWeight.w700)),
    );
  }
}

class _BillExpiryBadge extends StatefulWidget {
  final DateTime expiryDate;
  const _BillExpiryBadge({required this.expiryDate});

  @override
  State<_BillExpiryBadge> createState() => _BillExpiryBadgeState();
}

class _BillExpiryBadgeState extends State<_BillExpiryBadge> {
  late Timer _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final diff = widget.expiryDate.difference(DateTime.now());
    if (mounted) {
      setState(() => _remaining = diff.isNegative ? Duration.zero : diff);
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining == Duration.zero &&
        widget.expiryDate.isBefore(DateTime.now())) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.3.h),
        decoration: BoxDecoration(
          color: AppColors.statusErrorLight,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.statusError.withValues(alpha: 0.2)),
        ),
        child: Text(
          'Expired',
          style: TextStyle(
            color: AppColors.statusError,
            fontSize: 8.5.rf,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    final hours = _remaining.inHours;
    final minutes =
        _remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds =
        _remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    final timeStr = hours > 0
        ? '${hours}h ${minutes}m ${seconds}s'
        : '${minutes}m ${seconds}s';

    final isUrgent = _remaining.inMinutes < 30;
    final badgeColor = isUrgent ? AppColors.statusError : AppColors.amber;
    final badgeBg =
        isUrgent ? AppColors.statusErrorLight : AppColors.amberLight;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.3.h),
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: badgeColor.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer_outlined,
            size: 3.2.w,
            color: badgeColor,
          ),
          SizedBox(width: 1.w),
          Text(
            timeStr,
            style: TextStyle(
              color: badgeColor,
              fontSize: 8.5.rf,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
