import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_details.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_screen.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class DashboardNotificationList extends ConsumerWidget {
  final Stream<QuerySnapshot<Object?>> notificationStream;

  const DashboardNotificationList(
      {super.key, required this.notificationStream});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return StreamBuilder(
        stream: notificationStream,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            final notification = snapshot.data!.docs
                .map(
                  (e) => NotificationModel.fromMap(
                      e.data() as Map<String, dynamic>),
                )
                .where(
                  (item) =>
                      item.notificationTarget == NotificationTarget.all.name &&
                          item.notificationTarget ==
                              NotificationTarget.resident.name ||
                      item.targetUid.contains(
                        ref.read(userProvider).user.value!.uid,
                      ),
                )
                .toList();

            notification.sort((a, b) {
              final startTimeA = b.createdDate;
              final startTimeB = a.createdDate;
              return startTimeA.compareTo(startTimeB);
            });

            return notification.isNotEmpty
                ? Column(
                    children: [
                      2.2.sH(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Notifications',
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
                      Column(
                        children: List.generate(
                          notification.length > 4 ? 4 : notification.length,
                          (index) => ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 0,
                            ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => NotificationDetails(
                                    model: notification[index]),
                              ),
                            ),
                            title: Text(
                              notification[index].title,
                              style: AppTextStyles.cardTitle,
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  notification[index]
                                      .createdDate
                                      .formatDateMMMDYYY(),
                                  style: AppTextStyles.cardTitle.copyWith(
                                    // fontSize: 10.sp,
                                    color: AppColors.greyText,
                                  ),
                                ),
                              ],
                            ),
                            leading: leadingNotification(
                              notificationTypeFromString(
                                  notification[index].notificationType),
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : const SizedBox();
          }
          return const SizedBox();
        });
  }
}
