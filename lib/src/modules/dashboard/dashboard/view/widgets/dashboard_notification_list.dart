import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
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
import 'package:flutter_svg/flutter_svg.dart';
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
                    item.notificationType != NotificationType.feature.name &&
                    item.notificationType != NotificationType.notice.name)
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
        final user = ref.read(userProvider).user.value;
        final currentUid = user?.uid ?? '';
        final currentEstateId = user?.estateId ?? '';
        final userStreet = user?.blockOrStreetName;
        final authCreatedAt =
            FirebaseAuth.instance.currentUser?.metadata.creationTime;
        final userCreatedAt =
            user?.createdAt ?? authCreatedAt;

        final notifications = _sorted(
          snapshot.data!.docs
              .map((e) =>
                  NotificationModel.fromMap(e.data() as Map<String, dynamic>))
              .where((item) =>
                  _shouldShow(item, currentUid, currentEstateId, userStreet, userCreatedAt))
              .toList(),
        );

        return _buildBody(context, notifications, ref);
      },
    );
  }

  // ── Body ──────────────────────────────────────────────────────────────────

  Widget _buildBody(BuildContext context, List<NotificationModel> notifications,
      WidgetRef ref) {
    if (notifications.isEmpty) {
      return _EmptyNotifications();
    }

    final itemCount = notifications.length > 4 ? 4 : notifications.length;
    final currentUid = ref.read(userProvider).user.value!.uid;
    final notificationController = ref.read(notificationControllerProvider);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE8EDF4)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card header
            Padding(
              padding: EdgeInsets.fromLTRB(4.w, 2.h, 3.w, 1.6.h),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(2.w),
                    decoration: BoxDecoration(
                      color: AppColors.teal.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.notifications_rounded,
                      color: AppColors.teal,
                      size: 15.sp,
                    ),
                  ),
                  SizedBox(width: 2.5.w),
                  Text(
                    'Recent Notifications',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1A2B3C),
                      letterSpacing: 0.1,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => context.push(AppRoutes.notifiaction),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 3.w, vertical: 0.7.h),
                      decoration: BoxDecoration(
                        color: AppColors.teal.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.teal.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'View all',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.teal,
                            ),
                          ),
                          SizedBox(width: 1.w),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: AppColors.teal,
                            size: 12.sp,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Divider
            Container(height: 1, color: const Color(0xFFF0F4F8)),

            // Notification items
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: itemCount,
              separatorBuilder: (_, __) =>
                  Container(height: 1, color: const Color(0xFFF0F4F8)),
              itemBuilder: (context, i) {
                final notification = notifications[i];
                final bool userHasViewed =
                    notification.usersViewed.contains(currentUid);

                return _NotificationTile(
                  notification: notification,
                  userHasViewed: userHasViewed,
                  onTap: () {
                    if (!userHasViewed) {
                      notificationController.addToUserViewedList(
                        notificationId: notification.id,
                      );
                    }
                    navigateToNotificationTarget(context, ref, notification);
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ── Filtering (logic unchanged) ───────────────────────────────────────────

  bool _shouldShow(
    NotificationModel item,
    String currentUid,
    String currentEstateId,
    String? userStreet,
    DateTime? userCreatedAt,
  ) {
    // ── Filter out notifications created BEFORE user's account creation / join date ──
    final effectiveCreatedAt = userCreatedAt ??
        FirebaseAuth.instance.currentUser?.metadata.creationTime;
    if (effectiveCreatedAt != null) {
      final cutoffDate =
          effectiveCreatedAt.subtract(const Duration(minutes: 5));
      final notifDate = item.updatedAt ?? item.createdDate;
      if (notifDate.isBefore(cutoffDate)) return false;
    }

    if (item.notificationType == NotificationType.feature.name) return false;

    if (item.notificationType == NotificationType.notice.name) {
      return false;
    }

    final isForUser =
        item.targetUid.contains(currentUid) && item.isShownToResident == true;
    final isGeneral = item.general == true;
    final isForEstate = item.estateId == currentEstateId;
    final isForAll = item.notificationTarget == NotificationTarget.all.name;
    final isForResidents =
        item.notificationTarget == NotificationTarget.resident.name &&
            isForEstate;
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
}

// ── Single notification tile ──────────────────────────────────────────────────

class _NotificationTile extends StatelessWidget {
  final NotificationModel notification;
  final bool userHasViewed;
  final VoidCallback onTap;

  const _NotificationTile({
    required this.notification,
    required this.userHasViewed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // final typeColor = _typeColor(notification.notificationType);
    final typeIcon = _typeIcon(notification.notificationType);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: userHasViewed
            ? Colors.transparent
            : const Color(0xFF0D9B8A).withOpacity(0.03),
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.6.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon badge
            Container(
              padding: EdgeInsets.all(2.2.w),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: typeIcon,
            ),

            SizedBox(width: 3.w),

            // Text content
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
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: userHasViewed
                                ? FontWeight.w600
                                : FontWeight.w800,
                            color: const Color(0xFF1A2B3C),
                            height: 1.3,
                          ),
                        ),
                      ),
                      SizedBox(width: 2.w),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _formatDate(notification.createdDate),
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF8A9BB0),
                            ),
                          ),
                          if (!userHasViewed) ...[
                            SizedBox(height: 0.4.h),
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: AppColors.teal,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),

                  SizedBox(height: 0.4.h),

                  Text(
                    notification.details,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF8A9BB0),
                      height: 1.4,
                    ),
                  ),

                  SizedBox(height: 0.8.h),

                  // // Type chip
                  // Container(
                  //   padding:
                  //       EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.3.h),
                  //   decoration: BoxDecoration(
                  //     color: typeColor.withOpacity(0.08),
                  //     borderRadius: BorderRadius.circular(20),
                  //   ),
                  //   child: Text(
                  //     _typeLabel(notification.notificationType),
                  //     style: TextStyle(
                  //       fontSize: 13.sp,
                  //       fontWeight: FontWeight.w700,
                  //       color: typeColor,
                  //     ),
                  //   ),
                  // ),
                ],
              ),
            ),

            SizedBox(width: 2.w),

            Icon(
              Icons.chevron_right_rounded,
              color: const Color(0xFFD0D9E4),
              size: 14.sp,
            ),
          ],
        ),
      ),
    );
  }

  Widget _typeIcon(String type) {
    final t = notificationTypeFromString(type);
    final color = AppColors.primary;
    final double iconSize = 18.sp;
    switch (t) {
      case NotificationType.poll:
        return SvgPicture.asset(
          AppAssets.poll,
          width: iconSize,
          height: iconSize,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        );
      case NotificationType.notice:
        return SvgPicture.asset(
          AppAssets.notification,
          width: iconSize,
          height: iconSize,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        );
      case NotificationType.complaint:
        return SvgPicture.asset(
          AppAssets.complaints,
          width: iconSize,
          height: iconSize,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        );
      case NotificationType.invitation:
        return SvgPicture.asset(
          AppAssets.invitations,
          width: iconSize,
          height: iconSize,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        );
      case NotificationType.meeting:
        return SvgPicture.asset(
          AppAssets.meetingBnb,
          width: iconSize,
          height: iconSize,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        );
      case NotificationType.accessCard:
        return SvgPicture.asset(
          AppAssets.accessCard,
          width: iconSize,
          height: iconSize,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        );
      case NotificationType.patrol:
        return SvgPicture.asset(
          AppAssets.patrol,
          width: iconSize,
          height: iconSize,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        );
      default:
        return Icon(Icons.notifications_rounded, color: color, size: iconSize);
    }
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

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyNotifications extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE8EDF4)),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(4.w),
              decoration: BoxDecoration(
                color: AppColors.teal.withOpacity(0.07),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_none_rounded,
                color: AppColors.teal.withOpacity(0.4),
                size: 22.sp,
              ),
            ),
            SizedBox(height: 1.5.h),
            Text(
              'All caught up',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1A2B3C),
              ),
            ),
            SizedBox(height: 0.5.h),
            Text(
              'No new notifications right now',
              style: TextStyle(
                fontSize: 10.sp,
                color: const Color(0xFF8A9BB0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
