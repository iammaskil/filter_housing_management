import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/widgets/notification_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:sizer/sizer.dart';

import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_tile_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/screen_note.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';

import '../../../common/assets.dart';
import '../../../common/colors.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class NotificationScreen extends ConsumerStatefulWidget {
  final bool? goToNotice;

  const NotificationScreen({
    this.goToNotice,
    super.key,
  });

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    _tabController = TabController(length: 6, vsync: this);
    if (widget.goToNotice != null) {
      _tabController.animateTo(1, duration: Duration.zero);
    }
    _tabController.addListener(() => setState(() {}));
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final notificationProvider = ref.read(notificationControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar:
          CustomAppBar(title: 'NOTIFICATIONS', subtitle: 'Alerts & Messages'),
      body: StreamBuilder<List<NotificationModel>>(
        stream: notificationProvider.notificationListStreamForUser,
        builder: (BuildContext context, AsyncSnapshot<List<NotificationModel>> snapshot) {
          if (snapshot.hasData) {
            final notifications = _filterNotifications(snapshot.data!, ref);

            if (notifications.isEmpty) {
              return _buildEmptyState();
            }

            return Column(
              children: [
                // ── Info banner ──────────────────────────────
                Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
                  child: const ScreenNote(
                    text:
                        'View and manage all your estate alerts and messages here.',
                  ),
                ),
                // ── Action Row ──────────────────────────────
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5.w).copyWith(bottom: 1.5.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      InkWell(
                        onTap: () {
                          notificationProvider.markAllAsRead(notifications);
                        },
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                          child: Text(
                            'Mark all as read',
                            style: TextStyle(
                              fontSize: 11.rf,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // ── Tab bar ──────────────────────────────────
                Padding(
                  padding:
                      EdgeInsets.only(left: 5.w, right: 5.w, bottom: 1.5.h),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.border.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: SizedBox(
                      height: 4.5.h,
                      child: TabBar(
                        controller: _tabController,
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        indicator: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          color: AppColors.surface,
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        dividerColor: Colors.transparent,
                        padding: EdgeInsets.zero,
                        labelPadding: EdgeInsets.symmetric(horizontal: 4.w),
                        labelColor: AppColors.textPrimary,
                        unselectedLabelColor: AppColors.textMuted,
                        labelStyle: TextStyle(
                            fontSize: 11.rf, fontWeight: FontWeight.w700),
                        unselectedLabelStyle: TextStyle(
                            fontSize: 11.rf, fontWeight: FontWeight.w500),
                        tabs: const [
                          Tab(text: 'All'),
                          Tab(text: 'Notice'),
                          Tab(text: 'Invites'),
                          Tab(text: 'Complaint'),
                          Tab(text: 'Self Access'),
                          Tab(text: 'Dependents'),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── Tab views ─────────────────────────────────
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      NotificationList(notifications: notifications),
                      NotificationList(
                        notifications: notifications
                            .where((e) =>
                                e.notificationType ==
                                NotificationType.notice.name)
                            .toList(),
                      ),
                      NotificationList(
                        notifications: notifications
                            .where((e) =>
                                e.notificationType ==
                                NotificationType.invitation.name)
                            .toList(),
                      ),
                      NotificationList(
                        notifications: notifications
                            .where((e) =>
                                e.notificationType ==
                                NotificationType.complaint.name)
                            .toList(),
                      ),
                      NotificationList(
                        notifications: notifications
                            .where((e) =>
                                e.notificationType ==
                                    NotificationType.access.name &&
                                !e.title.toLowerCase().contains('dependent'))
                            .toList(),
                      ),
                      NotificationList(
                        notifications: notifications
                            .where((e) =>
                                e.notificationType ==
                                    NotificationType.access.name &&
                                e.title.toLowerCase().contains('dependent'))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ],
            );
          } else if (snapshot.hasError) {
            return Center(
              child: Text('ERROR ${snapshot.error}',
                  style:
                      TextStyle(color: Colors.red.shade700, fontSize: 12.rf)),
            );
          } else {
            return AppShimmer(child: AppShimmer.notificationList());
          }
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 18.w,
            height: 18.w,
            decoration: BoxDecoration(
                color: AppColors.bgBase,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border)),
            child: Icon(Icons.notifications_none_rounded,
                size: 8.w, color: AppColors.textMuted),
          ),
          SizedBox(height: 2.h),
          Text('No Notifications',
              style: TextStyle(
                  fontSize: 13.rf,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          SizedBox(height: 0.8.h),
          Text('You\'re all caught up!',
              style:
                  TextStyle(fontSize: 10.rf, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  /// Filtering logic for NotificationModel items
  List<NotificationModel> _filterNotifications(
    List<NotificationModel> data,
    WidgetRef ref,
  ) {
    List<NotificationModel> notifications = [];
    final currentUid = ref.read(userProvider).user.value!.uid;
    final currentEstateId = ref.read(userProvider).user.value!.estateId;
    final userStreet = ref.read(userProvider).user.value!.blockOrStreetName;

    for (var item in data) {
      if (item.notificationType == NotificationType.notice.name) {
        final isAdminNotice = item.source == 'admin' || item.estateId.isEmpty;
        if (isAdminNotice) {
          if (item.general) {
            notifications.add(item);
          } else if (item.estateIds != null &&
              item.estateIds!.contains(currentEstateId)) {
            notifications.add(item);
          }
        } else {
          if (item.estateId == currentEstateId) {
            if (item.general) {
              notifications.add(item);
            } else if (item.targetStreets.isNotEmpty) {
              if (userStreet != null &&
                  item.targetStreets.contains(userStreet)) {
                notifications.add(item);
              }
            } else if (item.targetUid.contains(currentUid)) {
              notifications.add(item);
            }
          }
        }
      } else if (item.notificationType == NotificationType.feature.name) {
        if (item.estateId == currentEstateId) notifications.add(item);
      } else {
        final isForUser = item.targetUid.contains(currentUid);
        final isGeneral = item.general == true;
        final isForEstate = item.estateId == currentEstateId;
        final isForAll = item.notificationTarget == NotificationTarget.all.name;
        final isForResidents =
            item.notificationTarget == NotificationTarget.resident.name &&
                isForEstate;
        if ((isForUser || isGeneral) && (isForAll || isForResidents)) {
          notifications.add(item);
        }
      }
    }

    notifications.sort((a, b) {
      final aDate = a.updatedAt ?? a.createdDate;
      final bDate = b.updatedAt ?? b.createdDate;
      return bDate.compareTo(aDate);
    });

    return notifications;
  }
}

// ── Helpers (unchanged logic) ──────────────────────────────────────────────────

NotificationType notificationTypeFromString(String type) {
  return NotificationType.values.firstWhere(
    (e) => e.name == type,
    orElse: () => NotificationType.invitation,
  );
}

Widget leadingNotification(
    NotificationType notificationType, bool isAdmin, String direction) {
  switch (notificationType) {
    case NotificationType.notice:
      return isAdmin
          ? Image.asset(
              AppAssets.adminNotificationBell,
              fit: BoxFit.cover,
              scale: 2,
            )
          : _LeadingBubble(
              bgColor: const Color(0xFFE4FFFC),
              borderColor: AppColors.primary,
              child: SvgPicture.asset(AppAssets.notification,
                  color: AppColors.primary),
            );

    case NotificationType.invitation:
      return _LeadingBubble(
        bgColor: const Color(0xFFF4F4FF),
        borderColor: AppColors.purple,
        child: SvgPicture.asset(AppAssets.addEstate, color: AppColors.purple),
      );

    case NotificationType.meeting:
      return _LeadingBubble(
        bgColor: const Color(0xFFFDE3E3),
        borderColor: AppColors.error,
        child: SvgPicture.asset(AppAssets.residents, color: AppColors.error),
      );

    case NotificationType.poll:
      return _LeadingBubble(
        bgColor: const Color(0xFFF4F8FF),
        borderColor: Colors.blue.shade600,
        padding: 7,
        child: SvgPicture.asset(AppAssets.poll, color: Colors.blue.shade600),
      );

    case NotificationType.complaint:
      return _LeadingBubble(
        bgColor: const Color(0xFFFAFFF4),
        borderColor: const Color(0xFF34D719),
        child: SvgPicture.asset(AppAssets.complaints,
            color: const Color(0xFF34D719)),
      );

    case NotificationType.admin:
      return _LeadingBubble(
        bgColor: const Color(0xFFE4FFFC),
        borderColor: AppColors.greyLight,
        padding: 0,
        child: Image.asset(AppAssets.adminNotificationBell, fit: BoxFit.cover),
      );

    case NotificationType.feature:
      return _LeadingBubble(
        bgColor: Colors.brown.shade50,
        borderColor: Colors.brown,
        child:
            const Icon(Icons.settings_rounded, color: Colors.brown, size: 20),
      );
    case NotificationType.access:
      return _LeadingBubble(
        bgColor:
            direction == 'Entry' ? Colors.green.shade50 : Colors.red.shade50,
        borderColor: direction == 'Entry' ? Colors.green : Colors.red,
        child: SvgPicture.asset(AppAssets.feet, 
            colorFilter: direction == 'Entry'
                ? ColorFilter.mode(Colors.green, BlendMode.srcIn)
                : ColorFilter.mode(Colors.red, BlendMode.srcIn)),
      );

    case NotificationType.paymentDue:
    case NotificationType.graceStarted:
    case NotificationType.restrictionApplied:
    case NotificationType.duesChanged:
    case NotificationType.newMandatoryBill:
      return _LeadingBubble(
        bgColor: Colors.orange.shade50,
        borderColor: Colors.orange,
        child:
            const Icon(Icons.payment_rounded, color: Colors.orange, size: 20),
      );
  }
}

/// Reusable leading icon bubble — replaces the repeated inline Container pattern.
class _LeadingBubble extends StatelessWidget {
  final Color bgColor;
  final Color borderColor;
  final Widget child;
  final double padding;

  const _LeadingBubble({
    required this.bgColor,
    required this.borderColor,
    required this.child,
    this.padding = 9,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      width: 40,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }
}
