import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';

// ── Panic History Full Screen ───────────────────────────────────────────────
class PanicLogsScreen extends StatefulWidget {
  final WidgetRef ref;
  const PanicLogsScreen({super.key, required this.ref});

  @override
  State<PanicLogsScreen> createState() => PanicLogsScreenState();
}

class PanicLogsScreenState extends State<PanicLogsScreen> {
  int _limit = 20;
  bool _isMoreLoading = false;

  static const _red = Color(0xFFEF4444);
  static const _amber = Color(0xFFF59E0B);
  static const _green = Color(0xFF10B981);
  static const _ink = Color(0xFF0F172A);
  static const _muted = Color(0xFF64748B);
  static const _track = Color(0xFFE2E8F0);
  static const _groupRadius = 18.0;

  Color _statusColor(String? status) {
    switch (status) {
      case 'acknowledged':
        return _green;
      case 'delivered':
        return _amber;
      default:
        return _red;
    }
  }

  IconData _statusIcon(String? status) {
    switch (status) {
      case 'acknowledged':
        return Icons.check_rounded;
      case 'delivered':
        return Icons.done_all_rounded;
      default:
        return Icons.north_east_rounded;
    }
  }

  String _statusLabel(String? status) {
    switch (status) {
      case 'acknowledged':
        return 'Responded';
      case 'delivered':
        return 'Delivered';
      default:
        return 'Sent';
    }
  }

  int _statusStep(String? status) {
    switch (status) {
      case 'acknowledged':
        return 2;
      case 'delivered':
        return 1;
      default:
        return 0;
    }
  }

  DateTime? _parseDate(Map<String, dynamic> data) {
    final s = data['createdAt'] as String?;
    return s != null ? DateTime.tryParse(s)?.toLocal() : null;
  }

  String _relative(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d').format(date);
  }

  String _dayLabel(DateTime? date) {
    if (date == null) return 'Unknown date';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('EEE, MMM d, yyyy').format(date);
  }

  bool _sameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return a == b;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.ref.read(userProvider).user.value;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: const CustomAppBar(
        title: 'PANIC HISTORY',
        subtitle: 'Your past alerts',
      ),
      body: user == null
          ? _stateView(
              icon: Icons.person_off_rounded,
              color: _muted,
              title: 'User not found',
              message: 'Sign in again to view your alert history.',
            )
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection(FP.panics)
                  .where('uid', isEqualTo: user.uid)
                  .orderBy('createdAt', descending: true)
                  .limit(_limit + 1) // Fetch one extra to know if hasMore
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return AppShimmer(
                    child: AppShimmer.groupedList(
                      dynamicTilesPerGroup: [1, 4, 3],
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return _stateView(
                    icon: Icons.cloud_off_rounded,
                    color: _red,
                    title: 'Could not load panic history',
                    message: 'Check your connection and try again.',
                  );
                }

                final allDocs = snapshot.data?.docs ?? [];
                final hasMore = allDocs.length > _limit;
                final docs = allDocs.take(_limit).toList();

                if (docs.isEmpty) {
                  return _stateView(
                    icon: Icons.shield_outlined,
                    color: _green,
                    title: 'No panic alerts sent yet',
                    message: 'Your past panic alerts will appear here.',
                  );
                }

                final statuses = docs
                    .map((d) =>
                        (d.data() as Map<String, dynamic>)['status'] as String?)
                    .toList();
                final responded =
                    statuses.where((s) => s == 'acknowledged').length;
                final delivered =
                    statuses.where((s) => s == 'delivered').length;
                final sent = statuses.length - responded - delivered;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Column(
                      children: [
                        _buildSummary(
                          total: docs.length,
                          hasMore: hasMore,
                          responded: responded,
                          delivered: delivered,
                          sent: sent,
                        ),
                        Expanded(
                          child: AppPaginatedListView<QueryDocumentSnapshot>(
                            items: docs,
                            hasMore: hasMore,
                            isLoading: false,
                            isMoreLoading: _isMoreLoading,
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                            onRefresh: () async {
                              setState(() => _limit = 20);
                            },
                            onLoadMore: () async {
                              if (hasMore && !_isMoreLoading) {
                                setState(() => _isMoreLoading = true);
                                await Future.delayed(
                                    const Duration(milliseconds: 200));
                                if (mounted) {
                                  setState(() {
                                    _limit += 20;
                                    _isMoreLoading = false;
                                  });
                                }
                              }
                            },
                            itemBuilder: (context, doc, index) {
                              final data = doc.data() as Map<String, dynamic>;
                              final date = _parseDate(data);
                              final prevDate = index > 0
                                  ? _parseDate(docs[index - 1].data()
                                      as Map<String, dynamic>)
                                  : null;
                              final nextDate = index < docs.length - 1
                                  ? _parseDate(docs[index + 1].data()
                                      as Map<String, dynamic>)
                                  : null;
                              final first = index == 0 || !_sameDay(date, prevDate);
                              final last = index == docs.length - 1 ||
                                  !_sameDay(date, nextDate);

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (first)
                                    Padding(
                                      padding: EdgeInsets.only(
                                          top: index == 0 ? 8 : 18, bottom: 10),
                                      child: SectionLabel(
                                        title: _dayLabel(date).toUpperCase(),
                                      ),
                                    ),
                                  _buildAlertRow(data, date,
                                      first: first, last: last),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  // ── Summary ───────────────────────────────────────────────
  // Left: total. Right: what each status means, with its count.

  Widget _buildSummary({
    required int total,
    required bool hasMore,
    required int responded,
    required int delivered,
    required int sent,
  }) {
    final segments = <(Color, int)>[
      (_green, responded),
      (_amber, delivered),
      (_red, sent),
    ].where((s) => s.$2 > 0).toList();

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_groupRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasMore ? '$total+' : '$total',
                      style: const TextStyle(
                        fontSize: 36,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      total == 1 && !hasMore
                          ? 'Panic alert\nsent'
                          : 'Panic alerts\nsent',
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  color: AppColors.border,
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _legendRow(_green, 'Responded',
                          'Security acknowledged your alert.', responded),
                      const SizedBox(height: 10),
                      _legendRow(
                          _amber,
                          'Delivered',
                          'Went through, but nobody has acknowledged it yet.',
                          delivered),
                      const SizedBox(height: 10),
                      _legendRow(
                          _red,
                          'Sent',
                          'Did not go through. Your device was likely offline.',
                          sent),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // const SizedBox(height: ),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  for (int i = 0; i < segments.length; i++) ...[
                    if (i > 0) const SizedBox(width: 2),
                    Expanded(
                      flex: segments[i].$2,
                      child: ColoredBox(color: segments[i].$1),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendRow(Color color, String label, String description, int count) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Container(
            height: 8,
            width: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 14.rf,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12.rf,
                  height: 1.3,
                  color: _muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$count',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
      ],
    );
  }

  // ── Alert row ─────────────────────────────────────────────
  // Rows of the same day fuse into one grouped block with inset dividers.

  Widget _buildAlertRow(
    Map<String, dynamic> data,
    DateTime? date, {
    required bool first,
    required bool last,
  }) {
    final status = data['status'] as String?;
    final color = _statusColor(status);
    final step = _statusStep(status);

    return Container(
      margin: EdgeInsets.only(bottom: last ? 4 : 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(first ? _groupRadius : 0),
          bottom: Radius.circular(last ? _groupRadius : 0),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 38,
                  width: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_statusIcon(status), color: color, size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: Text(
                              date != null
                                  ? DateFormat('h:mm a').format(date)
                                  : 'Unknown time',
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: _ink,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          Text(
                            _statusLabel(status),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        date != null ? _relative(date) : 'No date recorded',
                        style: const TextStyle(fontSize: 12, color: _muted),
                      ),
                      const SizedBox(height: 12),
                      _buildProgress(step, color),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!last)
            Container(
              height: 1,
              margin: const EdgeInsets.only(left: 64),
              color: AppColors.border,
            ),
        ],
      ),
    );
  }

  // Sent → Delivered → Responded as three segments.
  Widget _buildProgress(int step, Color color) {
    return Row(
      children: [
        for (int i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i <= step ? color : _track,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ── Empty / error ─────────────────────────────────────────

  Widget _stateView({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 64,
              width: 64,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, size: 28, color: color),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 13, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
