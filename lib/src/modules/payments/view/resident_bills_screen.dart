import 'package:filter_housing_management_app/src/common/model/estate_payment_config.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/common/model/resident_payment_status.dart';
import 'package:filter_housing_management_app/src/common/model/resident_rent_config.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/widgets/circle_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/dues_details_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/optional_bill_details_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/payment_history_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/rent_details_screen.dart';
// [MY UNIT FEATURE COMMENTED OUT]
// import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

// ── Design Tokens ──────────────────────────────────────────────────────────────

class _DS {
  static const bgBase = Color(0xFFF7F8FC);
  static const surface = Colors.white;
  static const teal = Color(0xFF2FB9B1);
  static const tealLight = Color(0xFFEBFAF9);
  static const navy = Color(0xFF0D1B2A);
  static const textPrimary = Color(0xFF0D1B2A);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted = Color(0xFFADB8C7);
  static const border = Color(0xFFE8EDF4);

  // Status
  static const statusActive = Color(0xFF059669);
  static const statusGrace = Color(0xFFF59E0B);
  static const statusRestricted = Color(0xFFDC2626);

  static List<BoxShadow> cardShadow = [
    BoxShadow(
        color: const Color(0xFF0D1B2A).withOpacity(0.06),
        blurRadius: 20,
        offset: const Offset(0, 6)),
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

class ResidentBillsScreen extends ConsumerWidget {
  const ResidentBillsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.read(userProvider).user.value;
    final isSubTenant = user?.isMember ?? false;
    final statusAsync = ref.watch(myPaymentStatusProvider);
    final duesStatus = ref.watch(duesOnlyStatusProvider);
    final configAsync = ref.watch(estatePaymentConfigProvider);

    return Scaffold(
      backgroundColor: _DS.bgBase,
      appBar: _buildAppBar(context, ref),
      body: statusAsync.when(
        data: (status) => RefreshIndicator(
          onRefresh: () async => ref.refresh(myPaymentStatusProvider),
          color: _DS.teal,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics()),
            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.5.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InfoBanner(),
                SizedBox(height: 3.h),

                // [MY UNIT FEATURE COMMENTED OUT]
                // if (isSubTenant) ...[_buildUnitBanner(ref), SizedBox(height: 2.h)],

                // ── Estate Dues ───────────────────────────────
                if (!isSubTenant)
                  configAsync.when(
                    data: (config) {
                      if (config == null || !config.isConfigured)
                        return _buildEmptyState();
                      return _buildDuesSection(
                          context, ref, config, status, duesStatus);
                    },
                    loading: () => _buildLoader(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),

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
        loading: () => Center(
            child: SizedBox(
                width: 5.w,
                height: 5.w,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: _DS.teal))),
        error: (error, _) => _buildErrorState(ref, error),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, WidgetRef ref) {
    return AppBar(
      backgroundColor: _DS.bgBase,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleSpacing: 0,
      title: Column(
        children: [
          Text(
            'MY BILLS',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.sp,
              color: _DS.textPrimary,
              letterSpacing: 2.5,
            ),
          ),
          Text(
            'Payments & Dues',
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
        child: CircleBackButton(onTap: () => Navigator.pop(context)),
      ),
      actions: [
        _AppBarIconButton(
          icon: Icons.history_rounded,
          tooltip: 'History',
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const PaymentHistoryScreen())),
        ),
        SizedBox(width: 2.w),
        _AppBarIconButton(
          icon: Icons.refresh_rounded,
          tooltip: 'Refresh',
          onTap: () => ref.refresh(myPaymentStatusProvider),
        ),
        SizedBox(width: 3.w),
      ],
    );
  }

  // [MY UNIT FEATURE COMMENTED OUT]
  // Widget _buildUnitBanner(WidgetRef ref) { ... }

  // ── Sections ────────────────────────────────────────────────────────────────

  Widget _buildRentSectionWrapper(BuildContext context, WidgetRef ref) {
    final rentAsync = ref.watch(myRentConfigProvider);
    return rentAsync.when(
      data: (config) {
        if (config == null) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(top: 3.h),
          child: _buildRentSection(context, config),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildRentSection(BuildContext context, ResidentRentConfig config) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
    final dateFormat = DateFormat('MMM d, yyyy');
    final props = _getStatusProps(config.status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BillSectionLabel(label: 'RENT'),
        SizedBox(height: 1.5.h),
        _BillCard(
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const RentDetailsScreen())),
          statusColor: props.$1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BillCardHeader(
                icon: Icons.home_work_outlined,
                title: 'Rent',
                subtitle:
                    '${getBillingFrequencyByMonth(config.billingFrequency)} rent',
                statusColor: props.$1,
                statusLabel: props.$2,
                statusIcon: props.$3,
              ),
              SizedBox(height: 2.h),
              _AmountDueRow(
                amount: config.rentAmount,
                dueDate: config.nextRentDueDate,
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
    EstatePaymentConfig config,
    ResidentPaymentStatus? status,
    PaymentStatusType? duesStatus,
  ) {
    final actualStatus = duesStatus ?? status?.status;
    // [MY UNIT FEATURE COMMENTED OUT] — unitMultiplier always 1
    const int unitMultiplier = 1;
    final includeOneTimeBill =
        config.oneTimeBillEnabled && status != null && !status.oneTimeBillPaid;
    final displayAmount = includeOneTimeBill
        ? (config.duesAmount * unitMultiplier) + config.oneTimeBillAmount
        : (config.duesAmount * unitMultiplier);
    final props = _getStatusProps(actualStatus);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BillSectionLabel(label: 'ESTATE DUES'),
        SizedBox(height: 1.5.h),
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
                subtitle: config.billingFrequency.displayName,
                statusColor: props.$1,
                statusLabel: props.$2,
                statusIcon: props.$3,
              ),
              SizedBox(height: 2.h),
              Divider(height: 1, thickness: 1, color: _DS.border),
              SizedBox(height: 2.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _AmountDisplay(amount: displayAmount),
                  if (status != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Due Date',
                            style: TextStyle(
                                fontSize: 9.sp,
                                fontWeight: FontWeight.w500,
                                color: _DS.textMuted,
                                letterSpacing: 0.5)),
                        SizedBox(height: 0.3.h),
                        Text(
                          DateFormat('MMM d, yyyy').format(status.nextDueDate),
                          style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: _DS.textPrimary),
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
      WidgetRef ref, ResidentPaymentStatus? status,
      {bool isPersonal = false}) {
    final billsAsync = ref.watch(myOptionalBillsProvider);
    final user = ref.read(userProvider).user.value;
    final userId = user?.uid;
    // [MY UNIT FEATURE COMMENTED OUT] — was: ref.watch(unitMembersProvider)
    final List<EstateUser> members = [];

    return billsAsync.when(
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
            _BillSectionLabel(
                label: isPersonal ? 'PERSONAL BILLS' : 'OPTIONAL BILLS'),
            SizedBox(height: 1.5.h),
            ...bills
                .map((bill) => _buildBillCard(ref.context, ref, bill, members)),
            SizedBox(height: 1.h),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildBillCard(BuildContext context, WidgetRef ref, OneTimeBill bill,
      List<EstateUser> members) {
    final user = ref.read(userProvider).user.value;
    final userId = user?.uid;
    final isExpired = bill.isExpired;
    // [MY UNIT FEATURE COMMENTED OUT] — multiplier always 1
    const int multiplier = 1;
    final displayAmount = bill.amount * multiplier;

    Color billStatusColor;
    String billStatusLabel;
    IconData billStatusIcon;

    if (isExpired) {
      billStatusColor = _DS.textMuted;
      billStatusLabel = 'Expired';
      billStatusIcon = Icons.event_busy;
    } else if (userId != null) {
      final props = _getStatusProps(computeBillStatus(bill, userId));
      billStatusColor = props.$1;
      billStatusLabel = props.$2;
      billStatusIcon = props.$3;
    } else {
      billStatusColor = _DS.textMuted;
      billStatusLabel = 'Unknown';
      billStatusIcon = Icons.help_outline;
    }

    return Container(
      margin: EdgeInsets.only(bottom: 1.5.h),
      decoration: BoxDecoration(
        color: _DS.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _DS.border),
        boxShadow: _DS.subtleShadow,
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
                      color: _DS.bgBase,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _DS.border)),
                  child: Icon(Icons.receipt_long_outlined,
                      color: _DS.textSecondary, size: 5.w),
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(bill.title,
                                style: TextStyle(
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w700,
                                    color: _DS.textPrimary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                          SizedBox(width: 2.w),
                          _MiniStatusChip(
                              color: billStatusColor, label: billStatusLabel),
                        ],
                      ),
                      SizedBox(height: 0.5.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            NumberFormat.currency(symbol: '₦', decimalDigits: 0)
                                .format(displayAmount),
                            style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w700,
                                color: _DS.teal),
                          ),
                          if (bill.expiryDate != null)
                            Text(
                                'Exp: ${DateFormat('MMM d').format(bill.expiryDate!)}',
                                style: TextStyle(
                                    fontSize: 9.sp, color: _DS.textMuted)),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 2.w),
                Container(
                  width: 7.w,
                  height: 7.w,
                  decoration:
                      BoxDecoration(shape: BoxShape.circle, color: _DS.bgBase),
                  child: Icon(Icons.chevron_right_rounded,
                      color: _DS.textMuted, size: 4.w),
                ),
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
        return (_DS.statusActive, 'Active', Icons.check_circle);
      case PaymentStatusType.grace:
        return (_DS.statusGrace, 'Grace Period', Icons.timelapse);
      case PaymentStatusType.restricted:
        return (_DS.statusRestricted, 'Restricted', Icons.block);
      default:
        return (_DS.textMuted, 'Unknown', Icons.help_outline);
    }
  }

  Widget _buildLoader() => Padding(
        padding: EdgeInsets.symmetric(vertical: 4.h),
        child: Center(
            child: SizedBox(
                width: 5.w,
                height: 5.w,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: _DS.teal))),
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
                  color: _DS.bgBase,
                  shape: BoxShape.circle,
                  border: Border.all(color: _DS.border)),
              child: Icon(Icons.receipt_long_outlined,
                  size: 8.w, color: _DS.textMuted),
            ),
            SizedBox(height: 2.h),
            Text('No Bills Configured',
                style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: _DS.textPrimary)),
            SizedBox(height: 0.8.h),
            Text('Your estate has not configured any dues yet.',
                style: TextStyle(fontSize: 10.sp, color: _DS.textSecondary),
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
              decoration:
                  BoxDecoration(color: _DS.bgBase, shape: BoxShape.circle),
              child: Icon(Icons.cloud_off_rounded,
                  color: _DS.textMuted, size: 8.w),
            ),
            SizedBox(height: 2.5.h),
            Text('Unable to Load Bills',
                style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: _DS.textPrimary)),
            SizedBox(height: 0.8.h),
            Text('Please check your internet connection.',
                style: TextStyle(fontSize: 10.sp, color: _DS.textSecondary),
                textAlign: TextAlign.center),
            SizedBox(height: 3.h),
            GestureDetector(
              onTap: () => ref.refresh(myPaymentStatusProvider),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.5.h),
                decoration: BoxDecoration(
                  color: _DS.teal,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                        color: _DS.teal.withOpacity(0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4))
                  ],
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
                            fontSize: 11.sp)),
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

class _InfoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(3.5.w),
      decoration: BoxDecoration(
        color: _DS.tealLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _DS.teal.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 8.w,
            height: 8.w,
            decoration: BoxDecoration(
                color: _DS.teal.withOpacity(0.12), shape: BoxShape.circle),
            child: Icon(Icons.receipt_long_rounded, color: _DS.teal, size: 4.w),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Text(
              'Track all your bills and payments here. View dues, rent, and optional bills owed to the estate.',
              style: TextStyle(
                  fontSize: 10.5.sp,
                  color: _DS.teal,
                  height: 1.5,
                  fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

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
                color: _DS.teal, borderRadius: BorderRadius.circular(2))),
        SizedBox(width: 2.w),
        Text(label,
            style: TextStyle(
                fontSize: 9.5.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
                color: _DS.textSecondary)),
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
          color: _DS.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _DS.border),
          boxShadow: _DS.cardShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: statusColor),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(4.w),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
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
              color: _DS.teal.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: _DS.teal, size: 5.w),
        ),
        SizedBox(width: 3.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.sp,
                      color: _DS.textPrimary)),
              SizedBox(height: 0.3.h),
              Text(subtitle,
                  style: TextStyle(fontSize: 10.sp, color: _DS.textSecondary)),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 2.5.w, vertical: 0.5.h),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: statusColor.withOpacity(0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(statusIcon, color: statusColor, size: 3.w),
              SizedBox(width: 1.w),
              Text(statusLabel,
                  style: TextStyle(
                      fontSize: 9.sp,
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
        color: _DS.bgBase,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _DS.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.attach_money_rounded,
                  size: 4.w, color: _DS.textSecondary),
              SizedBox(width: 1.w),
              Text(
                  NumberFormat.currency(symbol: '₦', decimalDigits: 0)
                      .format(amount),
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.sp,
                      color: _DS.textPrimary)),
            ],
          ),
          Row(
            children: [
              Icon(Icons.event_rounded, size: 3.5.w, color: _DS.textMuted),
              SizedBox(width: 1.w),
              Text('Due ${DateFormat('MMM d, yyyy').format(dueDate)}',
                  style: TextStyle(
                      fontSize: 9.5.sp,
                      color: _DS.textSecondary,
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
        Text('Total Amount',
            style: TextStyle(
                fontSize: 9.sp,
                fontWeight: FontWeight.w500,
                color: _DS.textMuted,
                letterSpacing: 0.5)),
        SizedBox(height: 0.3.h),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                  text: '₦',
                  style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: _DS.teal)),
              TextSpan(
                  text: ' $formatted',
                  style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w800,
                      color: _DS.textPrimary,
                      letterSpacing: -0.5)),
            ],
          ),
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
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 8.5.sp, fontWeight: FontWeight.w700)),
    );
  }
}

class _AppBarIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _AppBarIconButton(
      {required this.icon, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 9.w,
          height: 9.w,
          decoration: BoxDecoration(
            color: _DS.surface,
            shape: BoxShape.circle,
            border: Border.all(color: _DS.border),
            boxShadow: _DS.subtleShadow,
          ),
          child: Icon(icon, color: _DS.textPrimary, size: 4.w),
        ),
      ),
    );
  }
}
