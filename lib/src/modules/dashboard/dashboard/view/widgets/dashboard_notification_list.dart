import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart'; // Add this import
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_details.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_screen.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';

class DashboardNotificationList extends ConsumerWidget {
  final Stream<QuerySnapshot<Object?>>? notificationStream;
  final Stream<List<NotificationModel>>? notificationListStream;

  const DashboardNotificationList({
    super.key,
    this.notificationStream,
    this.notificationListStream,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Use the provided list-stream if available (server-side merged stream), otherwise fall back to the raw QuerySnapshot stream
    if (notificationListStream != null) {
      return StreamBuilder<List<NotificationModel>>(
        stream: notificationListStream,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            List<NotificationModel> notification = snapshot.data!;
            notification.sort((a, b) {
              final aDate = a.updatedAt ?? a.createdDate;
              final bDate = b.updatedAt ?? b.createdDate;
              return bDate.compareTo(aDate);
            });

            return notification.isNotEmpty
                ? Column(
                    children: [
                      // Header section
                      Padding(
                        padding: EdgeInsets.only(bottom: 1.8.h),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Notifications',
                              style: AppTextStyles.appBarTitle.copyWith(
                                fontSize: 14.5.rf,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                context.push(AppRoutes.notifiaction);
                              },
                              child: Text(
                                'View all',
                                style: AppTextStyles.textButton.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Notifications list with FadingDivider
                      ..._buildDashboardNotificationItems(
                          notification, context),
                    ],
                  )
                : SizedBox(
                    height: 10.h,
                    child: Center(
                      child: Text(
                        'No notifications',
                        style: AppTextStyles.cardTitle.copyWith(
                          fontSize: 12.5.rf,
                          fontWeight: FontWeight.w400,
                          color: AppColors.greyText,
                        ),
                      ),
                    ),
                  );
          }
          return const SizedBox();
        },
      );
    }

    return StreamBuilder(
      stream: notificationStream,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          final currentUid = ref.read(userProvider).user.value!.uid;
          final currentEstateId = ref.read(userProvider).user.value!.estateId;
          final userStreet =
              ref.read(userProvider).user.value!.blockOrStreetName;

          List<NotificationModel> notification = snapshot.data!.docs
              .map((e) =>
                  NotificationModel.fromMap(e.data() as Map<String, dynamic>))
              .where((item) {
            // Skip feature notifications - they show in the FeatureBanner widget
            if (item.notificationType == NotificationType.feature.name) {
              return false;
            }

            // For notices, apply the same filtering as NoticeBoard
            if (item.notificationType == NotificationType.notice.name) {
              // Admin notices (source == 'admin' OR estateId is empty which indicates admin origin)
              final isAdminNotice =
                  item.source == 'admin' || item.estateId.isEmpty;
              if (isAdminNotice) {
                if (item.general && item.isShownToResident == true) return true;
                if (item.estateIds != null &&
                    item.estateIds!.contains(currentEstateId) &&
                    item.isShownToResident == true) {
                  return true;
                }
                return false;
              }
              // Estate notices: must match user's estate
              if (item.estateId == currentEstateId) {
                if (item.general && item.isShownToResident == true) return true;
                if (item.targetStreets.isNotEmpty) {
                  return userStreet != null &&
                      item.targetStreets.contains(userStreet);
                }
                return item.targetUid.contains(currentUid) &&
                    item.isShownToResident == true;
              }
              return false;
            }

            // For non-notice notifications, use the original logic
            final isForUser = item.targetUid.contains(currentUid) &&
                item.isShownToResident == true;
            final isGeneral = item.general == true;
            final isForEstate = item.estateId == currentEstateId;
            final isForAll =
                item.notificationTarget == NotificationTarget.all.name;
            final isForResidents =
                item.notificationTarget == NotificationTarget.resident.name &&
                    isForEstate;
            final isUserNotification =
                (isForUser || isGeneral) && (isForAll || isForResidents);

            return isUserNotification;
          }).toList();

          notification.sort((a, b) {
            final aDate = a.updatedAt ?? a.createdDate;
            final bDate = b.updatedAt ?? b.createdDate;
            return bDate.compareTo(aDate);
          });

          return notification.isNotEmpty
              ? Column(
                  children: [
                    // Header section
                    Padding(
                      padding: EdgeInsets.only(bottom: 1.8.h),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Notifications',
                            style: AppTextStyles.appBarTitle.copyWith(
                              fontSize: 14.5.rf,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              context.push(AppRoutes.notifiaction);
                            },
                            child: Text(
                              'View all',
                              style: AppTextStyles.textButton.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Notifications list with FadingDivider
                    ..._buildDashboardNotificationItems(notification, context),
                  ],
                )
              : SizedBox(
                  height: 10.h,
                  child: Center(
                    child: Text(
                      'No notifications',
                      style: AppTextStyles.cardTitle.copyWith(
                        fontSize: 12.5.rf,
                        fontWeight: FontWeight.w400,
                        color: AppColors.greyText,
                      ),
                    ),
                  ),
                );
        }
        return const SizedBox();
      },
    );
  }

  List<Widget> _buildDashboardNotificationItems(
      List<NotificationModel> notifications, context) {
    final int itemCount = notifications.length > 4 ? 4 : notifications.length;
    final List<Widget> children = [];

    for (int i = 0; i < itemCount; i++) {
      final notification = notifications[i];

      children.add(
        InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => NotificationDetails(
                model: notification,
              ),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 0.8.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Notification icon
                Padding(
                  padding: EdgeInsets.only(right: 3.w),
                  child: leadingNotification(
                    notificationTypeFromString(
                      notification.notificationType,
                    ),
                    notification.source == 'admin',
                  ),
                ),
                // Notification content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              style: AppTextStyles.cardTitle.copyWith(
                                fontSize: 13.rf,
                                fontWeight: FontWeight.w600,
                                height: 1.25,
                              ),
                            ),
                          ),
                          Text(
                            _formatDate(notification.createdDate),
                            style: AppTextStyles.hintText.copyWith(
                              fontSize: 10.rf,
                              fontWeight: FontWeight.w400,
                              color: AppColors.greyText,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 0.4.h),
                      Text(
                        notification.details,
                        maxLines: 2,
                        style: AppTextStyles.hintText.copyWith(
                          // fontSize: 10.sp,
                          fontWeight: FontWeight.w500,
                          color: AppColors.greyText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      // Add FadingDivider between items (except for the last one)
      if (i != itemCount - 1) {
        children.add(
          FadingDivider(horizontalPadding: 3.w, verticalPadding: 0.8.h),
        );
      }
    }

    return children;
  }

  String _formatDate(DateTime dateString) {
    try {
      final date = dateString.toLocal();
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inMinutes < 60) {
        return '${difference.inMinutes}m ago';
      } else if (difference.inHours < 24) {
        return '${difference.inHours}h ago';
      } else if (difference.inDays == 1) {
        return 'Yesterday';
      } else if (difference.inDays < 7) {
        return '${difference.inDays}d ago';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return dateString.toString();
    }
  }
}
