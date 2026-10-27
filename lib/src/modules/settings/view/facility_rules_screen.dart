import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

class FacilityRulesScreen extends ConsumerStatefulWidget {
  const FacilityRulesScreen({super.key});

  @override
  ConsumerState<FacilityRulesScreen> createState() => _FacilityRulesScreenState();
}

class _FacilityRulesScreenState extends ConsumerState<FacilityRulesScreen> {
  List<String>? _previousRules;

  @override
  void initState() {
    super.initState();
    _loadPreviousRules();
  }

  Future<void> _loadPreviousRules() async {
    final user = ref.read(userProvider).user.value;
    if (user == null) return;
    final prefs = await SharedPreferences.getInstance();
    final prev = prefs.getStringList('cached_facility_rules_${user.uid}');
    if (mounted) {
      setState(() {
        _previousRules = prev;
      });
    }
  }

  Future<void> _updateCachedRules(List<String> currentRules) async {
    final user = ref.read(userProvider).user.value;
    if (user == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('cached_facility_rules_${user.uid}', currentRules);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProvider).user.value;
    final estateAsync = ref.watch(estateProvider).estate;

    Future<void> refreshEstate() async {
      final estateId = user?.estateId ?? ref.read(userProvider).user.value?.estateId;
      if (estateId != null && estateId.isNotEmpty) {
        await ref.read(estateProvider.notifier).getEstateById(estateId);
      }
    }

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
        title: 'FACILITY RULES',
        subtitle: 'Guidelines for your estate',
        onBackPressed: () {
          // Cache current rules on exit so they are considered viewed
          final estate = ref.read(estateProvider).estate.valueOrNull;
          if (estate != null && estate.facilityRules.isNotEmpty) {
            _updateCachedRules(estate.facilityRules);
          }
          Navigator.pop(context);
        },
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: estateAsync.when(
              loading: () => const _Skeleton(),
              error: (_, __) => _MessageState(
                icon: Icons.cloud_off_rounded,
                color: AppColors.statusError,
                title: 'Couldn\'t load the rules',
                message: 'Check your connection and try again.',
                actionLabel: 'Retry',
                onAction: refreshEstate,
              ),
              data: (estate) {
                final rules = estate.facilityRules;

                if (rules.isEmpty) {
                  return _MessageState(
                    icon: Icons.gavel_rounded,
                    color: AppColors.primary,
                    title: 'No rules posted yet',
                    message: 'Your estate hasn\'t set any facility rules. They\'ll appear here once added.',
                  );
                }

                final prev = _previousRules;
                final hasPrev = prev != null && prev.isNotEmpty;
                final removedRules = hasPrev
                    ? prev.where((r) => !rules.contains(r)).toList()
                    : <String>[];

                final totalItems = 1 + (removedRules.isNotEmpty ? 1 : 0) + rules.length;

                return AppPaginatedListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                  isLoading: false,
                  isMoreLoading: false,
                  hasMore: false,
                  onRefresh: refreshEstate,
                  onLoadMore: () async {},
                  customItemCount: totalItems,
                  customItemBuilder: (context, index) {
                    if (index == 0) {
                      return Column(
                        children: [
                          _Hero(
                            count: rules.length,
                            updatedAt: estate.facilityRulesUpdatedAt,
                            acceptedAt: user?.acceptedFacilityRulesAt,
                          ),
                          const SizedBox(height: 16),
                        ],
                      );
                    }

                    if (removedRules.isNotEmpty && index == 1) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _RemovedRulesCard(removedRules: removedRules),
                      );
                    }

                    final ruleIndex = index - 1 - (removedRules.isNotEmpty ? 1 : 0);
                    final isNew = hasPrev && !prev.contains(rules[ruleIndex]);

                    return _Entrance(
                      index: ruleIndex,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _RuleCard(
                          number: ruleIndex + 1,
                          text: rules[ruleIndex],
                          isNew: isNew,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.count,
    this.updatedAt,
    this.acceptedAt,
  });

  final int count;
  final DateTime? updatedAt;
  final DateTime? acceptedAt;

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ESTATE REGULATIONS',
            style: AppTextStyles.titleRegular.copyWith(
              fontSize: 22.rf,
              color: AppColors.navy,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                '$count rule${count == 1 ? '' : 's'} in effect',
                style: AppTextStyles.subtitleRegular.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (updatedAt != null) ...[
                Text(' • ', style: TextStyle(color: AppColors.greyText)),
                Flexible(
                  child: Text(
                    'Updated: ${dateFormat.format(updatedAt!)}',
                    style: AppTextStyles.subtitleRegular.copyWith(
                      color: AppColors.greyText,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
          if (acceptedAt != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.check_circle_rounded,
                    size: 20, color: AppColors.statusSuccess),
                const SizedBox(width: 4),
                Text(
                  'Accepted on ${dateFormat.format(acceptedAt!)}',
                  style: AppTextStyles.subtitleRegular.copyWith(
                    color: AppColors.statusSuccess,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Divider(height: 16, color: AppColors.border),
        ],
      ),
    );
  }
}

class _RemovedRulesCard extends StatelessWidget {
  final List<String> removedRules;
  const _RemovedRulesCard({required this.removedRules});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.remove_circle_outline_rounded, color: Colors.red, size: 18),
              const SizedBox(width: 8),
              Text(
                'REMOVED RULES (${removedRules.length})',
                style: AppTextStyles.titleRegular.copyWith(
                  color: const Color(0xFF991B1B),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'The following rule${removedRules.length == 1 ? ' is' : 's are'} no longer in effect:',
            style: AppTextStyles.subtitleRegular.copyWith(color: const Color(0xFFB91C1C)),
          ),
          const SizedBox(height: 8),
          ...removedRules.map(
            (r) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: TextStyle(color: Colors.red.shade400, fontSize: 14)),
                  Expanded(
                    child: Text(
                      r,
                      style: AppTextStyles.subtitleRegular.copyWith(
                        color: const Color(0xFF7F1D1D),
                        decoration: TextDecoration.lineThrough,
                      ),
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

class _RuleCard extends StatelessWidget {
  final int number;
  final String text;
  final bool isNew;

  const _RuleCard({
    required this.number,
    required this.text,
    this.isNew = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isNew ? Colors.red.withValues(alpha: 0.4) : AppColors.border,
          width: isNew ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isNew
                  ? Colors.red.withValues(alpha: 0.12)
                  : AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: AppTextStyles.titleRegular.copyWith(
                color: isNew ? Colors.red : AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          text,
                          style: AppTextStyles.titleRegular.copyWith(height: 1.5),
                        ),
                      ),
                      if (isNew) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                '*',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Text(
                                'NEW',
                                style: AppTextStyles.subtitleRegular.copyWith(
                                  color: Colors.red,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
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

class _Entrance extends StatelessWidget {
  const _Entrance({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ms = 260 + (index > 8 ? 8 : index) * 60;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 14), child: c),
      ),
      child: child,
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: color),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.titleRegular.copyWith(fontSize: 15.rf),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.subtitleRegular.copyWith(height: 1.45),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Skeleton extends StatefulWidget {
  const _Skeleton();

  @override
  State<_Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<_Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _box(double h) => Container(
        height: h,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.border.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(16),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_c),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(
          children: [
            _box(80),
            const SizedBox(height: 8),
            _box(72),
            _box(72),
            _box(72),
          ],
        ),
      ),
    );
  }
}