import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/common/model/payment_transaction.dart';
import 'package:filter_housing_management_app/src/modules/payments/controller/payment_controller.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/receipt_dialog.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';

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
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            children: [
              _buildSearchAndFilterSection(),
              Expanded(
                child: historyAsync.when(
                  data: (transactions) {
                    if (transactions.isEmpty) return _buildEmptyState();
                    return _buildContent(transactions);
                  },
                  loading: () => AppShimmer(
                    child: AppShimmer.groupedList(
                      dynamicTilesPerGroup: const [2, 3, 2],
                    ),
                  ),
                  error: (error, _) => _buildErrorState(error),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(List<PaymentTransaction> allTransactions) {
    final filtered = _applyFilters(allTransactions);
    final totalPages = (filtered.length / _pageSize).ceil();
    if (_currentPage >= totalPages && totalPages > 0) {
      _currentPage = totalPages - 1;
    }
    final startIndex = _currentPage * _pageSize;
    final endIndex = (startIndex + _pageSize).clamp(0, filtered.length);
    final pageItems = filtered.isNotEmpty
        ? filtered.sublist(startIndex, endIndex)
        : <PaymentTransaction>[];

    return Column(
      children: [
        // ── Result count ─────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Container(
                  width: 3,
                  height: 14,
                  decoration: BoxDecoration(
                      color: AppColors.teal,
                      borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 8),
              Text(
                '${filtered.length} transaction${filtered.length != 1 ? 's' : ''} found',
                style: TextStyle(
                    fontSize: 11.rf,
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  itemCount: pageItems.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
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

  Widget _buildSearchAndFilterSection() {
    return Container(
      color: AppColors.bgBase,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          // Search bar
          AppTextFormField(
            controller: _searchController,
            hint: 'Search by bill name or reference…',
            style: TextStyle(fontSize: 12.rf, color: AppColors.textPrimary),
            fillColor: AppColors.surface,
            onChanged: (v) => setState(() {
              _searchQuery = v;
              _currentPage = 0;
            }),
            prefixIcon: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Icon(Icons.search_rounded,
                  color: AppColors.textMuted, size: 18),
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.close_rounded,
                        color: AppColors.textMuted, size: 16),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                        _currentPage = 0;
                      });
                    },
                  )
                : null,
          ),
          const SizedBox(height: 10),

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
              const SizedBox(width: 8),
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
    );
  }

  Widget _buildPagination(int totalPages) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'Page ${_currentPage + 1} of $totalPages',
              style: TextStyle(
                  fontSize: 11.rf,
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
    final first = isFrom ? DateTime(2020) : (_dateFrom ?? DateTime(2020));
    final last = isFrom ? (_dateTo ?? now) : now;
    DateTime initial = isFrom ? (_dateFrom ?? now) : (_dateTo ?? now);
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
            colorScheme:
                Theme.of(ctx).colorScheme.copyWith(primary: AppColors.teal)),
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
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                  color: AppColors.bgBase,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border)),
              child: Icon(Icons.receipt_long_outlined,
                  size: 32, color: AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            Text('No Payment History',
                style: TextStyle(
                    fontSize: 15.rf,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            Text(
              'Your transaction history will appear here once you make a payment.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 10.5.rf,
                  color: AppColors.textSecondary,
                  height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                  color: AppColors.bgBase, shape: BoxShape.circle),
              child: Icon(Icons.search_off_rounded,
                  size: 26, color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            Text('No Matching Transactions',
                style: TextStyle(
                    fontSize: 12.rf,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            Text('Try adjusting your search or date filters',
                style:
                    TextStyle(fontSize: 10.rf, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(Object error) {
    final errStr = error.toString();
    final isIndexError = errStr.contains('requires an index') ||
        errStr.contains('failed-precondition');

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: isIndexError
                    ? AppColors.amber.withValues(alpha: 0.1)
                    : AppColors.statusFailed.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isIndexError
                    ? Icons.settings_system_daydream_rounded
                    : Icons.error_outline_rounded,
                size: 30,
                color: isIndexError ? AppColors.amber : AppColors.statusFailed,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isIndexError
                  ? 'Database Setup Required'
                  : 'Error Loading History',
              style: TextStyle(
                  fontSize: 14.rf,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              isIndexError
                  ? 'A one-time database index is required. Check your debug console for a URL to create it automatically.'
                  : errStr,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 10.rf, color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => ref.refresh(paymentHistoryProvider),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.teal,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.refresh_rounded,
                        color: Colors.white, size: 16),
                    const SizedBox(width: 8),
                    Text('Retry',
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
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top Row ──────────────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Type icon bubble
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                        color: AppColors.tealLight,
                        borderRadius: BorderRadius.circular(12)),
                    child: Icon(_typeIcon, color: AppColors.teal, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          transaction.description,
                          style: TextStyle(
                              fontSize: 12.5.rf,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(transaction.periodDescription,
                            style: TextStyle(
                                fontSize: 10.rf,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        currencyFormat.format(transaction.amount),
                        style: TextStyle(
                            fontSize: 12.5.rf,
                            fontWeight: FontWeight.w700,
                            color: AppColors.teal),
                      ),
                      const SizedBox(height: 4),
                      _StatusChip(status: transaction.status),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Bottom Meta Row ───────────────────────────────
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                    color: AppColors.bgBase,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border)),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded,
                        size: 13, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    Text(
                      '${dateFormat.format(transaction.paymentDate)}  ${timeFormat.format(transaction.paymentDate)}',
                      style: TextStyle(
                          fontSize: 10.rf,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    Flexible(
                      child: Text(
                        transaction.reference,
                        style: TextStyle(
                            fontSize: 10.rf,
                            color: AppColors.textSecondary,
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 9.5.rf,
              fontWeight: FontWeight.w700,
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
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.teal.withValues(alpha: 0.07)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border:
              Border.all(color: isActive ? AppColors.teal : AppColors.border),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded,
                size: 14,
                color: isActive ? AppColors.teal : AppColors.textMuted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11.rf,
                  color: isActive ? AppColors.teal : AppColors.textSecondary,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: Icon(Icons.close_rounded,
                    size: 14, color: AppColors.textMuted),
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
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: iconFirst
              ? [
                  Icon(icon, color: color, size: 20),
                  const SizedBox(width: 4),
                  Text(label,
                      style: TextStyle(
                          fontSize: 11.rf,
                          color: color,
                          fontWeight: FontWeight.w600))
                ]
              : [
                  Text(label,
                      style: TextStyle(
                          fontSize: 11.rf,
                          color: color,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(width: 4),
                  Icon(icon, color: color, size: 20)
                ],
        ),
      ),
    );
  }
}
