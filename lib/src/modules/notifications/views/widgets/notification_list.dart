// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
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

class _DS {
  static const bgBase        = Color(0xFFF7F8FC);
  static const surface       = Colors.white;
  static const navy          = Color(0xFF0D1B2A);
  static const teal          = Color(0xFF2FB9B1);
  static const textPrimary   = Color(0xFF0D1B2A);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted     = Color(0xFFADB8C7);
  static const border        = Color(0xFFE8EDF4);

  static List<BoxShadow> cardShadow = [
    BoxShadow(color: const Color(0xFF0D1B2A).withOpacity(0.06), blurRadius: 16, offset: const Offset(0, 4)),
    BoxShadow(color: const Color(0xFF0D1B2A).withOpacity(0.02), blurRadius: 4,  offset: const Offset(0, 1)),
  ];
}

// ── Widget ─────────────────────────────────────────────────────────────────────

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
              );
            }
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => NotificationDetails(model: notification),
              ),
            );
          },
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 0.8.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Unread dot ────────────────────────────────
                Padding(
                  padding: EdgeInsets.only(right: 2.w, top: 1.4.h),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 7, width: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: userHasViewed ? Colors.transparent : _DS.teal,
                    ),
                  ),
                ),

                // ── Type icon ─────────────────────────────────
                Padding(
                  padding: EdgeInsets.only(right: 3.w),
                  child: leadingNotification(
                    notificationTypeFromString(notification.notificationType),
                    notification.source == 'admin',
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
                          fontWeight: userHasViewed ? FontWeight.w500 : FontWeight.w700,
                          color: userHasViewed ? _DS.textSecondary : _DS.textPrimary,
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
                          color: _DS.textMuted,
                          height: 1.4,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      SizedBox(height: 0.5.h),
                      Text(
                        notification.createdDate.getTimeInAmAndPm(),
                        style: TextStyle(
                          fontSize: 10.rf,
                          color: _DS.textMuted,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Chevron ───────────────────────────────────
                Padding(
                  padding: EdgeInsets.only(top: 1.h),
                  child: Icon(Icons.chevron_right_rounded, size: 4.5.w, color: _DS.textMuted),
                ),
              ],
            ),
          ),
        ),
      );

      if (i != notifications.length - 1) {
        children.add(FadingDivider(horizontalPadding: 3.w, verticalPadding: 0.4.h));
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
              width: 14.w, height: 14.w,
              decoration: BoxDecoration(
                color: const Color(0xFFF7F8FC),
                shape: BoxShape.circle,
                border: Border.all(color: _DS.border),
              ),
              child: Icon(Icons.notifications_none_rounded, size: 6.w, color: _DS.textMuted),
            ),
            SizedBox(height: 1.5.h),
            Text('Nothing here yet', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600, color: _DS.textSecondary)),
          ],
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(top: 0.5.h, bottom: 3.h),
      itemCount: widget.notifications.sortList().length,
      itemBuilder: (context, index) {
        final date                = widget.notifications.sortList()[index].keys.first;
        final notificationsForDate = widget.notifications.sortList()[index][date]!;
        final bool isExpanded     = _expandedDates.contains(date);
        final bool hasMore        = notificationsForDate.length > 4;
        final notificationsToShow = isExpanded
            ? notificationsForDate
            : hasMore ? notificationsForDate.sublist(0, 4) : notificationsForDate;

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 5.w),
          child: Container(
            margin: EdgeInsets.only(bottom: 1.8.h, top: 0.5.h),
            decoration: BoxDecoration(
              color: _DS.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _DS.border),
              boxShadow: _DS.cardShadow,
            ),
            padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.2.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Date header ──────────────────────────────
                Padding(
                  padding: EdgeInsets.only(left: 1.w, bottom: 1.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(width: 3, height: 13, decoration: BoxDecoration(color: _DS.teal, borderRadius: BorderRadius.circular(2))),
                          SizedBox(width: 2.w),
                          Text(
                            date,
                            style: TextStyle(
                              fontSize: 10.5.rf,
                              fontWeight: FontWeight.w700,
                              color: _DS.textSecondary,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                      if (hasMore)
                        GestureDetector(
                          onTap: () => _toggleDateExpansion(date),
                          child: Text(
                            isExpanded ? 'See less' : 'See more',
                            style: TextStyle(
                              fontSize: 10.5.rf,
                              fontWeight: FontWeight.w600,
                              color: _DS.teal,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // ── Notification items ────────────────────────
                ..._buildNotificationItems(notificationsToShow),

                // ── Overflow count ────────────────────────────
                if (!isExpanded && hasMore)
                  Padding(
                    padding: EdgeInsets.only(top: 1.h),
                    child: Center(
                      child: Text(
                        '+ ${notificationsForDate.length - 4} more',
                        style: TextStyle(
                          fontSize: 11.rf,
                          fontWeight: FontWeight.w600,
                          color: _DS.teal,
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