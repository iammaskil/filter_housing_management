import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/payment_transaction.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/payments/controller/payment_controller.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/receipt_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class PaymentHistoryScreen extends ConsumerStatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  ConsumerState<PaymentHistoryScreen> createState() =>
      _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends ConsumerState<PaymentHistoryScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  DateTime? _dateFrom;
  DateTime? _dateTo;
  int _currentPage = 0;

  static const int _pageSize = 5;

  final _currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 0);
  final _dateFormat = DateFormat('MMM d, yyyy');
  final _timeFormat = DateFormat('h:mm a');

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<PaymentTransaction> _applyFilters(List<PaymentTransaction> all) {
    var filtered = all;
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      filtered = filtered
          .where((t) =>
              t.description.toLowerCase().contains(q) ||
              t.reference.toLowerCase().contains(q))
          .toList();
    }
    if (_dateFrom != null) {
      final from = DateTime(_dateFrom!.year, _dateFrom!.month, _dateFrom!.day);
      filtered = filtered.where((t) => !t.paymentDate.isBefore(from)).toList();
    }
    if (_dateTo != null) {
      final to =
          DateTime(_dateTo!.year, _dateTo!.month, _dateTo!.day, 23, 59, 59);
      filtered = filtered.where((t) => !t.paymentDate.isAfter(to)).toList();
    }
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(paymentHistoryProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar:
          CustomAppBar(title: 'PAYMENT HISTORY', subtitle: 'Your Transactions'),
      body: historyAsync.when(
        data: (transactions) {
          if (transactions.isEmpty) return _buildEmptyState();
          return _buildContent(transactions);
        },
        loading: () => Center(
            child: SizedBox(
                width: 5.w,
                height: 5.w,
                child:
                    CircularProgressIndicator(strokeWidth: 2, color: AppColors.teal))),
        error: (error, _) => _buildErrorState(error),
      ),
    );
  }

  Widget _buildContent(List<PaymentTransaction> allTransactions) {
    final filtered = _applyFilters(allTransactions);
    final totalPages = (filtered.length / _pageSize).ceil();
    if (_currentPage >= totalPages && totalPages > 0)
      _currentPage = totalPages - 1;
    final startIndex = _currentPage * _pageSize;
    final endIndex = (startIndex + _pageSize).clamp(0, filtered.length);
    final pageItems = filtered.isNotEmpty
        ? filtered.sublist(startIndex, endIndex)
        : <PaymentTransaction>[];

    return Column(
      children: [
        // ── Info Banner ──────────────────────────────────────
        Padding(
          padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 0),
          child: ScreenNote(
            icon: Icons.history,
            iconColor: AppColors.teal,
            backgroundColor: AppColors.tealLight,
            text:
                'View a complete record of your past transactions. Note: Only successful and completed payments are shown here.',
          ),
        ),

        // ── Search & Filters ─────────────────────────────────
        Container(
          color: AppColors.bgBase,
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
          child: Column(
            children: [
              // Search bar
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() {
                  _searchQuery = v;
                  _currentPage = 0;
                }),
                style: TextStyle(fontSize: 11.sp, color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Search by bill name or reference…',
                  hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 11.sp),
                  prefixIcon: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 3.w),
                    child: Icon(Icons.search_rounded,
                        color: AppColors.textMuted, size: 4.5.w),
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.close_rounded,
                              color: AppColors.textMuted, size: 4.w),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _currentPage = 0;
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColors.border)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColors.border)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColors.teal, width: 1.5)),
                ),
              ),
              SizedBox(height: 1.2.h),

              // Date filters
              Row(
                children: [
                  Expanded(
                    child: _DateChip(
                      label: _dateFrom != null
                          ? 'From: ${_dateFormat.format(_dateFrom!)}'
                          : 'From Date',
                      isActive: _dateFrom != null,
                      onTap: () => _pickDate(isFrom: true),
                      onClear: _dateFrom != null
                          ? () => setState(() {
                                _dateFrom = null;
                                _currentPage = 0;
                              })
                          : null,
                    ),
                  ),
                  SizedBox(width: 2.w),
                  Expanded(
                    child: _DateChip(
                      label: _dateTo != null
                          ? 'To: ${_dateFormat.format(_dateTo!)}'
                          : 'To Date',
                      isActive: _dateTo != null,
                      onTap: () => _pickDate(isFrom: false),
                      onClear: _dateTo != null
                          ? () => setState(() {
                                _dateTo = null;
                                _currentPage = 0;
                              })
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // ── Result count ─────────────────────────────────────
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 0.8.h),
          child: Row(
            children: [
              Container(
                  width: 3,
                  height: 14,
                  decoration: BoxDecoration(
                      color: AppColors.teal, borderRadius: BorderRadius.circular(2))),
              SizedBox(width: 2.w),
              Text(
                '${filtered.length} transaction${filtered.length != 1 ? 's' : ''} found',
                style: TextStyle(
                    fontSize: 10.sp,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),

        // ── List ─────────────────────────────────────────────
        Expanded(
          child: filtered.isEmpty
              ? _buildNoResultsState()
              : ListView.separated(
                  padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
                  itemCount: pageItems.length,
                  separatorBuilder: (_, __) => SizedBox(height: 1.h),
                  itemBuilder: (_, i) => _TransactionCard(
                    transaction: pageItems[i],
                    currencyFormat: _currencyFormat,
                    dateFormat: _dateFormat,
                    timeFormat: _timeFormat,
                    onTap: () => ReceiptDialog.show(context, pageItems[i]),
                  ),
                ),
        ),

        // ── Pagination ───────────────────────────────────────
        if (totalPages > 1) _buildPagination(totalPages),
      ],
    );
  }

  Widget _buildPagination(int totalPages) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
              color: AppColors.navy.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, -3))
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _PaginationButton(
            label: 'Previous',
            icon: Icons.chevron_left_rounded,
            iconFirst: true,
            enabled: _currentPage > 0,
            onTap: () => setState(() => _currentPage--),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 0.6.h),
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'Page ${_currentPage + 1} of $totalPages',
              style: TextStyle(
                  fontSize: 10.sp,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600),
            ),
          ),
          _PaginationButton(
            label: 'Next',
            icon: Icons.chevron_right_rounded,
            iconFirst: false,
            enabled: _currentPage < totalPages - 1,
            onTap: () => setState(() => _currentPage++),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? (_dateFrom ?? now) : (_dateTo ?? now),
      firstDate: DateTime(2020),
      lastDate: now,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
            colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: AppColors.teal)),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _dateFrom = picked;
        } else {
          _dateTo = picked;
        }
        _currentPage = 0;
      });
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 20.w,
              height: 20.w,
              decoration: BoxDecoration(
                  color: AppColors.bgBase,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border)),
              child: Icon(Icons.receipt_long_outlined,
                  size: 9.w, color: AppColors.textMuted),
            ),
            SizedBox(height: 3.h),
            Text('No Payment History',
                style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary)),
            SizedBox(height: 1.h),
            Text(
              'Your transaction history will appear here once you make a payment.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 10.5.sp, color: AppColors.textSecondary, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 16.w,
            height: 16.w,
            decoration: BoxDecoration(color: AppColors.bgBase, shape: BoxShape.circle),
            child:
                Icon(Icons.search_off_rounded, size: 7.w, color: AppColors.textMuted),
          ),
          SizedBox(height: 2.h),
          Text('No Matching Transactions',
              style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          SizedBox(height: 0.5.h),
          Text('Try adjusting your search or date filters',
              style: TextStyle(fontSize: 10.sp, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildErrorState(Object error) {
    final errStr = error.toString();
    final isIndexError = errStr.contains('requires an index') ||
        errStr.contains('failed-precondition');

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
                color: isIndexError
                    ? AppColors.amber.withOpacity(0.1)
                    : AppColors.statusFailed.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isIndexError
                    ? Icons.settings_system_daydream_rounded
                    : Icons.error_outline_rounded,
                size: 8.w,
                color: isIndexError ? AppColors.amber : AppColors.statusFailed,
              ),
            ),
            SizedBox(height: 2.5.h),
            Text(
              isIndexError
                  ? 'Database Setup Required'
                  : 'Error Loading History',
              style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary),
            ),
            SizedBox(height: 1.h),
            Text(
              isIndexError
                  ? 'A one-time database index is required. Check your debug console for a URL to create it automatically.'
                  : errStr,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 10.sp, color: AppColors.textSecondary, height: 1.5),
            ),
            SizedBox(height: 3.h),
            GestureDetector(
              onTap: () => ref.refresh(paymentHistoryProvider),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.5.h),
                decoration: BoxDecoration(
                  color: AppColors.teal,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                        color: AppColors.teal.withOpacity(0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4))
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh_rounded, color: Colors.white, size: 4.w),
                    SizedBox(width: 2.w),
                    Text('Retry',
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

// ── Transaction Card ───────────────────────────────────────────────────────────

class _TransactionCard extends StatelessWidget {
  final PaymentTransaction transaction;
  final NumberFormat currencyFormat;
  final DateFormat dateFormat;
  final DateFormat timeFormat;
  final VoidCallback onTap;

  const _TransactionCard({
    required this.transaction,
    required this.currencyFormat,
    required this.dateFormat,
    required this.timeFormat,
    required this.onTap,
  });

  IconData get _typeIcon {
    switch (transaction.type) {
      case PaymentTransactionType.dues:
        return Icons.account_balance_wallet_outlined;
      case PaymentTransactionType.oneTimeBill:
        return Icons.receipt_long_outlined;
      case PaymentTransactionType.rent:
        return Icons.home_work_outlined;
      case PaymentTransactionType.other:
        return Icons.payments_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
          boxShadow: AppColors.subtleShadow,
        ),
        child: Padding(
          padding: EdgeInsets.all(4.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top Row ──────────────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Type icon bubble
                  Container(
                    width: 11.w,
                    height: 11.w,
                    decoration: BoxDecoration(
                        color: AppColors.tealLight,
                        borderRadius: BorderRadius.circular(12)),
                    child: Icon(_typeIcon, color: AppColors.teal, size: 5.w),
                  ),
                  SizedBox(width: 3.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          transaction.description,
                          style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 0.3.h),
                        Text(transaction.periodDescription,
                            style: TextStyle(
                                fontSize: 9.5.sp, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  SizedBox(width: 2.w),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        currencyFormat.format(transaction.amount),
                        style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColors.teal),
                      ),
                      SizedBox(height: 0.5.h),
                      _StatusChip(status: transaction.status),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 1.5.h),

              // ── Bottom Meta Row ───────────────────────────────
              Container(
                padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                decoration: BoxDecoration(
                    color: AppColors.bgBase,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border)),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded,
                        size: 3.w, color: AppColors.textMuted),
                    SizedBox(width: 1.5.w),
                    Text(
                      '${dateFormat.format(transaction.paymentDate)}  ${timeFormat.format(transaction.paymentDate)}',
                      style: TextStyle(
                          fontSize: 9.sp,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    Flexible(
                      child: Text(
                        transaction.reference,
                        style: TextStyle(
                            fontSize: 9.sp,
                            color: AppColors.textMuted,
                            fontFamily: 'monospace'),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Status Chip ────────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  final PaymentTransactionStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;
    switch (status) {
      case PaymentTransactionStatus.success:
        color = AppColors.statusSuccess;
        label = 'SUCCESS';
        break;
      case PaymentTransactionStatus.pending:
        color = AppColors.statusPending;
        label = 'PENDING';
        break;
      case PaymentTransactionStatus.failed:
        color = AppColors.statusFailed;
        label = 'FAILED';
        break;
    }
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.3.h),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 8.sp,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 0.5)),
    );
  }
}

// ── Date Chip ──────────────────────────────────────────────────────────────────

class _DateChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  const _DateChip(
      {required this.label,
      required this.isActive,
      required this.onTap,
      this.onClear});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.2.h),
        decoration: BoxDecoration(
          color: isActive ? AppColors.teal.withOpacity(0.07) : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isActive ? AppColors.teal : AppColors.border),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded,
                size: 3.5.w, color: isActive ? AppColors.teal : AppColors.textMuted),
            SizedBox(width: 1.5.w),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 10.sp,
                  color: isActive ? AppColors.teal : AppColors.textSecondary,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child:
                    Icon(Icons.close_rounded, size: 3.5.w, color: AppColors.textMuted),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Pagination Button ──────────────────────────────────────────────────────────

class _PaginationButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool iconFirst;
  final bool enabled;
  final VoidCallback onTap;
  const _PaginationButton(
      {required this.label,
      required this.icon,
      required this.iconFirst,
      required this.enabled,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = enabled ? AppColors.teal : AppColors.textMuted;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: iconFirst
            ? [
                Icon(icon, color: color, size: 5.w),
                SizedBox(width: 1.w),
                Text(label,
                    style: TextStyle(
                        fontSize: 10.sp,
                        color: color,
                        fontWeight: FontWeight.w600))
              ]
            : [
                Text(label,
                    style: TextStyle(
                        fontSize: 10.sp,
                        color: color,
                        fontWeight: FontWeight.w600)),
                SizedBox(width: 1.w),
                Icon(icon, color: color, size: 5.w)
              ],
      ),
    );
  }
}

