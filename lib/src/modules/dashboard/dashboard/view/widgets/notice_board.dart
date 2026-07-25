/* import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';

class NoticeBoard extends ConsumerStatefulWidget {
  final Stream<List<NotificationModel>> notificationStream;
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
    final userValue = ref.read(userProvider).user.value;
    final currentUserId = userValue?.uid ?? '';
    final userEstateId = userValue?.estateId ?? '';
    final userStreet = userValue?.blockOrStreetName;

    return StreamBuilder<List<NotificationModel>>(
      stream: widget.notificationStream,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          var notifications = snapshot.data!.where((item) {
            if (item.notificationType != NotificationType.notice.name) {
              return false;
            }

            final isAdminNotice =
                item.source == 'admin' || item.estateId.isEmpty;
            if (isAdminNotice) {
              if (item.general && item.isShownToResident == true) return true;
              if (item.estateIds != null &&
                  item.estateIds!.contains(userEstateId) &&
                  item.isShownToResident == true) {
                return true;
              }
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
                // Header with Notices
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const SectionLabel(title: 'Notice Board'),
                    GestureDetector(
                      onTap: () => context.push(AppRoutes.notifiaction),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 3.w, vertical: 0.7.h),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.primary,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View all',
                              style: TextStyle(
                                fontSize: (10).rf,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            SizedBox(width: 1.w),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: AppColors.primary,
                              size: 9,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                1.8.sH(),
                // Card carousel
                SizedBox(
                  height: 15.5.h,
                  width: double.infinity,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: notification.length,
                    itemBuilder: (context, index) {
                      final noticeItem = notification[index];
                      final isPinned =
                          noticeItem.pinnedBy.contains(currentUserId);
                      final isExpired = _isNoticeExpired(noticeItem);
                      final isFromAdmin = noticeItem.source == 'admin';
                      final isActive = _currentPage == index;
                      final hasUnread =
                          !noticeItem.usersViewed.contains(currentUserId);

                      return AnimatedScale(
                        scale: isActive ? 1.0 : 0.96,
                        duration: const Duration(milliseconds: 300),
                        child: AnimatedOpacity(
                          opacity: isActive ? 1.0 : 0.55,
                          duration: const Duration(milliseconds: 300),
                          child: GestureDetector(
                            onTap: () {
                              if (hasUnread) {
                                notificationNotifier.addToUserViewedList(
                                  notificationId: noticeItem.id,
                                );
                              }
                              _showNoticeDialog(
                                  context,
                                  noticeItem,
                                  isFromAdmin,
                                  isPinned,
                                  notificationNotifier,
                                  pinnedNotices.length);
                            },
                            child: Container(
                              padding: EdgeInsets.all(3.8.w),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isPinned
                                      ? AppColors.primary
                                      : AppColors.border,
                                  width: isPinned ? 1.4 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Top Row - Badges
                                  Row(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.all(1.6.w),
                                        decoration: BoxDecoration(
                                          color: isFromAdmin
                                              ? const Color(0xFFD97706)
                                                  .withValues(alpha: 0.10)
                                              : AppColors.primary
                                                  .withValues(alpha: 0.10),
                                          borderRadius:
                                              BorderRadius.circular(9),
                                        ),
                                        child: isFromAdmin
                                            ? Image.asset(
                                                AppAssets.adminNotificationBell,
                                                width: 2.2.h,
                                                height: 2.2.h,
                                              )
                                            : SvgPicture.asset(
                                                AppAssets.notificationSolid),
                                      ),
                                      SizedBox(width: 2.w),
                                      if (noticeItem.updatedAt != null) ...[
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 1.8.w,
                                              vertical: 0.35.h),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF0D9B8A)
                                                .withOpacity(0.12),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                              color: const Color(0xFF0D9B8A)
                                                  .withOpacity(0.25),
                                            ),
                                          ),
                                          child: Text(
                                            'UPDATED',
                                            style: TextStyle(
                                              fontSize: (8).rf,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF0D9B8A),
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (noticeItem.updatedAt == null &&
                                          isFromAdmin) ...[
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 1.8.w,
                                              vertical: 0.35.h),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF663A2A)
                                                .withOpacity(0.10),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                              color: const Color(0xFF663A2A)
                                                  .withOpacity(0.22),
                                            ),
                                          ),
                                          child: Text(
                                            'Filter App',
                                            style: TextStyle(
                                              fontSize: (8).rf,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF663A2A),
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (noticeItem.updatedAt == null &&
                                          !isFromAdmin) ...[
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 1.8.w,
                                              vertical: 0.35.h),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF0D9B8A)
                                                .withOpacity(0.12),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                              color: const Color(0xFF0D9B8A)
                                                  .withOpacity(0.25),
                                            ),
                                          ),
                                          child: Text(
                                            ref
                                                    .read(estateProvider)
                                                    .estate
                                                    .value
                                                    ?.name ??
                                                'Estate',
                                            style: TextStyle(
                                              fontSize: (8).rf,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF0D9B8A),
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (isPinned) ...[
                                        SizedBox(width: 1.5.w),
                                        Icon(
                                          Icons.push_pin_rounded,
                                          size: 13,
                                          color: isFromAdmin
                                              ? const Color(0xFFD97706)
                                              : AppColors.primary,
                                        ),
                                      ],
                                      const Spacer(),
                                      if (hasUnread)
                                        Container(
                                          width: 6,
                                          height: 6,
                                          margin:
                                              const EdgeInsets.only(right: 5),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFD97706),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      if (noticeItem.expiresAt != null)
                                        Text(
                                          _formatTimeRemaining(
                                              noticeItem.expiresAt!),
                                          style: TextStyle(
                                            fontSize: (9).rf,
                                            fontWeight: FontWeight.w600,
                                            color: isExpired
                                                ? const Color(0xFFEF4444)
                                                : const Color(0xFF8A9BB0),
                                          ),
                                        ),
                                    ],
                                  ),
                                  SizedBox(height: 1.h),
                                  // Title
                                  Text(
                                    noticeItem.title,
                                    style: TextStyle(
                                      fontSize: (12.5).rf,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF1A2B3C),
                                      height: 1.3,
                                      letterSpacing: -0.2,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  SizedBox(height: 0.4.h),
                                  // Description
                                  Expanded(
                                    child: Text(
                                      noticeItem.details,
                                      style: TextStyle(
                                        fontSize: (10.5).rf,
                                        height: 1.4,
                                        color: const Color(0xFF8A9BB0),
                                        fontWeight: FontWeight.w500,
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
                // Page indicators
                if (notification.length > 1) ...[
                  1.3.sH(),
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
                                showInfoSnack(
                                  context: context,
                                  message: 'Maximum 4 pinned notices allowed',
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
*/
