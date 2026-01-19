import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';

class NoticeBoard extends ConsumerStatefulWidget {
  final Stream<List<DocumentSnapshot>> notificationStream;
  const NoticeBoard({super.key, required this.notificationStream});

  @override
  ConsumerState<NoticeBoard> createState() => _NoticeBoardState();
}

class _NoticeBoardState extends ConsumerState<NoticeBoard> {
  late PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
    _pageController.addListener(() {
      setState(() {
        _currentPage = _pageController.page?.round() ?? 0;
      });
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool _isNoticeExpired(NotificationModel notice) {
    if (notice.expiresAt == null) return false;
    return DateTime.now().isAfter(notice.expiresAt!);
  }

  String _formatTimeRemaining(DateTime expiresAt) {
    final now = DateTime.now();
    final difference = expiresAt.difference(now);

    if (difference.isNegative) return 'Expired';

    final days = difference.inDays;
    final hours = difference.inHours % 24;

    if (days > 0) return '${days}d';
    if (hours > 0) return '${hours}h';
    if (difference.inMinutes > 0) return '${difference.inMinutes}m';
    return 'Less than a minute';
  }

  @override
  Widget build(BuildContext context) {
    final notificationNotifier = ref.read(notificationControllerProvider);
    final currentUserId = ref.read(userProvider).user.value!.uid;
    final userEstateId = ref.read(userProvider).user.value!.estateId;
    final userStreet = ref.read(userProvider).user.value!.blockOrStreetName;

    return StreamBuilder(
      stream: widget.notificationStream,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          var notifications = snapshot.data!
              .map((e) =>
                  NotificationModel.fromMap(e.data() as Map<String, dynamic>))
              .where((item) {
            if (item.notificationType != NotificationType.notice.name)
              return false;

            final isAdminNotice =
                item.source == 'admin' || item.estateId.isEmpty;
            if (isAdminNotice) {
              if (item.general && item.isShownToResident == true) return true;
              if (item.estateIds != null &&
                  item.estateIds!.contains(userEstateId) &&
                  item.isShownToResident == true) return true;
              return false;
            }
            // Estate notices: must match user's estate
            if (item.estateId == userEstateId) {
              if (item.general && item.isShownToResident == true) return true;
              if (item.targetStreets.isNotEmpty) {
                return userStreet != null &&
                    item.targetStreets.contains(userStreet);
              }
              return item.targetUid.contains(currentUserId) &&
                  item.isShownToResident == true;
            }
            return false;
          }).toList();

          // Sort by updatedAt (if exists) or createdDate, newest first
          notifications.sort((a, b) {
            final aDate = a.updatedAt ?? a.createdDate;
            final bDate = b.updatedAt ?? b.createdDate;
            return bDate.compareTo(aDate);
          });

          final pinnedNotices = notifications
              .where((n) => n.pinnedBy.contains(currentUserId))
              .toList();
          final unpinnedNotices = notifications
              .where((n) => !n.pinnedBy.contains(currentUserId))
              .where((n) => !_isNoticeExpired(n))
              .toList();

          final notification = [...pinnedNotices, ...unpinnedNotices];

          return Visibility(
            visible: notification.isNotEmpty,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                2.5.sH(),
                // Minimal Header
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5.w),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Estate Notices 📣',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                          letterSpacing: -0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      GestureDetector(
                        onTap: () => context.push(AppRoutes.notifiaction),
                        child: Text(
                          'View all',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                1.8.sH(),
                // Clean Card Layout
                SizedBox(
                  height: 13.h,
                  width: 100.w,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: notification.length,
                    itemBuilder: (context, index) {
                      final notice = notification[index];
                      final isPinned = notice.pinnedBy.contains(currentUserId);
                      final isExpired = _isNoticeExpired(notice);
                      final isFromAdmin = notice.source == 'admin';
                      final isActive = _currentPage == index;
                      final hasUnread =
                          !notice.usersViewed.contains(currentUserId);

                      return AnimatedScale(
                        scale: isActive ? 1.0 : 0.94,
                        duration: const Duration(milliseconds: 300),
                        child: AnimatedOpacity(
                          opacity: isActive ? 1.0 : 0.4,
                          duration: const Duration(milliseconds: 300),
                          child: GestureDetector(
                            onTap: () {
                              if (hasUnread) {
                                notificationNotifier.addToUserViewedList(
                                    notificationId: notice.id);
                              }
                              _showNoticeDialog(
                                  context,
                                  notice,
                                  isFromAdmin,
                                  isPinned,
                                  notificationNotifier,
                                  pinnedNotices.length);
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isPinned
                                      ? Colors.blue.shade700
                                      : Colors.grey[200]!,
                                  width: isPinned ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Top Row - Minimal badges
                                  Row(
                                    children: [
                                      if (isFromAdmin)
                                        Image.asset(
                                          AppAssets.adminNotificationBell,
                                          width: 3.h,
                                          height: 3.h,
                                        ),
                                      if (!isFromAdmin)
                                        ClipOval(
                                          child: CachedNetworkImage(
                                            imageUrl: ref
                                                .read(estateProvider)
                                                .estate
                                                .value!
                                                .imageUrl,
                                            scale: 40,
                                          ),
                                        ),
                                      if (notice.updatedAt == null &&
                                          isFromAdmin) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: const Color.fromARGB(
                                                255, 102, 58, 42),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            'Filter App',
                                            style: TextStyle(
                                              fontSize: (8.5).rf,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (notice.updatedAt != null) ...[
                                        SizedBox(width: 1.w),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: Colors.teal,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            'UPDATED',
                                            style: TextStyle(
                                              fontSize: (8.5).rf,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (notice.updatedAt == null &&
                                          !isFromAdmin) ...[
                                        SizedBox(width: 1.w),
                                        Flexible(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 7, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: Colors.teal,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              ref
                                                  .read(estateProvider)
                                                  .estate
                                                  .value!
                                                  .name,
                                              style: TextStyle(
                                                fontSize: (8.5).rf,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.white,
                                                letterSpacing: 0.5,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (isPinned) ...[
                                        if (isFromAdmin ||
                                            notice.updatedAt != null)
                                          const SizedBox(width: 6),
                                        Icon(
                                          Icons.push_pin,
                                          size: 14,
                                          color: isFromAdmin
                                              ? Colors.deepOrange
                                              : Colors.black54,
                                        ),
                                      ],
                                      const Spacer(),
                                      if (hasUnread)
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: AppColors.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      if (notice.expiresAt != null) ...[
                                        if (hasUnread) const SizedBox(width: 8),
                                        Text(
                                          _formatTimeRemaining(
                                              notice.expiresAt!),
                                          style: TextStyle(
                                            fontSize: (11).rf,
                                            fontWeight: FontWeight.w500,
                                            color: isExpired
                                                ? Colors.red[400]
                                                : Colors.black38,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  SizedBox(height: 0.5.h),
                                  // Title
                                  Text(
                                    notice.title,
                                    style: TextStyle(
                                      fontSize: 14.rf,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                      height: 1.3,
                                      letterSpacing: -0.3,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  // SizedBox(height: 0.5.h),
                                  // Description
                                  Expanded(
                                    child: Text(
                                      notice.details,
                                      style: TextStyle(
                                        fontSize: 12.rf,
                                        height: 1.4,
                                        color: Colors.black54,
                                        fontWeight: FontWeight.w400,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // Minimal Page Indicators
                if (notification.length > 1) ...[
                  1.5.sH(),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        notification.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          width: _currentPage == index ? 16 : 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: _currentPage == index
                                ? AppColors.primary
                                : Colors.black12,
                            borderRadius: BorderRadius.circular(2.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        }
        return const SizedBox();
      },
    );
  }

  void _showNoticeDialog(
    BuildContext context,
    NotificationModel notice,
    bool isFromAdmin,
    bool isPinned,
    dynamic notificationNotifier,
    int pinnedCount,
  ) {
    final isExpired = _isNoticeExpired(notice);
    final estate = ref.read(estateProvider).estate.value;

    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(horizontal: 5.w),
        child: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) => Transform.scale(
            scale: 0.8 + (0.2 * value),
            child: Opacity(
              opacity: value,
              child: child,
            ),
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // V2 Header with Estate support
                Container(
                  padding: EdgeInsets.fromLTRB(4.w, 3.5.h, 3.w, 2.5.h),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withOpacity(0.05),
                        Colors.transparent,
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          // Modern sender icon - Admin or Estate
                          Container(
                            padding: EdgeInsets.all(2.5.w),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.primary.withOpacity(0.15),
                                  AppColors.primary.withOpacity(0.05),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.primary.withOpacity(0.2),
                                width: 1,
                              ),
                            ),
                            child: isFromAdmin
                                ? Image.asset(
                                    AppAssets.adminNotificationBell,
                                    width: 2.8.h,
                                    height: 2.8.h,
                                  )
                                : (estate != null
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: CachedNetworkImage(
                                          imageUrl: estate.imageUrl,
                                          width: 2.8.h,
                                          height: 2.8.h,
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                    : Icon(
                                        Icons.notifications_rounded,
                                        size: 2.8.h,
                                        color: AppColors.primary,
                                      )),
                          ),
                          SizedBox(width: 3.w),
                          // Sender name + metadata
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isFromAdmin
                                      ? 'Filter App'
                                      : (estate?.name ?? 'Estate'),
                                  style: TextStyle(
                                    fontSize: (15).rf,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                SizedBox(height: 0.3.h),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.verified_rounded,
                                      size: 13,
                                      color: AppColors.primary,
                                    ),
                                    SizedBox(width: 1.w),
                                    Text(
                                      isFromAdmin
                                          ? 'Official Notification'
                                          : 'Estate Notification',
                                      style: TextStyle(
                                        fontSize: (11).rf,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    if (notice.updatedAt != null) ...[
                                      SizedBox(width: 2.w),
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 1.5.w,
                                          vertical: 0.3.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.teal.withOpacity(0.15),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: Colors.teal.withOpacity(0.3),
                                            width: 1,
                                          ),
                                        ),
                                        child: Text(
                                          'UPDATED',
                                          style: TextStyle(
                                            fontSize: (9).rf,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.teal[700],
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          // Pin indicator
                          if (isPinned)
                            Container(
                              margin: EdgeInsets.only(right: 2.w),
                              padding: EdgeInsets.all(1.8.w),
                              decoration: BoxDecoration(
                                color: isFromAdmin
                                    ? Colors.deepOrange
                                    : AppColors.primary,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: (isFromAdmin
                                            ? Colors.deepOrange
                                            : AppColors.primary)
                                        .withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.push_pin_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          // Close button
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => Navigator.of(context).pop(),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: EdgeInsets.all(2.w),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Content Section
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(4.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notice.title,
                          style: TextStyle(
                            fontSize: (20).rf,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                            height: 1.3,
                            letterSpacing: -0.5,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          notice.details,
                          style: TextStyle(
                            fontSize: (14).rf,
                            height: 1.7,
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        if (notice.expiresAt != null) ...[
                          SizedBox(height: 2.5.h),
                          Row(
                            children: [
                              Spacer(),
                              Container(
                                padding: EdgeInsets.all(1.5.w),
                                decoration: BoxDecoration(
                                  color: isExpired
                                      ? Colors.red[100]
                                      : Colors.orange[100],
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isExpired
                                      ? Icons.error_outline_rounded
                                      : Icons.schedule_rounded,
                                  size: 18,
                                  color: isExpired
                                      ? Colors.red[700]
                                      : Colors.orange[700],
                                ),
                              ),
                              SizedBox(width: 2.5.w),
                              Expanded(
                                child: Text(
                                  isExpired
                                      ? 'This notice has expired'
                                      : 'Expires in ${_formatTimeRemaining(notice.expiresAt!)}',
                                  style: TextStyle(
                                    fontSize: (12).rf,
                                    fontWeight: FontWeight.w600,
                                    color: isExpired
                                        ? Colors.red[700]
                                        : Colors.orange[700],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // V2 Footer
                Container(
                  padding: EdgeInsets.all(4.w),
                  decoration: BoxDecoration(
                    color: Colors.grey[50]?.withOpacity(0.5),
                    border: Border(
                      top: BorderSide(
                        color: Colors.grey[200]!,
                        width: 1,
                      ),
                    ),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context).pop();
                              if (isPinned) {
                                notificationNotifier.togglePinNotice(
                                  notificationId: notice.id,
                                  isPinned: false,
                                );
                              } else if (pinnedCount < 4) {
                                notificationNotifier.togglePinNotice(
                                  notificationId: notice.id,
                                  isPinned: true,
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Row(
                                      children: [
                                        Icon(Icons.info_outline,
                                            color: Colors.white),
                                        SizedBox(width: 2.w),
                                        const Expanded(
                                          child: Text(
                                              'Maximum 4 pinned notices allowed'),
                                        ),
                                      ],
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    backgroundColor: Colors.black87,
                                  ),
                                );
                              }
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: EdgeInsets.symmetric(vertical: 2.h),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                    color: Colors.grey[300]!, width: 1.5),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    isPinned
                                        ? Icons.push_pin_outlined
                                        : Icons.push_pin_rounded,
                                    size: 17,
                                    color: AppColors.primary,
                                  ),
                                  SizedBox(width: 2.w),
                                  Text(
                                    isPinned ? 'Unpin' : 'Pin Notice',
                                    style: TextStyle(
                                      fontSize: (14).rf,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 3.w),
                      Expanded(
                        flex: 5,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context).pop();
                              context.push(AppRoutes.notifiaction, extra: true);
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: EdgeInsets.symmetric(vertical: 2.h),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withOpacity(0.4),
                                    blurRadius: 12,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.grid_view_rounded,
                                    size: 17,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 2.w),
                                  Text(
                                    'View All',
                                    style: TextStyle(
                                      fontSize: (14).rf,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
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
          ),
        ),
      ),
    );
  }
}
