import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/modules/auth/controller/auth_controller.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/payment_history_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/resident_bills_screen.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/settings_controller.dart';
import 'package:filter_housing_management_app/src/modules/unit/view/my_unit_screen.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';

// ── Design tokens (matches estate drawer) ───────────────────────────────────
const _kDrawerBg = Color(0xFFF4F7FB);
const _kTeal = Color(0xFF0D9B8A);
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
    final planName = planAsync.valueOrNull?.planName ?? 'Loading plan...';
    final isAutomated = estateState.estate.valueOrNull?.isAutomatedPayments ?? false;
    final hasPlan = (liveUser?.housingPlanId != null && liveUser!.housingPlanId!.isNotEmpty) ||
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
    final isAccessCardsFeatureOn = estateFeatures?.accessCards ?? liveUser?.features?.accessCards ?? true;
    final accessCardsEnabled = isAccessCardsFeatureOn && !accessCardsLocked;

    return Padding(
      padding: EdgeInsets.only(left: 2.w, top: 1.5.h, bottom: 1.5.h),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Drawer(
          width: 80.w,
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
                  margin: EdgeInsets.fromLTRB(3.5.w, 2.h, 3.5.w, 1.5.h),
                  padding:
                      EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.2.h),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFEDF1F6)),
                  ),
                  child: StreamBuilder(
                    stream: settingsController.residentStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        EstateUser user = EstateUser.fromMap(
                          snapshot.data!.docs.first.data()
                              as Map<String, dynamic>,
                        );
                        return Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    _kTeal,
                                    Color(0xFF4DD8C8),
                                  ],
                                ),
                              ),
                              child: ClipOval(
                                child: SizedBox(
                                  height: 8.h,
                                  width: 8.h,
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
                                            size: 30,
                                          ),
                                        )
                                      : Container(
                                          color: AppColors.pofileImageCard,
                                          child: Icon(
                                            Icons.person,
                                            size: 3.5.h,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            SizedBox(width: 3.5.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15.5.sp,
                                      color: const Color(0xFF1A2B3C),
                                      letterSpacing: -0.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  SizedBox(height: 0.7.h),
                                  Row(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 2.4.w,
                                            vertical: 0.45.h),
                                        decoration: BoxDecoration(
                                          color: _kTeal.withValues(alpha: 0.08),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(
                                            color: _kTeal.withValues(alpha: 0.18),
                                          ),
                                        ),
                                        child: Text(
                                          isMember ? 'Member' : 'Resident',
                                          style: TextStyle(
                                            color: _kTeal,
                                            fontSize: 11.5.sp,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 1.6.w),
                                        Expanded(
                                          child: Text(
                                            user.address,
                                            style: TextStyle(
                                              color: const Color(0xFF8A9BB0),
                                              fontSize: 12.sp,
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

                // ── Sidebar Menu Items ──
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.symmetric(horizontal: 3.5.w),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      _buildSectionHeader('My Account'),

                      // Members don't have bills — hide for member-type residents
                      // In automated estates, only show bills if resident actually has an assigned plan
                      if (!isMember && isAutomated && hasPlan)
                        _SidebarItem(
                          icon: Icons.receipt_long_outlined,
                          title: 'My Bills',
                          accent: const Color(0xFF3B82F6),
                          isEnabled: !billsLocked,
                          onTap: () async {
                            if (billsLocked) return;
                            await Future.delayed(
                                const Duration(milliseconds: 150));
                            if (!context.mounted) return;
                            Navigator.pop(context);
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ResidentBillsScreen(),
                              ),
                            );
                          },
                        ),
                      _SidebarItem(
                        icon: Icons.home_work_outlined,
                        title: 'My Unit',
                        accent: const Color(0xFF8A9BB0),
                        isEnabled: !unitLocked,
                        onTap: () async {
                          if (unitLocked) return;
                          await Future.delayed(
                              const Duration(milliseconds: 150));
                          if (!context.mounted) return;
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
                        accent: const Color(0xFF378ADD),
                        isEnabled: accessCardsEnabled,
                        onTap: () async {
                          if (!accessCardsEnabled) {
                            showInfoSnack(
                              context: context,
                              message:
                                  'Access Cards are not available for your estate',
                            );
                            return;
                          }
                          await Future.delayed(
                              const Duration(milliseconds: 150));
                          if (!context.mounted) return;
                          Navigator.pop(context);
                          context.push('/access-cards');
                        },
                      ),
                      // Members don't have payment history — only show for automated with plan
                      if (!isMember && isAutomated && hasPlan)
                        _SidebarItem(
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'Payment History',
                          accent: const Color(0xFF3B82F6),
                          isEnabled: !paymentHistoryLocked,
                          onTap: () async {
                            if (paymentHistoryLocked) return;
                            await Future.delayed(
                                const Duration(milliseconds: 150));
                            if (!context.mounted) return;
                            Navigator.pop(context);
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const PaymentHistoryScreen(),
                              ),
                            );
                          },
                        ),
                      // In manual mode: show informational tile explaining why
                      // payment items (My Bills, Payment History) are not shown.
                      if (!isMember && !isAutomated)
                        Container(
                          margin: EdgeInsets.only(top: 0.8.h, bottom: 0.5.h),
                          padding: EdgeInsets.symmetric(
                              horizontal: 4.w, vertical: 1.5.h),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFEDF1F6)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  color: _kSectionLabel, size: 5.w),
                              SizedBox(width: 3.w),
                              Expanded(
                                child: Text(
                                  'Payments are managed by your estate office.',
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: const Color(0xFF5A6B7D),
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      SizedBox(height: 1.h),
                    ],
                  ),
                ),

                // ── Sidebar Footer (Logout) ──
                Container(
                  margin: EdgeInsets.fromLTRB(3.5.w, 0, 3.5.w, 1.5.h),
                  padding: EdgeInsets.only(top: 1.6.h),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Color(0xFFE3EAF2)),
                    ),
                  ),
                  child: GestureDetector(
                    onTap: () {
                      authNotifier
                          .signOut()
                          .then((_) => context.go(AppRoutes.login));
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 4.w, vertical: 1.7.h),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(1.8.w),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.logout_rounded,
                                color: AppColors.error, size: 4.8.w),
                          ),
                          SizedBox(width: 3.2.w),
                          Text(
                            'Log out',
                            style: TextStyle(
                              color: AppColors.error,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5.sp,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: EdgeInsets.only(left: 2.5.w, top: 1.2.h, bottom: 1.1.h),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 12,
            decoration: BoxDecoration(
              color: _kTeal,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          SizedBox(width: 1.8.w),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: _kSectionLabel,
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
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
            height: 7.h,
            width: 7.h,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
        SizedBox(width: 3.5.w),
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
              SizedBox(height: 1.h),
              Shimmer.fromColors(
                highlightColor: Colors.grey.shade100,
                baseColor: Colors.grey.shade200,
                child: Container(
                  height: 12,
                  width: 22.w,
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
  final VoidCallback onTap;
  final bool isEnabled;
  final Color accent;

  const _SidebarItem({
    this.icon,
    this.svgAsset,
    required this.title,
    required this.onTap,
    this.isEnabled = true,
    this.accent = _kTeal,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 0.2.h),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedOpacity(
          opacity: isEnabled ? 1.0 : 0.5,
          duration: const Duration(milliseconds: 150),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.1.h),
            decoration: const BoxDecoration(
              color: Colors.transparent,
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(2.w),
                  decoration: BoxDecoration(
                    color: isEnabled
                        ? AppColors.primary.withValues(alpha: 0.1)
                        : const Color(0xFFF1F4F8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: !isEnabled
                      ? Icon(
                          Icons.lock_rounded,
                          color: const Color(0xFFB0BEC5),
                          size: 4.8.w,
                        )
                      : svgAsset != null
                          ? SvgPicture.asset(
                              svgAsset!,
                              width: 4.8.w,
                              height: 4.8.w,
                              colorFilter: ColorFilter.mode(
                                  AppColors.primary, BlendMode.srcIn),
                            )
                          : Icon(
                              icon,
                              color: AppColors.primary,
                              size: 4.8.w,
                            ),
                ),
                SizedBox(width: 3.2.w),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: isEnabled
                          ? const Color(0xFF1A2B3C)
                          : const Color(0xFFB0BEC5),
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5.sp,
                    ),
                  ),
                ),
                if (isEnabled)
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Color(0xFFD0D9E4),
                    size: 11,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
