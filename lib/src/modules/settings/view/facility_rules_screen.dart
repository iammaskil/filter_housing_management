import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_hero_card.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';

class FacilityRulesScreen extends ConsumerWidget {
  const FacilityRulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        onBackPressed: () => Navigator.pop(context),
      ),
      body: SafeArea(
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

            return AppPaginatedListView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 5.h),
              isLoading: false,
              isMoreLoading: false,
              hasMore: false,
              onRefresh: refreshEstate,
              onLoadMore: () async {},
              customItemCount: rules.length + 1,
              customItemBuilder: (context, index) {
                if (index == 0) {
                  return Column(
                    children: [
                      _Hero(count: rules.length),
                      SizedBox(height: 2.h),
                    ],
                  );
                }
                final i = index - 1;
                return _Entrance(
                  index: i,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 1.3.h),
                    child: _RuleCard(number: i + 1, text: rules[i]),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return CustomHeroCard(
      watermarkIcon: Icons.gavel_rounded,
      pillIcon: Icons.gavel_rounded,
      pillText: 'Guidelines',
      title: 'RULES TO FOLLOW',
      value: '$count Rule${count == 1 ? '' : 's'}',
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: TextStyle(
                fontSize: 11.5.rf,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          SizedBox(width: 3.5.w),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 12.rf,
                  height: 1.5,
                  color: AppColors.textPrimary,
                ),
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
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 9.w, color: color),
            ),
            SizedBox(height: 2.2.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15.rf,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 0.8.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5.rf, height: 1.45, color: AppColors.textSecondary),
            ),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: 2.4.h),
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
        margin: EdgeInsets.only(bottom: 1.3.h),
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
        padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 0),
        child: Column(
          children: [
            _box(10.h),
            SizedBox(height: 0.7.h),
            _box(9.h),
            _box(9.h),
            _box(9.h),
          ],
        ),
      ),
    );
  }
}