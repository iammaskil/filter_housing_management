import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/modules/activation_guard/activation_guard_provider.dart';
import 'package:filter_housing_management_app/src/modules/auth/repository/auth_repository.dart';
import 'package:filter_housing_management_app/src/modules/dashboard/dashboard/view/widgets/dashboard_notification_list.dart';
import 'package:filter_housing_management_app/src/modules/dashboard/dashboard/view/widgets/feature_notification_banner.dart';
import 'package:filter_housing_management_app/src/modules/dashboard/dashboard/view/widgets/image_carousel.dart';
import 'package:filter_housing_management_app/src/modules/dashboard/dashboard/view/widgets/notice_board.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/payment_status_card.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/rent_info_card.dart';
import 'package:filter_housing_management_app/src/modules/push_notifications/services/one_signal_messaing_service.dart';
import 'package:filter_housing_management_app/src/modules/auth/services/app_permission_handler.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import '../../../../../common/assets.dart';
import '../../../../../common/theme/text_style.dart';
import '../../../../../routes/app_routes.dart';
import 'bottom_nav_bar.dart';
import 'dashboard_card.dart';
import '../../../../../common/widgets/app_drawer.dart';

class DashboardLoadedScreen extends ConsumerStatefulWidget {
  const DashboardLoadedScreen({super.key});

  @override
  ConsumerState<DashboardLoadedScreen> createState() =>
      _DashboardLoadedScreenState();
}

class _DashboardLoadedScreenState extends ConsumerState<DashboardLoadedScreen> {
  @override
  void initState() {
    super.initState();
    OneSignalService().init(context, ref);
    AppPermissionHandler.requestResidentPermissions();

    // Fetch estate data when widget initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchEstateData();
    });
  }

  Future<void> _fetchEstateData() async {
    final userId = ref.read(userProvider).user.value;
    if (userId != null && userId.estateId.isNotEmpty) {
      await ref.read(estateProvider.notifier).getEstateById(userId.estateId);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch the estate state to rebuild when it changes
    final estateState = ref.watch(estateProvider);

    // You might also want to watch user changes
    final userState = ref.watch(userProvider);

    // Member-specific restrictions
    final isMember = ref.watch(isMemberTypeProvider);
    final isInUnit = ref.watch(isMemberProvider);
    final isRestrictedByPrincipal =
        userState.user.value?.isRestrictedByPrincipal ?? false;
    // Members not in a unit or restricted by principal: block feature cards
    final memberBlocked = isMember && (!isInUnit || isRestrictedByPrincipal);

    // Pilot Mode restrictions
    final pilotSettings = estateState.estate.valueOrNull?.pilotSettings;
    final bool isPilotModeEnabled = pilotSettings?.isEnabled ?? false;
    final bool communityLocked =
        isPilotModeEnabled && (pilotSettings?.communityLocked ?? false);

    // Handle activation guard
    ref
        .watch(activationControllerProvider)
        .takeAction(ref.read(authRepositoryProvider), context);
    final notification = ref.read(notificationControllerProvider);

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        centerTitle: false,
        leading: Builder(
          builder: (context) => GestureDetector(
            onTap: () => Scaffold.of(context).openDrawer(),
            child: Padding(
              padding: EdgeInsets.all(3.w),
              child: Container(
                margin: EdgeInsets.all(1.w),
                child: SvgPicture.asset(
                  AppAssets.drawer,
                  colorFilter: ColorFilter.mode(
                    AppColors.primary,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    userState.user.value?.name ?? 'User',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: AppTextStyles.appBarTitle.copyWith(
                      color: AppColors.textColor,
                      fontSize: 14.5.rf,
                    ),
                  ),
                ),
                SizedBox(width: 2.w),
                // Payment status indicator — shown for all residents.
                // For automated estates this reflects billing cycles; for
                // manual estates it reflects the manager's access toggle.
                const PaymentStatusCard(),
              ],
            ),
            0.5.sH(),
            // Properly handle AsyncValue with when() method
            estateState.estate.when(
              data: (estate) => Text(
                estate.name,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: AppTextStyles.hintText.copyWith(
                  // color: AppColors.textColor,
                  fontSize: 14.rf,
                ),
              ),
              loading: () => Text(
                'Loading estate...',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: AppTextStyles.hintText.copyWith(
                  // color: AppColors.textColor,
                  fontSize: 14.rf,
                ),
              ),
              error: (error, stackTrace) => Text(
                'Estate not found',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: AppTextStyles.hintText.copyWith(
                  // color: AppColors.textColor,
                  fontSize: 14.rf,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 5.w),
            child: const NotificationIconBadge(),
          )
        ],
      ),
      body: SafeArea(
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  // Feature notification banner above ads
                  FeatureNotificationBanner(
                    notificationStream:
                        notification.notificationListStreamForUser,
                  ),
                  // Rent info card (only visible for tenants, not members)
                  if (!isMember && (estateState.estate.valueOrNull?.isAutomatedPayments ?? true)) const RentInfoCard(),
                  const ImageCarousel(),
                  NoticeBoard(
                    notificationStream:
                        notification.notificationListStreamForUser,
                  ),

                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 5.w),
                    child: Column(
                      children: [
                        2.2.sH(),
                        Row(
                          children: [
                            Expanded(
                              child: DashboardCard(
                                asset: AppAssets.addEstate,
                                color: AppColors.purpleLight,
                                onPressed: () => context.push(
                                  AppRoutes.invitations,
                                ),
                                title: 'Invitations',
                                subTitle: 'View invitation history',
                                isEnabled: !memberBlocked &&
                                    (userState.user.value?.features
                                            ?.invitations ??
                                        false),
                              ),
                            ),
                            3.sW(),
                            Expanded(
                              child: DashboardCard(
                                asset: AppAssets.residents,
                                color: AppColors.peachLight,
                                onPressed: () => context.push(
                                  AppRoutes.meetings,
                                ),
                                title: 'Meetings',
                                subTitle:
                                    'Keep up with activities in your community',
                                isEnabled: !memberBlocked &&
                                    !communityLocked &&
                                    (userState.user.value?.features?.meetings ??
                                        false),
                              ),
                            ),
                          ],
                        ),
                        2.2.sH(),
                        Row(
                          children: [
                            Expanded(
                              child: DashboardCard(
                                asset: AppAssets.complaints,
                                color: AppColors.greenLight,
                                onPressed: () => context.push(
                                  AppRoutes.complaints,
                                ),
                                title: 'Complaints',
                                subTitle: '⁠File complaint',
                                isEnabled: !memberBlocked &&
                                    !communityLocked &&
                                    (userState
                                            .user.value?.features?.complaints ??
                                        false),
                              ),
                            ),
                            3.sW(),
                            Expanded(
                              child: DashboardCard(
                                asset: AppAssets.poll,
                                color: AppColors.blueLight,
                                onPressed: () => context.push(
                                  AppRoutes.poll,
                                ),
                                title: 'Poll',
                                subTitle: 'Participate in decision making',
                                isEnabled: !memberBlocked &&
                                    !communityLocked &&
                                    (userState.user.value?.features?.polls ??
                                        false),
                              ),
                            ),
                          ],
                        ),
                        2.2.sH(),
                        DashboardNotificationList(
                          notificationListStream:
                              notification.notificationListStreamForUser,
                        ),
                        15.sH(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Align(
              alignment: Alignment.bottomCenter,
              child: BottomNavBar(),
            )
          ],
        ),
      ),
    );
  }
}

class NotificationIconBadge extends ConsumerWidget {
  const NotificationIconBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notification = ref.read(notificationControllerProvider);

    return GestureDetector(
      onTap: () {
        context.push(AppRoutes.notifiaction);
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 50,
            padding: const EdgeInsets.all(12),
            width: 50,
            decoration: BoxDecoration(
              color: AppColors.greyExtremeLight,
              border: Border.all(
                color: AppColors.greyLight,
              ),
              shape: BoxShape.circle,
            ),
            child: SvgPicture.asset(
              AppAssets.notificationBnb,
              color: AppColors.primary,
            ),
          ),
          StreamBuilder<List<NotificationModel>>(
            stream: notification.notificationListStreamForUser,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox.shrink();

              int unreadCount = 0;
              final currentUid = ref.read(userProvider).user.value!.uid;

              for (var notificationData in snapshot.data!) {
                if (notificationData.notificationType ==
                    NotificationType.feature.name) continue;

                if (!notificationData.usersViewed.contains(currentUid)) {
                  unreadCount++;
                }
              }

              if (unreadCount == 0) return const SizedBox.shrink();

              return Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Text(
                    unreadCount > 99 ? '99+' : unreadCount.toString(),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 8.rf,
                      fontWeight: FontWeight.bold,
                      height: 1.0,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
