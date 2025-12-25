import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/modules/activation_guard/activation_guard_provider.dart';
import 'package:filter_housing_management_app/src/modules/auth/repository/auth_repository.dart';
import 'package:filter_housing_management_app/src/modules/dashboard/dashboard/view/widgets/dashboard_notification_list.dart';
import 'package:filter_housing_management_app/src/modules/dashboard/dashboard/view/widgets/image_carousel.dart';
import 'package:filter_housing_management_app/src/modules/dashboard/dashboard/view/widgets/notice_board.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/modules/push_notifications/services/one_signal_messaing_service.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import '../../../../../common/assets.dart';
import '../../../../../common/theme/text_style.dart';
import '../../../../../routes/app_routes.dart';
import 'bottom_nav_bar.dart';
import 'dashboard_card.dart';

class DashboardLoadedScreen extends ConsumerStatefulWidget {
  const DashboardLoadedScreen({super.key});

  @override
  ConsumerState<DashboardLoadedScreen> createState() =>
      _DashboardLoadedScreenState();
}

class _DashboardLoadedScreenState extends ConsumerState<DashboardLoadedScreen> {
  @override
  void initState() {
    // MessagingService().init(context, ref);
    OneSignalService().init(context, ref);

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    ref
        .watch(activationControllerProvider)
        .takeAction(ref.read(authRepositoryProvider), context);
    final notification = ref.read(notificationControllerProvider);

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ref.read(userProvider).user.value!.name,
              style: AppTextStyles.appBarTitle.copyWith(
                color: AppColors.textColor,
                fontSize: 18.sp,
              ),
            ),
            Text(
              'Welcome Back!',
              style: AppTextStyles.hintText.copyWith(
                color: AppColors.textColor,
                fontSize: 14.sp,
              ),
            )
          ],
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 5.w),
            child: GestureDetector(
              onTap: () {
                context.push(AppRoutes.notifiaction);
              },
              child: Container(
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
            ),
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
                  const ImageCarousel(),
                  2.sH(),
                  NoticeBoard(
                    notificationStream: notification.notificationStream,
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
                              ),
                            ),
                          ],
                        ),
                        DashboardNotificationList(
                          notificationStream: notification.notificationStream,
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
