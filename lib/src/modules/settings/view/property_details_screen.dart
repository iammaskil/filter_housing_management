import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_hero_card.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PropertyDetailsScreen extends ConsumerWidget {
  const PropertyDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(myHousingPlanProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: CustomAppBar(
        title: 'PROPERTY DETAILS',
        subtitle: 'View your housing plan',
        onBackPressed: () => Navigator.pop(context),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: planAsync.when(
              loading: () => const _Skeleton(),
              error: (_, __) => _MessageState(
                icon: Icons.cloud_off_rounded,
                color: AppColors.statusError,
                title: 'Couldn\'t load your plan',
                message: 'Check your connection and try again.',
                actionLabel: 'Retry',
                onAction: () => ref.invalidate(myHousingPlanProvider),
              ),
              data: (plan) {
                if (plan == null) {
                  return _MessageState(
                    icon: Icons.home_work_outlined,
                    color: AppColors.primary,
                    title: 'No housing plan yet',
                    message: 'Once the estate manager assigns you to a plan, its details will show up here.',
                  );
                }

                final features = plan.extraFeatures;

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async => ref.invalidate(myHousingPlanProvider),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final tileWidth = (constraints.maxWidth - 32 - 12) / 2;

                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                        children: [
                          _HeroCard(planName: plan.planName, propertyType: plan.propertyType),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _StatTile(
                                  icon: Icons.bed_rounded,
                                  value: plan.bedroomCount,
                                  label: plan.bedroomCount == 1 ? 'Bedroom' : 'Bedrooms',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _StatTile(
                                  icon: Icons.bathtub_rounded,
                                  value: plan.bathroomCount,
                                  label: plan.bathroomCount == 1 ? 'Bathroom' : 'Bathrooms',
                                ),
                              ),
                            ],
                          ),
                          if (features.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Text(
                                  'Extra features',
                                  style: TextStyle(
                                    fontSize: 12.5.rf,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${features.length}',
                                    style: TextStyle(
                                      fontSize: 10.rf,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                for (final f in features)
                                  SizedBox(
                                    width: tileWidth,
                                    child: _FeatureTile(name: f.name, count: f.count),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ── Hero ────────────────────────────────────────────────────────────────────

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.planName, required this.propertyType});

  final String planName;
  final String propertyType;

  @override
  Widget build(BuildContext context) {
    return CustomHeroCard(
      watermarkIcon: Icons.home_work_rounded,
      pillIcon: Icons.apartment_rounded,
      pillText: propertyType,
      title: 'YOUR HOUSING PLAN',
      value: planName,
    );
  }
}

// ── Stat tile ───────────────────────────────────────────────────────────────

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.value, required this.label});

  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 22, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: TextStyle(
                    fontSize: 18.rf,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5.rf,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Feature tile ────────────────────────────────────────────────────────────

IconData _featureIcon(String name) {
  final n = name.toLowerCase();
  bool has(String k) => n.contains(k);

  if (has('pool')) return Icons.pool_rounded;
  if (has('balcon')) return Icons.balcony_rounded;
  if (has('boys') || has('quarters')) return Icons.house_siding_rounded;
  if (has('toilet') || has('wc')) return Icons.wc_rounded;
  if (has('kitchen')) return Icons.kitchen_rounded;
  if (has('sitting') || has('living') || has('lounge')) return Icons.weekend_rounded;
  if (has('dining')) return Icons.table_restaurant_rounded;
  if (has('study') || has('office')) return Icons.menu_book_rounded;
  if (has('store')) return Icons.inventory_2_rounded;
  if (has('laundry')) return Icons.local_laundry_service_rounded;
  if (has('garage') || has('parking')) return Icons.garage_rounded;
  if (has('garden') || has('yard')) return Icons.yard_rounded;
  if (has('terrace') || has('patio')) return Icons.deck_rounded;
  if (has('gym')) return Icons.fitness_center_rounded;
  if (has('generator') || has('power')) return Icons.bolt_rounded;
  if (has('borehole') || has('water')) return Icons.water_drop_rounded;
  if (has('security') || has('gate')) return Icons.security_rounded;
  return Icons.check_circle_outline_rounded;
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.name, required this.count});

  final String name;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(_featureIcon(name), size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.rf,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (count > 1) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '×$count',
                style: TextStyle(
                  fontSize: 10.rf,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── States ──────────────────────────────────────────────────────────────────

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
              style: TextStyle(
                fontSize: 15.rf,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5.rf,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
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
        decoration: BoxDecoration(
          color: AppColors.border.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(18),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_c),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(
          children: [
            _box(160),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _box(72)),
                const SizedBox(width: 12),
                Expanded(child: _box(72)),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: _box(56)),
                const SizedBox(width: 12),
                Expanded(child: _box(56)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}