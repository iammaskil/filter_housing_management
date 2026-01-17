// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart'; // Add this import
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_details.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_screen.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';

import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';

import '../../../estate/provider/user_provider.dart';

class NotificationList extends ConsumerStatefulWidget {
  final List<NotificationModel> notifications;

  const NotificationList({
    super.key,
    required this.notifications,
  });

  @override
  ConsumerState<NotificationList> createState() => _NotificationListState();
}

class _NotificationListState extends ConsumerState<NotificationList> {
  // Track expanded state for each date
  final Set<String> _expandedDates = {};

  void _toggleDateExpansion(String date) {
    setState(() {
      if (_expandedDates.contains(date)) {
        _expandedDates.remove(date);
      } else {
        _expandedDates.add(date);
      }
    });
  }

  List<Widget> _buildNotificationItems(List<NotificationModel> notifications) {
    final notificationNotifier = ref.read(notificationControllerProvider);
    final List<Widget> children = [];

    for (int i = 0; i < notifications.length; i++) {
      final notification = notifications[i];
      bool userHasViewed = notification.usersViewed.contains(
        ref.read(userProvider).user.value!.uid,
      );

      children.add(
        InkWell(
          onTap: () {
            if (!userHasViewed) {
              notificationNotifier.addToUserViewedList(
                notificationId: notification.id,
              );
            }
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => NotificationDetails(
                  model: notification,
                ),
              ),
            );
          },
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: 0.5.h,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Dot indicator for unread notifications
                Container(
                  margin: EdgeInsets.only(
                    right: 3.w,
                    top: 1.5.h,
                  ),
                  height: 8,
                  width: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: userHasViewed ? Colors.transparent : AppColors.primary,
                  ),
                ),
                // Notification icon
                Padding(
                  padding: EdgeInsets.only(right: 3.w),
                  child: leadingNotification(
                    notificationTypeFromString(
                      notification.notificationType,
                     
                    ), notification.source == 'admin',
                  ),
                ),
                // Notification content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: AppTextStyles.cardTitle.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.rf,
                          height: 1.3,
                        ),
                      ),
                      0.4.sH(),
                      Text(
                        notification.details,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.estateInfoCardText.copyWith(
                          fontWeight: FontWeight.w400,
                          color: AppColors.greyText,
                          height: 1.4,
                        ),
                      ),
                      0.8.sH(),
                      Text(
                        notification.createdDate.getTimeInAmAndPm(),
                        style: AppTextStyles.smallLabel.copyWith(
                          color: AppColors.greyText.withOpacity(0.7),
                          letterSpacing: 0.1,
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
      if (i != notifications.length - 1) {
        children.add(FadingDivider(horizontalPadding: 3.w, verticalPadding: 0.8.h));
      }
    }

    return children;
  }

  @override
  Widget build(BuildContext context) {
    return widget.notifications.isEmpty
        ? Center(
            child: Text(
              'No notification found',
              style: AppTextStyles.cardTitle.copyWith(
                color: AppColors.greyText,
                fontWeight: FontWeight.w500,
              ),
            ),
          )
        : ListView.builder(
            physics: const BouncingScrollPhysics(),
            itemCount: widget.notifications.sortList().length,
            itemBuilder: (context, index) {
              final date = widget.notifications.sortList()[index].keys.first;
              final notificationsForDate =
                  widget.notifications.sortList()[index][date]!;

              final bool isExpanded = _expandedDates.contains(date);
              final bool hasMoreThanFour = notificationsForDate.length > 4;

              // Determine which notifications to show
              final notificationsToShow = isExpanded
                  ? notificationsForDate
                  : hasMoreThanFour
                      ? notificationsForDate.sublist(0, 4)
                      : notificationsForDate;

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
                        color: Colors.black.withOpacity(0.08),
                        offset: const Offset(0, 2),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  margin: EdgeInsets.only(bottom: 1.8.h, top: 0.5.h),
                  padding: EdgeInsets.symmetric(
                    horizontal: 3.w,
                    vertical: 1.h,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      1.sH(),
                      Padding(
                        padding: EdgeInsets.only(
                          left: 2.w,
                          bottom: 1.2.h,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              date,
                              style: AppTextStyles.cardTitle.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.greyText,
                                letterSpacing: -0.1,
                              ),
                            ),
                            if (hasMoreThanFour)
                              InkWell(
                                onTap: () => _toggleDateExpansion(date),
                                child: Text(
                                  isExpanded ? 'See less' : 'See more',
                                  style: AppTextStyles.textButton,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Column(
                        children: _buildNotificationItems(notificationsToShow),
                      ),
                      // Show count when collapsed
                      if (!isExpanded && hasMoreThanFour)
                        Padding(
                          padding: EdgeInsets.only(top: 0.8.h),
                          child: Center(
                            child: Text(
                              '+ ${notificationsForDate.length - 4} more notifications',
                              style: AppTextStyles.cardTitle.copyWith(
                                fontWeight: FontWeight.w400,
                                fontSize: 12.rf,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
  }
}