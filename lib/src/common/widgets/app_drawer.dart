import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/modules/auth/controller/auth_controller.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/payment_history_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/resident_bills_screen.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/settings_controller.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/modules/unit/view/my_unit_screen.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────
const _kDrawerBg = Color(0xFFF4F7FB);
const _kSectionLabel = Color(0xFF8A9BB0);

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsController = ref.read(settingsControllerProvider.notifier);
    final authNotifier = ref.read(authControllerProvider.notifier);
    final userState = ref.watch(userProvider);
    final liveUser =
        ref.watch(unitUserStreamProvider).value ?? userState.user.value;
    final isMember =
        (liveUser?.isMember ?? false) || (liveUser?.isInUnit ?? false);

    final estateState = ref.watch(estateProvider);
    final pilotSettings = estateState.estate.valueOrNull?.pilotSettings;
    final isPilotModeEnabled = pilotSettings?.isEnabled ?? false;

    final planAsync = ref.watch(myHousingPlanProvider);
    final isAutomated =
        estateState.estate.valueOrNull?.isAutomatedPayments ?? false;
    final hasPlan = (liveUser?.housingPlanId != null &&
            liveUser!.housingPlanId!.isNotEmpty) ||
        (planAsync.valueOrNull != null);

    final bool billsLocked =
        isPilotModeEnabled && (pilotSettings?.paymentsLocked ?? false);
    final bool unitLocked =
        isPilotModeEnabled && (pilotSettings?.servicesLocked ?? false);
    final bool accessCardsLocked =
        isPilotModeEnabled && (pilotSettings?.servicesLocked ?? false);
    final bool paymentHistoryLocked =
        isPilotModeEnabled && (pilotSettings?.paymentsLocked ?? false);

    final estateFeatures = estateState.estate.valueOrNull?.features;
    final isAccessCardsFeatureOn = estateFeatures?.accessCards ?? true;
    final accessCardsEnabled = isAccessCardsFeatureOn && !accessCardsLocked;

    final drawerWidth = (MediaQuery.sizeOf(context).width * 0.82).clamp(280.0, 350.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 0, 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Drawer(
          width: drawerWidth,
          backgroundColor: _kDrawerBg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Sidebar Header (Profile) ──
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFEDF1F6)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: StreamBuilder(
                    stream: settingsController.residentStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                        final user = EstateUser.fromMap(
                          snapshot.data!.docs.first.data()
                              as Map<String, dynamic>,
                        );
                        return Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.primary,
                                    AppColors.primary.withValues(alpha: 0.65),
                                  ],
                                ),
                              ),
                              child: ClipOval(
                                child: SizedBox(
                                  height: 50,
                                  width: 50,
                                  child: user.imageUrl.isNotEmpty
                                      ? CachedNetworkImage(
                                          imageUrl: user.imageUrl,
                                          fit: BoxFit.cover,
                                          placeholder: (context, url) =>
                                              const LoadingImage(),
                                          errorWidget: (context, url, error) =>
                                              const Icon(
                                            Icons.person,
                                            color: Color(0xFF8A9BB0),
                                            size: 26,
                                          ),
                                        )
                                      : Container(
                                          color: AppColors.pofileImageCard,
                                          child: Icon(
                                            Icons.person,
                                            size: 26,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5.rf,
                                      color: const Color(0xFF1A2B3C),
                                      letterSpacing: -0.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.08),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(
                                            color: AppColors.primary
                                                .withValues(alpha: 0.18),
                                          ),
                                        ),
                                        child: Text(
                                          isMember ? 'Member' : 'Resident',
                                          style: TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 10.rf,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          user.address,
                                          style: TextStyle(
                                            color: const Color(0xFF8A9BB0),
                                            fontSize: 11.rf,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }
                      return _buildHeaderShimmer();
                    },
                  ),
                ),

                // ── Sidebar Menu Items (My Account) ──
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      _buildSectionHeader('My Account'),

                      _SidebarItem(
                        icon: Icons.home_work_outlined,
                        title: 'My Unit',
                        subtitle: 'Occupants, household & details',
                        isEnabled: !unitLocked,
                        onTap: () {
                          if (unitLocked) return;
                          Navigator.pop(context);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MyUnitScreen(),
                            ),
                          );
                        },
                      ),

                      _SidebarItem(
                        svgAsset: AppAssets.accessCard,
                        title: 'Access Cards',
                        subtitle: 'Digital passes & RFID cards',
                        isEnabled: accessCardsEnabled,
                        onTap: () {
                          if (!accessCardsEnabled) {
                            showInfoSnack(
                              context: context,
                              message:
                                  'Access Cards are not available for your estate',
                            );
                            return;
                          }
                          Navigator.pop(context);
                          context.push(AppRoutes.accessCards);
                        },
                      ),

                      // Bills & Payments (only for tenants with active plan in automated estates)
                      if (!isMember && isAutomated && hasPlan) ...[
                        _SidebarItem(
                          icon: Icons.receipt_long_outlined,
                          title: 'My Bills',
                          subtitle: 'View and pay estate charges',
                          isEnabled: !billsLocked,
                          onTap: () {
                            if (billsLocked) return;
                            Navigator.pop(context);
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ResidentBillsScreen(),
                              ),
                            );
                          },
                        ),
                        _SidebarItem(
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'Payment History',
                          subtitle: 'Past payments & receipts',
                          isEnabled: !paymentHistoryLocked,
                          onTap: () {
                            if (paymentHistoryLocked) return;
                            Navigator.pop(context);
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const PaymentHistoryScreen(),
                              ),
                            );
                          },
                        ),
                      ],

                      // Manual mode notice
                      if (!isMember && !isAutomated)
                        Container(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFEDF1F6)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  color: AppColors.primary, size: 16),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Payments are managed directly by your estate office.',
                                  style: TextStyle(
                                    fontSize: 10.5.rf,
                                    color: const Color(0xFF5A6B7D),
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 12),
                    ],
                  ),
                ),

                // ── Sidebar Footer (Logout) ──
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  padding: const EdgeInsets.only(top: 10),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Color(0xFFE3EAF2)),
                    ),
                  ),
                  child: Column(
                    children: [
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _showSignOutDialog(context, authNotifier),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.error.withValues(alpha: 0.15),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.error.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Icon(Icons.logout_rounded,
                                      color: AppColors.error, size: 17),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Log out',
                                  style: TextStyle(
                                    color: AppColors.error,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.rf,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Filter Housing',
                        style: TextStyle(
                          color: const Color(0xFF8A9BB0),
                          fontSize: 9.5.rf,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.3,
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
    );
  }

  void _showSignOutDialog(BuildContext context, AuthController authNotifier) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Sign Out',
          style: TextStyle(
            fontSize: 15.5.rf,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1A2B3C),
          ),
        ),
        content: Text(
          'Are you sure you want to log out of your account?',
          style: TextStyle(
            fontSize: 12.rf,
            color: const Color(0xFF5A7184),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: const Color(0xFF8A9BB0),
                fontSize: 12.rf,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              Navigator.pop(context);
              await authNotifier.signOut();
              if (!context.mounted) return;
              context.go(AppRoutes.login);
            },
            child: Text(
              'Log Out',
              style: TextStyle(
                color: AppColors.error,
                fontSize: 12.rf,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, top: 12, bottom: 8),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 12,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 7),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: _kSectionLabel,
              fontSize: 11.rf,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderShimmer() {
    return Row(
      children: [
        Shimmer.fromColors(
          highlightColor: Colors.grey.shade100,
          baseColor: Colors.grey.shade200,
          child: Container(
            height: 50,
            width: 50,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Shimmer.fromColors(
                highlightColor: Colors.grey.shade100,
                baseColor: Colors.grey.shade200,
                child: Container(
                  height: 16,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Shimmer.fromColors(
                highlightColor: Colors.grey.shade100,
                baseColor: Colors.grey.shade200,
                child: Container(
                  height: 12,
                  width: 90,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData? icon;
  final String? svgAsset;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool isEnabled;

  const _SidebarItem({
    this.icon,
    this.svgAsset,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isEnabled ? onTap : null,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedOpacity(
            opacity: isEnabled ? 1.0 : 0.45,
            duration: const Duration(milliseconds: 150),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isEnabled
                          ? AppColors.primary.withValues(alpha: 0.10)
                          : const Color(0xFFF1F4F8),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: !isEnabled
                          ? const Icon(
                              Icons.lock_rounded,
                              color: Color(0xFFB0BEC5),
                              size: 16,
                            )
                          : svgAsset != null
                              ? SvgPicture.asset(
                                  svgAsset!,
                                  width: 18,
                                  height: 18,
                                  colorFilter: ColorFilter.mode(
                                      AppColors.primary, BlendMode.srcIn),
                                )
                              : Icon(
                                  icon,
                                  color: AppColors.primary,
                                  size: 19,
                                ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: isEnabled
                                ? const Color(0xFF1A2B3C)
                                : const Color(0xFFB0BEC5),
                            fontWeight: FontWeight.w600,
                            fontSize: 12.8.rf,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: TextStyle(
                              color: isEnabled
                                  ? const Color(0xFF8A9BB0)
                                  : const Color(0xFFCFD8DC),
                              fontWeight: FontWeight.w400,
                              fontSize: 10.rf,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (isEnabled)
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: Color(0xFFD0D9E4),
                      size: 14,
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
