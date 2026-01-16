import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expandable_page_view/expandable_page_view.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';

class NoticeBoard extends ConsumerWidget {
  final Stream<List<DocumentSnapshot>> notificationStream;
  const NoticeBoard({super.key, required this.notificationStream});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationNotifier = ref.read(notificationControllerProvider);
    return StreamBuilder(
      stream: notificationStream,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          final notification = snapshot.data!
              .map(
                (e) =>
                    NotificationModel.fromMap(e.data() as Map<String, dynamic>),
              )
              .where(
                (item) =>
                    item.notificationType == NotificationType.notice.name &&
                    item.estateId ==
                        ref.read(userProvider).user.value!.estateId,
              )
              .toList();

          return Visibility(
            visible: notification.isNotEmpty,
            child: Column(
              children: [
                2.2.sH(),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5.5.w),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Estate Notices 📣',
                        style: AppTextStyles.cardTitle,
                      ),
                      InkWell(
                        onTap: () {
                          context.push(AppRoutes.notifiaction);
                        },
                        child: Text(
                          'View all',
                          style: AppTextStyles.cardTitle.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                2.sH(),
                SizedBox(
                  width: 100.w,
                  child: ExpandablePageView(
                      controller: PageController(viewportFraction: 0.9),
                      children: List.generate(
                        notification.length,
                        (index) => InkWell(
                          onTap: () {
                            bool userHasViewed =
                                notification[index].usersViewed.contains(
                                      ref.read(userProvider).user.value!.uid,
                                    );

                            if (!userHasViewed) {
                              notificationNotifier.addToUserViewedList(
                                notificationId: notification[index].id,
                              );
                            }

                            context.push(AppRoutes.notifiaction, extra: true);
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(right: 16),
                            child: SizedBox(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: notification[index]
                                          .details
                                          .contains('Complaints')
                                      ? AppColors.greenLight
                                      : notification[index]
                                              .details
                                              .contains('Meetings')
                                          ? AppColors.peachLight
                                          : notification[index]
                                                  .details
                                                  .contains('Invitations')
                                              ? AppColors.blueLight
                                              : notification[index]
                                                      .details
                                                      .contains('Polls')
                                                  ? AppColors.blueLight
                                                  : AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      notification[index].title,
                                      style: AppTextStyles.cardTitle,
                                      // .copyWith(fontSize: 10.sp),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      notification[index].details,
                                      style: AppTextStyles.estateInfoCardText,
                                      // .copyWith(fontSize: 10.sp),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    )
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      )),
                ),
              ],
            ),
          );
        }
        return const SizedBox();
      },
    );
  }
}
