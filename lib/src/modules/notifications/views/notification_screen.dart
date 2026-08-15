import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/widgets/notification_list.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_details.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';

import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_tile_widget.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';

import '../../../common/assets.dart';
import '../../../common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_date_picker_header.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as Utils;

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
  DateTime? _selectedDate;
  int _limit = 20;
  bool _isMoreLoading = false;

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
        builder: (BuildContext context,
            AsyncSnapshot<List<NotificationModel>> snapshot) {
          if (snapshot.hasData) {
            var notifications = _filterNotifications(snapshot.data!, ref);

            if (_selectedDate != null) {
              notifications = notifications.where((n) {
                final d = n.updatedAt ?? n.createdDate;
                return Utils.isSameDay(d, _selectedDate!);
              }).toList();
            }

            if (notifications.isEmpty && _selectedDate == null) {
              return _buildEmptyState();
            }

            Widget buildPaginatedList(List<NotificationModel> list) {
              final hasMore = list.length > _limit;
              final paginated = list.take(_limit).toList();

              return AppPaginatedListView<NotificationModel>(
                items: paginated,
                customItemCount: 1,
                isLoading: false,
                isMoreLoading: _isMoreLoading,
                hasMore: hasMore,
                onRefresh: () async {
                  ref.invalidate(notificationControllerProvider);
                },
                onLoadMore: () async {
                  if (hasMore && !_isMoreLoading) {
                    setState(() => _isMoreLoading = true);
                    await Future.delayed(const Duration(milliseconds: 400));
                    if (mounted) {
                      setState(() {
                        _limit += 20;
                        _isMoreLoading = false;
                      });
                    }
                  }
                },
                emptyBuilder: (_) => _buildEmptyState(),
                customItemBuilder: (context, index) {
                  return NotificationList(
                    notifications: paginated,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                  );
                },
              );
            }

            return Column(
              children: [
                // ── Tab bar ──────────────────────────────────
                Padding(
                  padding: const EdgeInsets.all(8.0),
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

                // ── Date Picker Header ────────────────────────
                AppDatePickerHeader(
                  selectedDate: _selectedDate,
                  allLabel: 'All Notifications',
                  onDateChanged: (newDate) {
                    setState(() {
                      _selectedDate = newDate;
                      _limit = 20;
                    });
                  },
                ),

                // ── Action Row ──────────────────────────────
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5.w)
                      .copyWith(bottom: 1.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      InkWell(
                        onTap: () {
                          notificationProvider.markAllAsRead(notifications);
                        },
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 4, horizontal: 8),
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

                // ── Tab views ─────────────────────────────────
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      buildPaginatedList(notifications),
                      buildPaginatedList(
                        notifications
                            .where((e) =>
                                notificationTypeFromString(
                                    e.notificationType) ==
                                NotificationType.notice)
                            .toList(),
                      ),
                      buildPaginatedList(
                        notifications
                            .where((e) =>
                                notificationTypeFromString(
                                    e.notificationType) ==
                                NotificationType.invitation)
                            .toList(),
                      ),
                      buildPaginatedList(
                        notifications
                            .where((e) =>
                                notificationTypeFromString(
                                    e.notificationType) ==
                                NotificationType.complaint)
                            .toList(),
                      ),
                      buildPaginatedList(
                        notifications
                            .where((e) =>
                                notificationTypeFromString(
                                        e.notificationType) ==
                                    NotificationType.access &&
                                !e.title.toLowerCase().contains('dependent'))
                            .toList(),
                      ),
                      buildPaginatedList(
                        notifications
                            .where((e) =>
                                notificationTypeFromString(
                                        e.notificationType) ==
                                    NotificationType.access &&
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
    final currentUser = ref.read(unitUserStreamProvider).value ?? ref.read(userProvider).user.value;
    final currentUid = currentUser?.uid ?? '';
    final currentEstateId = currentUser?.estateId ?? '';
    final userStreet = currentUser?.blockOrStreetName;
    final authCreatedAt =
        FirebaseAuth.instance.currentUser?.metadata.creationTime;
    final userCreatedAt =
        currentUser?.createdAt ?? authCreatedAt;

    for (var item in data) {
      // ── Skip notifications created before user account creation date ──
      if (userCreatedAt != null) {
        final cutoffDate = userCreatedAt.subtract(const Duration(minutes: 5));
        final notifDate = item.updatedAt ?? item.createdDate;
        if (notifDate.isBefore(cutoffDate)) {
          continue;
        }
      }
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
  if (type == 'notice') return NotificationType.notice;
  if (type == 'invitation' || type == 'invite')
    return NotificationType.invitation;
  if (type == 'meeting') return NotificationType.meeting;
  if (type == 'poll') return NotificationType.poll;
  if (type == 'complaint' || type == 'complaintWorkOrder')
    return NotificationType.complaint;
  if (type == 'incident') return NotificationType.incident;
  if (type == 'admin') return NotificationType.admin;
  if (type == 'feature') return NotificationType.feature;
  if (type == 'facilityMaintenance' || type == 'workOrder') {
    return NotificationType.facilityMaintenance;
  }
  if (type == 'accessCard') return NotificationType.accessCard;
  if (type == 'patrol') return NotificationType.patrol;
  if (type == 'payment' ||
      type == 'bill' ||
      type == 'rent' ||
      type == 'paymentDue' ||
      type == 'graceStarted' ||
      type == 'restrictionApplied' ||
      type == 'duesChanged' ||
      type == 'newMandatoryBill') {
    return NotificationType.payment;
  }
  if (type == 'resident' || type == 'unitMember')
    return NotificationType.resident;
  if (type == 'access') return NotificationType.access;
  return NotificationType.notice;
}

Widget leadingNotification(
    NotificationType notificationType, bool isAdmin, String direction) {
  if (isAdmin || notificationType == NotificationType.admin) {
    return _LeadingBubble(
      bgColor: const Color(0xFFE4FFFC),
      borderColor: AppColors.greyLight,
      padding: 0,
      child: Image.asset(AppAssets.adminNotificationBell, fit: BoxFit.cover),
    );
  }

  final primaryColor = AppColors.primary;
  final bgTint = AppColors.tealLight;

  switch (notificationType) {
    case NotificationType.notice:
    case NotificationType.feature:
      return _LeadingBubble(
        bgColor: bgTint,
        borderColor: primaryColor.withValues(alpha: 0.3),
        child: SvgPicture.asset(
          AppAssets.notification,
          colorFilter: ColorFilter.mode(primaryColor, BlendMode.srcIn),
        ),
      );
    case NotificationType.invitation:
      return _LeadingBubble(
        bgColor: bgTint,
        borderColor: primaryColor.withValues(alpha: 0.3),
        child: SvgPicture.asset(
          AppAssets.invitations,
          colorFilter: ColorFilter.mode(primaryColor, BlendMode.srcIn),
        ),
      );
    case NotificationType.meeting:
      return _LeadingBubble(
        bgColor: bgTint,
        borderColor: primaryColor.withValues(alpha: 0.3),
        child: SvgPicture.asset(
          AppAssets.meetingBnb,
          colorFilter: ColorFilter.mode(primaryColor, BlendMode.srcIn),
        ),
      );
    case NotificationType.poll:
      return _LeadingBubble(
        bgColor: bgTint,
        borderColor: primaryColor.withValues(alpha: 0.3),
        padding: 7,
        child: SvgPicture.asset(
          AppAssets.poll,
          colorFilter: ColorFilter.mode(primaryColor, BlendMode.srcIn),
        ),
      );
    case NotificationType.complaint:
    case NotificationType.complaintWorkOrder:
      return _LeadingBubble(
        bgColor: bgTint,
        borderColor: primaryColor.withValues(alpha: 0.3),
        child: SvgPicture.asset(
          AppAssets.complaints,
          colorFilter: ColorFilter.mode(primaryColor, BlendMode.srcIn),
        ),
      );
    case NotificationType.accessCard:
      return _LeadingBubble(
        bgColor: bgTint,
        borderColor: primaryColor.withValues(alpha: 0.3),
        child: Icon(Icons.credit_card_rounded, color: primaryColor, size: 20),
      );
    case NotificationType.payment:
    case NotificationType.paymentDue:
    case NotificationType.graceStarted:
    case NotificationType.restrictionApplied:
    case NotificationType.duesChanged:
    case NotificationType.newMandatoryBill:
      return _LeadingBubble(
        bgColor: bgTint,
        borderColor: primaryColor.withValues(alpha: 0.3),
        child: Icon(Icons.payments_outlined, color: primaryColor, size: 20),
      );
    case NotificationType.resident:
      return _LeadingBubble(
        bgColor: bgTint,
        borderColor: primaryColor.withValues(alpha: 0.3),
        child:
            Icon(Icons.people_outline_rounded, color: primaryColor, size: 20),
      );
    case NotificationType.access:
      return _LeadingBubble(
        bgColor: direction == 'Entry'
            ? AppColors.primaryLight
            : Colors.red.shade50,
        borderColor: direction == 'Entry' ? AppColors.primary : Colors.red,
        child: SvgPicture.asset(AppAssets.feet,
            colorFilter: direction == 'Entry'
                ? const ColorFilter.mode(Colors.green, BlendMode.srcIn)
                : const ColorFilter.mode(Colors.red, BlendMode.srcIn)),
      );
    case NotificationType.accessCard:
      return _LeadingBubble(
        bgColor: bgTint,
        borderColor: primaryColor.withValues(alpha: 0.3),
        child: SvgPicture.asset(
          AppAssets.accessCard,
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(primaryColor, BlendMode.srcIn),
        ),
      );
    case NotificationType.patrol:
      return _LeadingBubble(
        bgColor: bgTint,
        borderColor: primaryColor.withValues(alpha: 0.3),
        child: SvgPicture.asset(
          AppAssets.patrol,
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(primaryColor, BlendMode.srcIn),
        ),
      );
    default:
      return _LeadingBubble(
        bgColor: bgTint,
        borderColor: primaryColor.withValues(alpha: 0.3),
        child: SvgPicture.asset(
          AppAssets.notification,
          colorFilter: ColorFilter.mode(primaryColor, BlendMode.srcIn),
        ),
      );
  }
}

void navigateToNotificationTarget(
  BuildContext context,
  WidgetRef ref,
  NotificationModel notification,
) {
  final titleLower = notification.title.toLowerCase();

  // "Removed from Unit" or unit assignment notifications must route to My Unit screen
  if (titleLower.contains('removed from unit') || titleLower.contains('unit accepted') || titleLower.contains('unit invite')) {
    context.push(AppRoutes.myUnit);
    return;
  }

  final type = notificationTypeFromString(notification.notificationType);

  switch (type) {
    case NotificationType.complaint:
    case NotificationType.complaintWorkOrder:
      context.push(AppRoutes.complaints);
      break;
    case NotificationType.poll:
      context.push(AppRoutes.poll);
      break;
    case NotificationType.meeting:
      context.push(AppRoutes.meetings);
      break;
    case NotificationType.invitation:
      context.push(AppRoutes.invitations);
      break;
    case NotificationType.accessCard:
      context.push(AppRoutes.accessCards);
      break;
    case NotificationType.resident:
      context.push(AppRoutes.myUnit);
      break;
    case NotificationType.payment:
    case NotificationType.paymentDue:
    case NotificationType.graceStarted:
    case NotificationType.restrictionApplied:
    case NotificationType.duesChanged:
    case NotificationType.newMandatoryBill:
      context.push(AppRoutes.payments);
      break;
    case NotificationType.notice:
    case NotificationType.feature:
    case NotificationType.admin:
    default:
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => NotificationDetails(model: notification),
        ),
      );
      break;
  }
}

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
