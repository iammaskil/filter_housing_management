import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

class FacilityRulesAcceptanceScreen extends ConsumerStatefulWidget {
  final Estate estate;
  final EstateUser user;

  const FacilityRulesAcceptanceScreen({
    super.key,
    required this.estate,
    required this.user,
  });

  @override
  ConsumerState<FacilityRulesAcceptanceScreen> createState() =>
      _FacilityRulesAcceptanceScreenState();
}

class _FacilityRulesAcceptanceScreenState
    extends ConsumerState<FacilityRulesAcceptanceScreen> {
  bool _isLoading = false;
  bool _agreed = false;
  List<String>? _previousRules;

  @override
  void initState() {
    super.initState();
    _loadPreviousRules();
  }

  Future<void> _loadPreviousRules() async {
    final prefs = await SharedPreferences.getInstance();
    final prev = prefs.getStringList('cached_facility_rules_${widget.user.uid}');
    if (mounted) {
      setState(() {
        _previousRules = prev;
      });
    }
  }

  Future<void> _acceptRules() async {
    if (_isLoading || !_agreed) return;
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'cached_facility_rules_${widget.user.uid}',
        widget.estate.facilityRules,
      );

      final updatedUser = widget.user.copyWith(
        acceptedFacilityRulesAt: DateTime.now(),
      );
      if (!mounted) return;
      // updateResidentInfo pops the screen itself on success.
      await ref
          .read(settingsControllerProvider.notifier)
          .updateResidentInfo(updatedUser, context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: Text('Failed to accept rules: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final liveEstate = ref.watch(estateProvider).estate.valueOrNull ?? widget.estate;
    final rules = liveEstate.facilityRules;
    final prev = _previousRules;
    final hasPrev = prev != null && prev.isNotEmpty;
    final removedRules = hasPrev
        ? prev.where((r) => !rules.contains(r)).toList()
        : <String>[];

    final updated = liveEstate.facilityRulesUpdatedAt;
    final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.bgBase,
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Header ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(Icons.gavel_rounded, size: 28, color: AppColors.primary),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Facility rules updated',
                      style: AppTextStyles.titleRegular.copyWith(fontSize: 22.rf, letterSpacing: -0.5),
                    ),
                    const SizedBox(height: 8),
                    Text.rich(
                      TextSpan(
                        text: 'Please review and accept the latest rules for ',
                        children: [
                          TextSpan(
                            text: liveEstate.name,
                            style: AppTextStyles.titleRegular,
                          ),
                          const TextSpan(text: ' to continue.'),
                        ],
                      ),
                      style: AppTextStyles.subtitleRegular.copyWith(height: 1.5),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (rules.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              '${rules.length} rule${rules.length == 1 ? '' : 's'}',
                              style: AppTextStyles.subtitleRegular.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        if (updated != null) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Updated: ${dateFormat.format(updated)}',
                              style: AppTextStyles.subtitleRegular.copyWith(
                                color: AppColors.greyText,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // ── Rules ───────────────────────────────────────────
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  children: [
                    if (removedRules.isNotEmpty) ...[
                      _RemovedRulesCard(removedRules: removedRules),
                      const SizedBox(height: 12),
                    ],
                    for (int i = 0; i < rules.length; i++) ...[
                      _RuleCard(
                        number: i + 1,
                        text: rules[i],
                        isNew: hasPrev && !prev.contains(rules[i]),
                      ),
                      if (i < rules.length - 1) const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),

              // ── Sticky action bar ───────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _AgreeRow(
                      value: _agreed,
                      enabled: !_isLoading,
                      onChanged: (v) {
                        HapticFeedback.selectionClick();
                        setState(() => _agreed = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: _agreed ? 1 : 0.45,
                      child: IgnorePointer(
                        ignoring: !_agreed,
                        child: AppButton.solid(
                          text: 'I Accept',
                          isLoading: _isLoading,
                          onPressed: _acceptRules,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
  }
}

// ════════════════════════════════════════════════════════════════════════════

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

class _AgreeRow extends StatelessWidget {
  const _AgreeRow({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      label: 'I have read and agree to follow these facility rules',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? () => onChanged(!value) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: value ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: value ? AppColors.primary : AppColors.border,
                    width: 1.8,
                  ),
                ),
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 180),
                  scale: value ? 1 : 0,
                  child: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'I have read and agree to follow these facility rules.',
                  style: AppTextStyles.titleRegular.copyWith(height: 1.35),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}