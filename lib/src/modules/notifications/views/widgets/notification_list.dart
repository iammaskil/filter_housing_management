// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_screen.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';

import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import '../../../estate/provider/user_provider.dart';

// ── Item Hierarchy ─────────────────────────────────────────────────────────────

sealed class NotificationListItem {}

class NotificationDateHeaderItem extends NotificationListItem {
  final String date;
  final bool isFirst;
  NotificationDateHeaderItem({required this.date, required this.isFirst});
}

class NotificationEntryItem extends NotificationListItem {
  final NotificationModel notification;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  NotificationEntryItem({
    required this.notification,
    required this.isFirstInGroup,
    required this.isLastInGroup,
  });
}

// ── Widget ─────────────────────────────────────────────────────────────────────

class NotificationList extends ConsumerStatefulWidget {
  final List<NotificationModel> notifications;
  final bool isLoading;
  final bool isMoreLoading;
  final bool hasMore;
  final Future<void> Function()? onRefresh;
  final Future<void> Function()? onLoadMore;
  final Widget Function(BuildContext)? emptyBuilder;

  const NotificationList({
    super.key,
    required this.notifications,
    this.isLoading = false,
    this.isMoreLoading = false,
    this.hasMore = false,
    this.onRefresh,
    this.onLoadMore,
    this.emptyBuilder,
  });

  @override
  ConsumerState<NotificationList> createState() => _NotificationListState();
}

class _NotificationListState extends ConsumerState<NotificationList> {
  final Set<String> _expandedNoticeIds = {};

  List<NotificationListItem> _buildFlatItems(
      List<NotificationModel> notifications) {
    final grouped = notifications.sortList();
    final List<NotificationListItem> items = [];
    for (int g = 0; g < grouped.length; g++) {
      final date = grouped[g].keys.first;
      final list = grouped[g][date] ?? [];
      items.add(NotificationDateHeaderItem(date: date, isFirst: g == 0));
      for (int i = 0; i < list.length; i++) {
        items.add(NotificationEntryItem(
          notification: list[i],
          isFirstInGroup: i == 0,
          isLastInGroup: i == list.length - 1,
        ));
      }
    }
    return items;
  }

  Widget _buildTileContent(
    BuildContext context,
    WidgetRef ref,
    NotificationModel notification,
  ) {
    final notificationNotifier = ref.read(notificationControllerProvider);
    final currentUserId = ref.read(userProvider).user.value?.uid ?? '';
    final bool userHasViewed = notification.usersViewed.contains(currentUserId);
    final type = notificationTypeFromString(notification.notificationType);
    final isNotice = type == NotificationType.notice ||
        type == NotificationType.admin ||
        type == NotificationType.feature;
    final isExpanded = _expandedNoticeIds.contains(notification.id);

    final detailsStyle = TextStyle(
      fontSize: 10.5.rf,
      fontWeight: FontWeight.w500,
      color: AppColors.textSecondary,
      height: 1.4,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (!userHasViewed) {
            notificationNotifier.addToUserViewedList(
              notificationId: notification.id,
              estateId: notification.estateId,
              source: notification.source,
            );
          }
          if (isNotice) {
            setState(() {
              if (isExpanded) {
                _expandedNoticeIds.remove(notification.id);
              } else {
                _expandedNoticeIds.add(notification.id);
              }
            });
          } else {
            navigateToNotificationTarget(context, ref, notification);
          }
        },
        splashColor: AppColors.primary.withValues(alpha: 0.06),
        highlightColor: AppColors.primary.withValues(alpha: 0.03),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 3.5.w,
            vertical: 1.2.h,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(right: 3.w),
                child: leadingNotification(
                  type,
                  notification.source == 'admin',
                  notification.title.contains('Entry') ? 'Entry' : 'Exit',
                ),
              ),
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
                              fontSize: 12.5.rf,
                              fontWeight: userHasViewed
                                  ? FontWeight.w600
                                  : FontWeight.w800,
                              color: userHasViewed
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                              height: 1.3,
                            ),
                          ),
                        ),
                        if (!userHasViewed) ...[
                          SizedBox(width: 2.w),
                          Container(
                            margin: EdgeInsets.only(top: 0.5.h),
                            height: 7,
                            width: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.teal,
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 0.4.h),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final tp = TextPainter(
                          text: TextSpan(
                            text: notification.details,
                            style: detailsStyle,
                          ),
                          maxLines: 2,
                          textDirection: TextDirection.ltr,
                        )..layout(maxWidth: constraints.maxWidth);
                        final bool hasOverflow = tp.didExceedMaxLines;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              notification.details,
                              maxLines: (isNotice && isExpanded) ? null : 2,
                              overflow: (isNotice && isExpanded)
                                  ? TextOverflow.visible
                                  : TextOverflow.ellipsis,
                              style: detailsStyle,
                            ),
                            if (isNotice && (hasOverflow || isExpanded)) ...[
                              SizedBox(height: 0.3.h),
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    if (isExpanded) {
                                      _expandedNoticeIds
                                          .remove(notification.id);
                                    } else {
                                      _expandedNoticeIds.add(notification.id);
                                      if (!userHasViewed) {
                                        notificationNotifier.addToUserViewedList(
                                          notificationId: notification.id,
                                          estateId: notification.estateId,
                                          source: notification.source,
                                        );
                                      }
                                    }
                                  });
                                },
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    isExpanded ? 'See less' : 'See more',
                                    style: TextStyle(
                                      fontSize: 9.5.rf,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                    SizedBox(height: 0.7.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          notification.createdDate.getTimeInAmAndPm(),
                          style: TextStyle(
                            fontSize: 9.rf,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted.withValues(alpha: 0.7),
                            letterSpacing: 0.1,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: 0.5.h, left: 1.w),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 4.5.w,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationEntry(
    BuildContext context,
    WidgetRef ref,
    NotificationModel notification, {
    required bool isFirstInGroup,
    required bool isLastInGroup,
  }) {
    final tileContent = _buildTileContent(context, ref, notification);

    BorderRadius borderRadius = BorderRadius.zero;
    BoxBorder border;
    EdgeInsets margin = EdgeInsets.zero;

    if (isFirstInGroup && isLastInGroup) {
      borderRadius = BorderRadius.circular(16);
      border = Border.all(color: AppColors.border);
      margin = EdgeInsets.only(bottom: 1.8.h);
    } else if (isFirstInGroup) {
      borderRadius = const BorderRadius.vertical(top: Radius.circular(16));
      border = Border(
        top: BorderSide(color: AppColors.border),
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
    } else if (isLastInGroup) {
      borderRadius = const BorderRadius.vertical(bottom: Radius.circular(16));
      border = Border(
        bottom: BorderSide(color: AppColors.border),
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
      margin = EdgeInsets.only(bottom: 1.8.h);
    } else {
      border = Border(
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: borderRadius,
        border: border,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            tileContent,
            if (!isLastInGroup)
              FadingDivider(horizontalPadding: 3.w, verticalPadding: 0),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final flatItems = _buildFlatItems(widget.notifications);

    return AppPaginatedListView<NotificationListItem>(
      customItemCount: flatItems.length,
      isLoading: widget.isLoading,
      isMoreLoading: widget.isMoreLoading,
      hasMore: widget.hasMore,
      onRefresh: widget.onRefresh ?? () async {},
      onLoadMore: widget.onLoadMore ?? () async {},
      emptyBuilder: widget.emptyBuilder ?? (_) => _buildDefaultEmptyState(),
      customItemBuilder: (context, index) {
        final item = flatItems[index];
        if (item is NotificationDateHeaderItem) {
          return Padding(
            padding: EdgeInsets.only(
              top: item.isFirst ? 0.5.h : 2.2.h,
              bottom: 1.h,
            ),
            child: SectionLabel(title: item.date),
          );
        } else if (item is NotificationEntryItem) {
          return _buildNotificationEntry(
            context,
            ref,
            item.notification,
            isFirstInGroup: item.isFirstInGroup,
            isLastInGroup: item.isLastInGroup,
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildDefaultEmptyState() {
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
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(Icons.notifications_none_rounded,
                size: 8.w, color: AppColors.textMuted),
          ),
          SizedBox(height: 2.h),
          Text(
            'No Notifications',
            style: TextStyle(
              fontSize: 13.rf,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 0.8.h),
          Text(
            'You\'re all caught up!',
            style: TextStyle(fontSize: 10.rf, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
