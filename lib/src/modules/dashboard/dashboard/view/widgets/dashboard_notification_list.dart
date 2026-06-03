import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_details.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_screen.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';

// ── Widget ─────────────────────────────────────────────────────────────────────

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
    if (notificationListStream != null) {
      return StreamBuilder<List<NotificationModel>>(
        stream: notificationListStream,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox();
          final notifications = _sorted(
            snapshot.data!
                .where((item) =>
                    item.notificationType != NotificationType.feature.name)
                .toList(),
          );
          return _buildBody(context, notifications, ref);
        },
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: notificationStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        final currentUid      = ref.read(userProvider).user.value!.uid;
        final currentEstateId = ref.read(userProvider).user.value!.estateId;
        final userStreet      = ref.read(userProvider).user.value!.blockOrStreetName;

        final notifications = _sorted(
          snapshot.data!.docs
              .map((e) => NotificationModel.fromMap(e.data() as Map<String, dynamic>))
              .where((item) => _shouldShow(item, currentUid, currentEstateId, userStreet))
              .toList(),
        );

        return _buildBody(context, notifications, ref);
      },
    );
  }

  // ── Body ──────────────────────────────────────────────────────────────────

  Widget _buildBody(BuildContext context, List<NotificationModel> notifications, WidgetRef ref) {
    if (notifications.isEmpty) {
      return SizedBox(
        height: 10.h,
        child: Center(
          child: Text(
            'No notifications',
            style: TextStyle(fontSize: 11.5.rf, fontWeight: FontWeight.w500, color: AppColors.textMuted),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Section header ─────────────────────────────────────
        Padding(
          padding: EdgeInsets.only(bottom: 1.8.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(width: 3, height: 14, decoration: BoxDecoration(color: AppColors.teal, borderRadius: BorderRadius.circular(2))),
                  SizedBox(width: 2.w),
                  Text(
                    'Notifications',
                    style: TextStyle(fontSize: 13.5.rf, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.2),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => context.push(AppRoutes.notifiaction),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.5.h),
                  decoration: BoxDecoration(
                    color: AppColors.tealLight,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.teal.withOpacity(0.3)),
                  ),
                  child: Text(
                    'View all',
                    style: TextStyle(fontSize: 10.rf, fontWeight: FontWeight.w700, color: AppColors.teal),
                  ),
                ),
              ),
            ],
          ),
        ),

        // ── Notification card ─────────────────────────────────
        Column(
          children: _buildItems(notifications, context, ref),
        ),
      ],
    );
  }

  // ── Items ─────────────────────────────────────────────────────────────────

  List<Widget> _buildItems(List<NotificationModel> notifications, BuildContext context, WidgetRef ref) {
    final itemCount = notifications.length > 4 ? 4 : notifications.length;
    final List<Widget> children = [];

    for (int i = 0; i < itemCount; i++) {
      final notification = notifications[i];

      children.add(
        InkWell(
          onTap: () {
            final currentUid = ref.read(userProvider).user.value!.uid;
            if (!notification.usersViewed.contains(currentUid)) {
              ref.read(notificationControllerProvider).addToUserViewedList(
                notificationId: notification.id,
              );
            }
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => NotificationDetails(model: notification)),
            );
          },
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 1.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Type icon ──────────────────────────────────
                Padding(
                  padding: EdgeInsets.only(right: 3.w),
                  child: leadingNotification(
                    notificationTypeFromString(notification.notificationType),
                    notification.source == 'admin',
                    notification.title.contains('Entry')
                        ? 'Entry'
                        : 'Exit',
                  ),
                ),

                // ── Content ────────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              style: TextStyle(fontSize: 12.5.rf, fontWeight: FontWeight.w700, color: AppColors.textPrimary, height: 1.25),
                            ),
                          ),
                          SizedBox(width: 2.w),
                          Text(
                            _formatDate(notification.createdDate),
                            style: TextStyle(fontSize: 9.5.rf, fontWeight: FontWeight.w500, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                      SizedBox(height: 0.4.h),
                      Text(
                        notification.details,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.rf, fontWeight: FontWeight.w400, color: AppColors.textSecondary, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      if (i != itemCount - 1) {
        children.add(FadingDivider(horizontalPadding: 0, verticalPadding: 0.2.h));
      }
    }

    return children;
  }

  // ── Filtering (logic unchanged) ───────────────────────────────────────────

  bool _shouldShow(
    NotificationModel item,
    String currentUid,
    String currentEstateId,
    String? userStreet,
  ) {
    if (item.notificationType == NotificationType.feature.name) return false;

    if (item.notificationType == NotificationType.notice.name) {
      final isAdminNotice = item.source == 'admin' || item.estateId.isEmpty;
      if (isAdminNotice) {
        if (item.general && item.isShownToResident == true) return true;
        if (item.estateIds != null && item.estateIds!.contains(currentEstateId) && item.isShownToResident == true) return true;
        return false;
      }
      if (item.estateId == currentEstateId) {
        if (item.general && item.isShownToResident == true) return true;
        if (item.targetStreets.isNotEmpty) return userStreet != null && item.targetStreets.contains(userStreet);
        return item.targetUid.contains(currentUid) && item.isShownToResident == true;
      }
      return false;
    }

    final isForUser      = item.targetUid.contains(currentUid) && item.isShownToResident == true;
    final isGeneral      = item.general == true;
    final isForEstate    = item.estateId == currentEstateId;
    final isForAll       = item.notificationTarget == NotificationTarget.all.name;
    final isForResidents = item.notificationTarget == NotificationTarget.resident.name && isForEstate;
    return (isForUser || isGeneral) && (isForAll || isForResidents);
  }

  List<NotificationModel> _sorted(List<NotificationModel> list) {
    final copy = List<NotificationModel>.from(list);
    copy.sort((a, b) {
      final aDate = a.updatedAt ?? a.createdDate;
      final bDate = b.updatedAt ?? b.createdDate;
      return bDate.compareTo(aDate);
    });
    return copy;
  }

  // ── Date helper (unchanged) ───────────────────────────────────────────────

  String _formatDate(DateTime dateString) {
    try {
      final date       = dateString.toLocal();
      final now        = DateTime.now();
      final difference = now.difference(date);
      if (difference.inMinutes < 60)  return '${difference.inMinutes}m ago';
      if (difference.inHours < 24)    return '${difference.inHours}h ago';
      if (difference.inDays == 1)     return 'Yesterday';
      if (difference.inDays < 7)      return '${difference.inDays}d ago';
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString.toString();
    }
  }
}