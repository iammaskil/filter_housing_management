import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/modules/auth/controller/auth_controller.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/payment_history_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/resident_bills_screen.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/settings_controller.dart';
import 'package:filter_housing_management_app/src/modules/unit/view/my_unit_screen.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsController = ref.read(settingsControllerProvider.notifier);
    final authNotifier = ref.read(authControllerProvider.notifier);
    final isMember = ref.watch(isMemberProvider);
    final userState = ref.watch(userProvider);
    final estateState = ref.watch(estateProvider);
    final pilotSettings = estateState.estate.valueOrNull?.pilotSettings;
    final bool isPilotModeEnabled = pilotSettings?.isEnabled ?? false;

    final bool billsLocked = isPilotModeEnabled && (pilotSettings?.paymentsLocked ?? false);
    final bool unitLocked = isPilotModeEnabled && (pilotSettings?.servicesLocked ?? false);
    final bool accessCardsLocked = isPilotModeEnabled && (pilotSettings?.servicesLocked ?? false);
    final bool paymentHistoryLocked = isPilotModeEnabled && (pilotSettings?.paymentsLocked ?? false);

    final accessCardsEnabled =
        (userState.user.value?.features?.accessCards ?? false) && !accessCardsLocked;

    return Padding(
      padding: EdgeInsets.only(left: 2.w, top: 1.5.h, bottom: 1.5.h),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Drawer(
          width: 80.w,
          backgroundColor: const Color(0xFFF8F9FA),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Sidebar Header (Profile) ──
                Container(
                  margin: EdgeInsets.fromLTRB(4.w, 2.5.h, 4.w, 1.5.h),
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.grey.shade200),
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
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary,
                              ),
                              child: ClipOval(
                                child: SizedBox(
                                  height: 9.h,
                                  width: 9.h,
                                  child: user.imageUrl.isNotEmpty
                                      ? CachedNetworkImage(
                                          imageUrl: user.imageUrl,
                                          fit: BoxFit.cover,
                                          placeholder: (context, url) =>
                                              const LoadingImage(),
                                          errorWidget: (context, url, error) =>
                                              Icon(
                                            Icons.person,
                                            color: Colors.grey,
                                            size: 3.5.h,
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
                                    style: AppTextStyles.cardTitle.copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15.rf,
                                      color: const Color(0xFF1A1D1E),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  SizedBox(height: 0.5.h),
                                  Text(
                                    user.address,
                                    style: AppTextStyles.smallLabel.copyWith(
                                      color: AppColors.textSecondary,
                                      fontSize: 12.rf,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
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

                Padding(
                  padding: EdgeInsets.only(left: 7.w, top: 2.h, bottom: 1.h),
                  child: Text(
                    'MAIN MENU',
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 10.5.rf,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),

                // ── Sidebar Menu Items ──
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      // Members don't have bills — hide for member-type residents
                      if (!isMember && (estateState.estate.valueOrNull?.isAutomatedPayments ?? true))
                        _SidebarItem(
                          icon: Icons.receipt_long_outlined,
                          title: 'My Bills',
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
                        icon: Icons.credit_card_outlined,
                        title: 'Access Cards',
                        isEnabled: accessCardsEnabled,
                        onTap: () async {
                          if (!accessCardsEnabled) {
                            showInfoSnack(
                              context: context,
                              message: 'Access Cards are not available for your estate',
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
                      // Members don't have payment history
                      if (!isMember && (estateState.estate.valueOrNull?.isAutomatedPayments ?? true))
                        _SidebarItem(
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'Payment History',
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
                      if (!isMember &&
                          !(estateState.estate.valueOrNull?.isAutomatedPayments ?? true))
                        Container(
                          margin: EdgeInsets.only(top: 0.5.h),
                          padding: EdgeInsets.symmetric(
                              horizontal: 4.w, vertical: 1.5.h),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  color: Colors.grey.shade500, size: 5.w),
                              SizedBox(width: 3.w),
                              Expanded(
                                child: Text(
                                  'Payments are managed by your estate office.',
                                  style: TextStyle(
                                    fontSize: 11.rf,
                                    color: Colors.grey.shade600,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

                // ── Sidebar Footer (Logout) ──
                Container(
                  margin: EdgeInsets.symmetric(horizontal: 4.w),
                  padding: EdgeInsets.only(top: 1.5.h, bottom: 2.h),
                  decoration: BoxDecoration(
                    border:
                        Border(top: BorderSide(color: Colors.grey.shade200)),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: () {
                        authNotifier
                            .signOut(ref)
                            .then((_) => context.go(AppRoutes.login));
                      },
                      borderRadius: BorderRadius.circular(14),
                      splashColor: AppColors.error.withOpacity(0.15),
                      highlightColor: AppColors.error.withOpacity(0.08),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 4.w, vertical: 1.8.h),
                        decoration: BoxDecoration(
                          color: AppColors.error.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.logout_rounded,
                                color: AppColors.error, size: 6.w),
                            SizedBox(width: 3.5.w),
                            Text(
                              'Log out',
                              style: TextStyle(
                                color: AppColors.error,
                                fontWeight: FontWeight.w600,
                                fontSize: 15.rf,
                              ),
                            ),
                          ],
                        ),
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

  Widget _buildHeaderShimmer() {
    return Row(
      children: [
        Shimmer.fromColors(
          highlightColor: Colors.grey.shade100,
          baseColor: Colors.grey.shade200,
          child: Container(
            height: 9.h,
            width: 9.h,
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
  final IconData icon;
  final String title;
  final bool isEnabled;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 0.5.h),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          hoverColor: AppColors.primaryLight,
          splashColor: AppColors.primaryLight,
          highlightColor: AppColors.primary,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.8.h),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: isEnabled ? AppColors.primary : Colors.grey,
                  size: 6.5.w,
                ),
                SizedBox(width: 4.w),
                Expanded(
                  child: Opacity(
                    opacity: isEnabled ? 1.0 : 0.5,
                    child: Text(
                      title,
                      style: AppTextStyles.cardTitle.copyWith(
                        color:
                            isEnabled ? const Color(0xFF344054) : Colors.grey,
                        fontWeight: FontWeight.w500,
                        fontSize: 12.rf,
                      ),
                    ),
                  ),
                ),
                if (!isEnabled)
                  Icon(
                    Icons.lock_outline,
                    color: AppColors.textMuted,
                    size: 4.5.w,
                  )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
