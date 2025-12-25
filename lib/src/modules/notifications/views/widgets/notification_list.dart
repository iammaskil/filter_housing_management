// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_details.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_screen.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';

import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';

import '../../../estate/provider/user_provider.dart';

class NotificationList extends ConsumerWidget {
  final List<NotificationModel> notifications;

  const NotificationList({
    super.key,
    required this.notifications,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationNotifier = ref.read(notificationControllerProvider);
    return notifications.isEmpty
        ? Center(
            child: Text(
              'No notification found',
              style: AppTextStyles.cardTitle,
            ),
          )
        : ListView.builder(
            physics: const BouncingScrollPhysics(),
            itemCount: notifications.sortList().length,
            itemBuilder: (context, index) {
              final date = notifications.sortList()[index].keys.first;
              final notification = notifications.sortList()[index][date];

              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 5.w,
                ),
                child: Container(
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          offset: const Offset(0, 6),
                          blurRadius: 15,
                        ),
                      ]),
                  margin: EdgeInsets.only(bottom: 1.5.h, top: 1.h),
                  padding: EdgeInsets.symmetric(
                    horizontal: 2.w,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      2.sH(),
                      Padding(
                        padding: EdgeInsets.only(left: 4.w),
                        child: Text(
                          date,
                          style: AppTextStyles.cardTitle.copyWith(
                            color: AppColors.greyText,
                          ),
                        ),
                      ),
                      Column(
                        children: notification!.map(
                          (notification) {
                            bool userHasViewed =
                                notification.usersViewed.contains(
                              ref.read(userProvider).user.value!.uid,
                            );

                            return Padding(
                              padding: EdgeInsets.only(bottom: 0.h),
                              child: ListTile(
                                onTap: () {
                                  if (!userHasViewed) {
                                    notificationNotifier.addToUserViewedList(
                                        notificationId: notification.id);
                                  }
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (context) => NotificationDetails(
                                          model: notification),
                                    ),
                                  );
                                },
                                title: Text(
                                  notification.title,
                                  style: AppTextStyles.cardTitle
                                      .copyWith(fontSize: 12.sp),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      notification.details,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.estateInfoCardText
                                          .copyWith(
                                        // fontSize: 10.sp,
                                        color: AppColors.greyText,
                                      ),
                                    ),
                                    0.2.sH(),
                                    Text(
                                      notification.createdDate
                                          .getTimeInAmAndPm(),
                                      style: AppTextStyles.cardTitle.copyWith(
                                        // fontSize: 10.sp,
                                        color: AppColors.greyText,
                                      ),
                                    ),
                                  ],
                                ),
                                leading: SizedBox(
                                  width: 60,
                                  child: Row(
                                    children: [
                                      !userHasViewed
                                          ? Container(
                                              margin: const EdgeInsets.only(
                                                  right: 10),
                                              height: 8,
                                              width: 8,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: AppColors.primary,
                                              ),
                                            )
                                          : const SizedBox(),
                                      leadingNotification(
                                        notificationTypeFromString(
                                            notification.notificationType),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ).toList(),
                      ),
                      2.sH()
                    ],
                  ),
                ),
              );
            },
          );
  }
}
