import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/modules/activation_guard/activation_guard_provider.dart';
import 'package:filter_housing_management_app/src/modules/auth/repository/auth_repository.dart';
import 'package:filter_housing_management_app/src/modules/dashboard/dashboard/view/widgets/dashboard_notification_list.dart';
import 'package:filter_housing_management_app/src/modules/dashboard/dashboard/view/widgets/image_carousel.dart';
import 'package:filter_housing_management_app/src/modules/dashboard/dashboard/view/widgets/topbar.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/payment_status_card.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/rent_info_card.dart';
import 'package:filter_housing_management_app/src/common/services/notifications/onesignal_service.dart';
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
import '../../../../../routes/app_routes.dart';
import 'bottom_nav_bar.dart';
import 'dashboard_card.dart';
import '../../../../../common/widgets/app_drawer.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/facility_rules_acceptance_screen.dart';
import 'package:filter_housing_management_app/src/common/model/estate.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';

const _kHeaderBg = Color(0xFFFFFFFF);
const _kHeaderAccent = Color(0xFF0D9B8A);
const _kBodyBg = Color(0xFFF4F7FB);

class DashboardLoadedScreen extends ConsumerStatefulWidget {
  const DashboardLoadedScreen({super.key});

  @override
  ConsumerState<DashboardLoadedScreen> createState() =>
      _DashboardLoadedScreenState();
}

class _DashboardLoadedScreenState extends ConsumerState<DashboardLoadedScreen> {
  bool _hasCheckedRules = false;

  @override
  void initState() {
    super.initState();
    OneSignalService.instance.syncResidentSession(ref: ref);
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

  void _checkFacilityRules(EstateUser user, Estate estate) {
    if (_hasCheckedRules) return;
    if (estate.facilityRules.isEmpty) return;

    final updated = estate.facilityRulesUpdatedAt;
    if (updated == null) return;

    final accepted = user.acceptedFacilityRulesAt;
    
    if (accepted == null || accepted.isBefore(updated)) {
      _hasCheckedRules = true;
      showGeneralDialog(
        context: context,
        barrierDismissible: false,
        pageBuilder: (context, _, __) => FacilityRulesAcceptanceScreen(
          estate: estate,
          user: user,
        ),
      );
    }
  }



  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _dateString() {
    final now = DateTime.now();
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }

  @override
  Widget build(BuildContext context) {
    // Watch the estate state to rebuild when it changes
    final estateState = ref.watch(estateProvider);

    // Watch user changes (static cache fallback)
    final userState = ref.watch(userProvider);
    // Live user stream from Firestore
    final liveUser =
        ref.watch(unitUserStreamProvider).value ?? userState.user.value;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final estate = estateState.estate.valueOrNull;
      if (estate != null && liveUser != null) {
        _checkFacilityRules(liveUser, estate);
      }
    });

    // Member-specific restrictions
    final isMember = liveUser?.isMember ?? false;
    final isInUnit = liveUser?.isInUnit ?? false;
    final isRestrictedByPrincipal = liveUser?.isRestrictedByPrincipal ?? false;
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

    // Feature flags from Estate (configured in Admin App) with user fallback
    final estateFeatures = estateState.estate.valueOrNull?.features;
    final invitationsEnabled = estateFeatures?.invitations ?? liveUser?.features?.invitations ?? true;
    final meetingsEnabled = estateFeatures?.meetings ?? liveUser?.features?.meetings ?? true;
    final complaintsEnabled = estateFeatures?.complaints ?? liveUser?.features?.complaints ?? true;
    final pollsEnabled = estateFeatures?.polls ?? liveUser?.features?.polls ?? true;

    return Scaffold(
      backgroundColor: _kBodyBg,
      drawer: const AppDrawer(),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Pinned strip — sits above the scroll, doesn't scroll away.
            TopAlertBanner(
              notificationStream: notification.notificationListStreamForUser,
            ),
            Expanded(
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: _DashboardHeader(
                          userName: userState.user.value?.name ?? 'User',
                          estateName:
                              estateState.estate.valueOrNull?.name ?? 'Estate',
                          greeting: _greeting(),
                          dateString: _dateString(),
                          notificationStream:
                              notification.notificationListStreamForUser,
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 3.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Rent info card (only visible for tenants in automated estates, not members)
                              if (!isMember &&
                                  estateState.estate.valueOrNull?.isAutomatedPayments == true)
                                const RentInfoCard(),
                              const ImageCarousel(),
                              // NoticeBoard(
                              //   notificationStream:
                              //       notification.notificationListStreamForUser,
                              // ),
                              2.sH(),
                              Row(
                                children: [
                                  Expanded(
                                    child: DashboardCard(
                                      asset: AppAssets.invitations,
                                      color: AppColors.purple,
                                      onPressed: () => context.push(
                                        AppRoutes.invitations,
                                      ),
                                      title: 'Invitations',
                                      subTitle: 'View invitation history',
                                      isEnabled: !memberBlocked &&
                                          invitationsEnabled,
                                    ),
                                  ),
                                  3.sW(),
                                  Expanded(
                                    child: DashboardCard(
                                      asset: AppAssets.meetingBnb,
                                      color: Colors.deepOrange,
                                      onPressed: () => context.push(
                                        AppRoutes.meetings,
                                      ),
                                      title: 'Meetings',
                                      subTitle:
                                          'Keep up with activities in your community',
                                      isEnabled: !memberBlocked &&
                                          !communityLocked &&
                                          meetingsEnabled,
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
                                      color: AppColors.primary,
                                      onPressed: () => context.push(
                                        AppRoutes.complaints,
                                      ),
                                      title: 'Complaints',
                                      subTitle: '⁠File complaint',
                                      isEnabled: !memberBlocked &&
                                          !communityLocked &&
                                          complaintsEnabled,
                                    ),
                                  ),
                                  3.sW(),
                                  Expanded(
                                    child: DashboardCard(
                                      asset: AppAssets.poll,
                                      color: Colors.blue,
                                      onPressed: () => context.push(
                                        AppRoutes.poll,
                                      ),
                                      title: 'Poll',
                                      subTitle:
                                          'Participate in decision making',
                                      isEnabled: !memberBlocked &&
                                          !communityLocked &&
                                          pollsEnabled,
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
                      ),
                    ],
                  ),
                  const Align(
                    alignment: Alignment.bottomCenter,
                    child: BottomNavBar(),
                  )
                ],
              ),
            ),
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
            height: 40,
            padding: const EdgeInsets.all(10),
            width: 40,
            decoration: BoxDecoration(
              color: Colors.transparent,
              border: Border.all(
                color: const Color(0xFF0D9B8A).withValues(alpha: 0.18),
              ),
              shape: BoxShape.circle,
            ),
            child: SvgPicture.asset(
              AppAssets.notificationBnb,
              colorFilter: const ColorFilter.mode(
                Color(0xFF0D9B8A),
                BlendMode.srcIn,
              ),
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
                    NotificationType.feature.name) {
                  continue;
                }

                if (!notificationData.usersViewed.contains(currentUid)) {
                  unreadCount++;
                }
              }

              if (unreadCount == 0) return const SizedBox.shrink();

              return Positioned(
                top: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.all(4),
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

class _DashboardHeader extends StatelessWidget {
  final String userName;
  final String estateName;
  final String greeting;
  final String dateString;
  final Stream<List<NotificationModel>> notificationStream;

  const _DashboardHeader({
    required this.userName,
    required this.estateName,
    required this.greeting,
    required this.dateString,
    required this.notificationStream,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
        decoration: const BoxDecoration(
          color: _kHeaderBg,
          border: Border(
            bottom: BorderSide(color: Color(0xFFE8EDF4), width: 1),
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _GridPainter())),
            Positioned(
              top: -3.h,
              right: -5.w,
              child: Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _kHeaderAccent.withValues(alpha: 0.08),
                      _kHeaderAccent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(4.5.w, 1.5.h, 4.5.w, 2.8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Builder(
                        builder: (context) => GestureDetector(
                          onTap: () => Scaffold.of(context).openDrawer(),
                          child: Container(
                            padding: EdgeInsets.all(2.5.w),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FAFA),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF0D9B8A).withValues(alpha: 0.18),
                              ),
                            ),
                            child: SvgPicture.asset(
                              AppAssets.drawer,
                              colorFilter: const ColorFilter.mode(
                                Color(0xFF0D9B8A),
                                BlendMode.srcIn,
                              ),
                              width: 5.w,
                              height: 5.w,
                            ),
                          ),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 3.w, vertical: 0.8.h),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F7FB),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFFE3EAF2),
                          ),
                        ),
                        child: Text(
                          dateString,
                          style: TextStyle(
                            color: const Color(0xFF5A7184),
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      _HeaderNotificationButton(
                          notificationStream: notificationStream),
                    ],
                  ),
                  SizedBox(height: 2.8.h),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              greeting.toUpperCase(),
                              style: TextStyle(
                                color: const Color(0xFF8A9BB0),
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.8,
                              ),
                            ),
                            SizedBox(height: 0.4.h),
                            Text(
                              userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: const Color(0xFF0D1B2A),
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      const PaymentStatusCard(),
                    ],
                  ),
                  SizedBox(height: 1.2.h),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        color: const Color(0xFF0D9B8A),
                        size: 15.sp,
                      ),
                      SizedBox(width: 1.5.w),
                      Expanded(
                        child: Text(
                          estateName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: const Color(0xFF5A7184),
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
  }
}

class _HeaderNotificationButton extends StatelessWidget {
  final Stream<List<NotificationModel>> notificationStream;
  const _HeaderNotificationButton({required this.notificationStream});

  @override
  Widget build(BuildContext context) {
    return const NotificationIconBadge();
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF0D9B8A).withValues(alpha: 0.04)
      ..strokeWidth = 0.6
      ..style = PaintingStyle.stroke;

    const step = 28.0;

    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
