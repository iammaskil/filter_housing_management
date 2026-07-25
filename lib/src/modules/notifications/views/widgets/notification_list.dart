// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_details.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_screen.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';

import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';

import '../../../estate/provider/user_provider.dart';

// ── Design Tokens ──────────────────────────────────────────────────────────────

// ── Widget ─────────────────────────────────────────────────────────────────────

class NotificationList extends ConsumerStatefulWidget {
  final List<NotificationModel> notifications;
  final ScrollPhysics? physics;
  final bool shrinkWrap;

  const NotificationList({
    super.key,
    required this.notifications,
    this.physics,
    this.shrinkWrap = false,
  });

  @override
  ConsumerState<NotificationList> createState() => _NotificationListState();
}

class _NotificationListState extends ConsumerState<NotificationList> {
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
      final userHasViewed = notification.usersViewed.contains(
        ref.read(userProvider).user.value!.uid,
      );

      children.add(
        InkWell(
          onTap: () {
            if (!userHasViewed) {
              notificationNotifier.addToUserViewedList(
                notificationId: notification.id,
                estateId: notification.estateId,
                source: notification.source,
              );
            }
            navigateToNotificationTarget(context, ref, notification);
          },
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 0.4.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Unread dot ────────────────────────────────
                Padding(
                  padding: EdgeInsets.only(right: 2.w, top: 1.4.h),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 7,
                    width: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          userHasViewed ? Colors.transparent : AppColors.teal,
                    ),
                  ),
                ),

                // ── Type icon ─────────────────────────────────
                Padding(
                  padding: EdgeInsets.only(right: 3.w),
                  child: leadingNotification(
                    notificationTypeFromString(notification.notificationType),
                    notification.source == 'admin',
                    notification.title.contains('Entry') ? 'Entry' : 'Exit',
                  ),
                ),

                // ── Content ───────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: TextStyle(
                          fontSize: 12.5.rf,
                          fontWeight:
                              userHasViewed ? FontWeight.w500 : FontWeight.w700,
                          color: userHasViewed
                              ? AppColors.textSecondary
                              : AppColors.textPrimary,
                          height: 1.3,
                        ),
                      ),
                      SizedBox(height: 0.3.h),
                      Text(
                        notification.details,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.rf,
                          color: AppColors.textSecondary,
                          height: 1.4,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      SizedBox(height: 0.5.h),
                      Text(
                        notification.createdDate.getTimeInAmAndPm(),
                        style: TextStyle(
                          fontSize: 10.rf,
                          color: AppColors.textMuted,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Chevron ───────────────────────────────────
                Padding(
                  padding: EdgeInsets.only(top: 1.h),
                  child: Icon(Icons.chevron_right_rounded,
                      size: 4.5.w, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ),
      );

      if (i != notifications.length - 1) {
        children
            .add(FadingDivider(horizontalPadding: 3.w, verticalPadding: 0.1.h));
      }
    }

    return children;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.notifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 14.w,
              height: 14.w,
              decoration: BoxDecoration(
                color: const Color(0xFFF7F8FC),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(Icons.notifications_none_rounded,
                  size: 6.w, color: AppColors.textMuted),
            ),
            SizedBox(height: 1.5.h),
            Text('Nothing here yet',
                style: TextStyle(
                    fontSize: 12.rf,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    return ListView.builder(
      physics: widget.physics ?? const BouncingScrollPhysics(),
      shrinkWrap: widget.shrinkWrap,
      padding: EdgeInsets.only(top: 0.5.h, bottom: 3.h),
      itemCount: widget.notifications.sortList().length,
      itemBuilder: (context, index) {
        final date = widget.notifications.sortList()[index].keys.first;
        final notificationsForDate =
            widget.notifications.sortList()[index][date]!;
        final bool isExpanded = _expandedDates.contains(date);
        final bool hasMore = notificationsForDate.length > 4;
        final notificationsToShow = isExpanded
            ? notificationsForDate
            : hasMore
                ? notificationsForDate.sublist(0, 4)
                : notificationsForDate;

        return Padding(
          padding: EdgeInsets.symmetric( vertical: 0.5.h),
          child: Column(
            children: [
              SectionLabel(
                title: date,
              ),
              Container(
                margin: EdgeInsets.only(bottom: 1.2.h, top: 0.5.h),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                padding:
                    EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 0.8.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasMore)
                      Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          onTap: () => _toggleDateExpansion(date),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 2.5.w, vertical: 0.5.h),
                            margin: EdgeInsets.only(bottom: 0.3.h),
                            decoration: BoxDecoration(
                              color: AppColors.teal.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isExpanded ? 'See less' : 'See more',
                                  style: TextStyle(
                                    fontSize: 9.5.rf,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.teal,
                                  ),
                                ),
                                SizedBox(width: 0.8.w),
                                Icon(
                                  isExpanded
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  color: AppColors.teal,
                                  size: 13,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    // ── Notification items ────────────────────────
                    ..._buildNotificationItems(notificationsToShow),

                    // ── Overflow count ────────────────────────────
                    if (!isExpanded && hasMore)
                      Padding(
                        padding: EdgeInsets.only(top: 0.8.h),
                        child: Center(
                          child: GestureDetector(
                            onTap: () => _toggleDateExpansion(date),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 3.w, vertical: 0.7.h),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF4F7FB),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '+${notificationsForDate.length - 4} more',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMuted,
                                  fontSize: 10.rf,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
