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
    return '<1h';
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
              if (item.general) return true;
              if (item.estateIds != null &&
                  item.estateIds!.contains(userEstateId)) return true;
              return false;
            }

            if (item.estateId != userEstateId) return false;
            if (item.general) return true;

            if (item.targetStreets.isNotEmpty) {
              return userStreet != null &&
                  item.targetStreets.contains(userStreet);
            }

            return item.targetUid.contains(currentUserId);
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
                  height: 12.5.h,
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
                                          child: Image.network(
                                            ref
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
                                      if (notice.updatedAt == null) ...[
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
                                  SizedBox(height: 0.5.h),
                                  // Description
                                  Expanded(
                                    child: Text(
                                      notice.details,
                                      style: TextStyle(
                                        fontSize: 13,
                                        height: 1.4,
                                        color: Colors.black54,
                                        fontWeight: FontWeight.w400,
                                      ),
                                      maxLines: 3,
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

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    if (isFromAdmin)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isFromAdmin
                              ? Colors.deepOrange
                              : AppColors.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'ADMIN',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    if (isPinned) ...[
                      if (isFromAdmin) const SizedBox(width: 8),
                      Icon(Icons.push_pin,
                          size: 16,
                          color: isFromAdmin
                              ? Colors.deepOrange
                              : AppColors.primary),
                    ],
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Icon(Icons.close, size: 20, color: Colors.black38),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: Colors.grey[200]),
              // Content
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        notice.title,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                          height: 1.3,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Details
                      Text(
                        notice.details,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.6,
                          color: Colors.black54,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      if (notice.expiresAt != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color:
                                isExpired ? Colors.red[50] : Colors.orange[50],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isExpired
                                    ? Icons.error_outline
                                    : Icons.schedule,
                                size: 16,
                                color: isExpired
                                    ? Colors.red[600]
                                    : Colors.orange[600],
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isExpired
                                    ? 'Expired'
                                    : 'Expires in ${_formatTimeRemaining(notice.expiresAt!)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: isExpired
                                      ? Colors.red[600]
                                      : Colors.orange[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Divider(height: 1, color: Colors.grey[200]),
              // Footer Actions
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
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
                              const SnackBar(
                                  content: Text('Maximum 4 pinned notices')),
                            );
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            border:
                                Border.all(color: Colors.grey[300]!, width: 1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isPinned
                                    ? Icons.push_pin_outlined
                                    : Icons.push_pin,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isPinned ? 'Unpin' : 'Pin',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).pop();
                          context.push(AppRoutes.notifiaction, extra: true);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Text(
                                'View All',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(Icons.arrow_forward,
                                  size: 14, color: Colors.white),
                            ],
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
    );
  }
}
