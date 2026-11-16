
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:firebase_auth/firebase_auth.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/widgets/notification_list.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_details.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';

import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/utils/resident_notification_filter.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';

import '../../../common/assets.dart';
import '../../../common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_date_picker_header.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart' as utils;
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:intl/intl.dart';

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
  bool _showDatePicker = true;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final Set<NotificationModel> _loadedNotifications = {};

  dynamic _cachedNotificationProvider;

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
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _markNotificationsAsRead();
    super.dispose();
  }

  void _markNotificationsAsRead() {
    if (_loadedNotifications.isEmpty) return;
    if (_cachedNotificationProvider == null) return;
    _cachedNotificationProvider.markAllAsRead(_loadedNotifications.toList());
  }

  @override
  Widget build(BuildContext context) {
    final notificationProvider = ref.read(notificationControllerProvider);
    _cachedNotificationProvider = notificationProvider;

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar:
          CustomAppBar(title: 'NOTIFICATIONS', subtitle: 'Alerts & Messages'),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: StreamBuilder<List<NotificationModel>>(
            stream: notificationProvider.notificationListStreamForUser,
            builder: (BuildContext context,
                AsyncSnapshot<List<NotificationModel>> snapshot) {
              if (snapshot.hasData) {
                var notifications = _filterNotifications(snapshot.data!, ref);

                if (_selectedDate != null) {
                  notifications = notifications.where((n) {
                    final d = n.updatedAt ?? n.createdDate;
                    return utils.isSameDay(d, _selectedDate!);
                  }).toList();
                }

                if (_searchQuery.trim().isNotEmpty) {
                  final q = _searchQuery.trim().toLowerCase();
                  notifications = notifications.where((n) {
                    final title = n.title.toLowerCase();
                    final details = n.details.toLowerCase();
                    return title.contains(q) || details.contains(q);
                  }).toList();
                }

                if (notifications.isEmpty && _selectedDate == null && _searchQuery.isEmpty) {
                  return _buildEmptyState();
                }

                Widget buildPaginatedList(List<NotificationModel> list) {
                  final hasMore = list.length > _limit;
                  final paginated = list.take(_limit).toList();
                  _loadedNotifications.addAll(paginated);

                  return NotificationList(
                    notifications: paginated,
                    hasMore: hasMore,
                    isMoreLoading: _isMoreLoading,
                    onRefresh: () async {
                      ref.invalidate(notificationControllerProvider);
                    },
                    onLoadMore: () async {
                      if (hasMore && !_isMoreLoading) {
                        setState(() => _isMoreLoading = true);
                        await Future.delayed(const Duration(milliseconds: 200));
                        if (mounted) {
                          setState(() {
                            _limit += 20;
                            _isMoreLoading = false;
                          });
                        }
                      }
                    },
                    emptyBuilder: (_) => _buildEmptyState(),
                  );
                }

                return Column(
                  children: [
                    // ── Tab bar ──────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.border.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.all(4),
                        child: SizedBox(
                          height: 38,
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
                            labelPadding: const EdgeInsets.symmetric(horizontal: 16),
                            labelColor: AppColors.textPrimary,
                            unselectedLabelColor: AppColors.textMuted,
                            labelStyle: AppTextStyles.titleRegular,
                            unselectedLabelStyle: AppTextStyles.subtitleRegular,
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

                    // ── Unified Filter Row (Search + Date Picker Toggle) ────
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) {
                        return FadeTransition(
                          opacity: animation,
                          child: child,
                        );
                      },
                      child: _showDatePicker
                          ? KeyedSubtree(
                              key: const ValueKey('housing_notification_date_picker_header'),
                              child: AppDatePickerHeader(
                                selectedDate: _selectedDate,
                                allLabel: 'All Notifications',
                                onDateChanged: (newDate) {
                                  setState(() {
                                    _selectedDate = newDate;
                                    _limit = 20;
                                  });
                                },
                                trailing: GestureDetector(
                                  onTap: () {
                                    setState(() => _showDatePicker = false);
                                  },
                                  child: Tooltip(
                                    message: 'Switch to Search',
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _searchQuery.isNotEmpty
                                            ? AppColors.tealLight
                                            : AppColors.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: _searchQuery.isNotEmpty
                                              ? AppColors.teal
                                              : AppColors.border,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.search_rounded,
                                            size: 16,
                                            color: _searchQuery.isNotEmpty
                                              ? AppColors.teal
                                              : AppColors.textMuted,
                                          ),
                                          if (_searchQuery.isNotEmpty) ...[
                                            const SizedBox(width: 6),
                                            ConstrainedBox(
                                              constraints:
                                                  const BoxConstraints(maxWidth: 80),
                                              child: Text(
                                                _searchQuery,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTextStyles.titleRegular
                                                    .copyWith(color: AppColors.teal),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : KeyedSubtree(
                              key: const ValueKey('housing_notification_search_bar_header'),
                              child: Container(
                                color: AppColors.bgBase,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: AppTextFormField(
                                        controller: _searchController,
                                        hint: 'Search notifications...',
                                        borderRadius: 12,
                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 10,
                                        ),
                                        prefixIcon: Padding(
                                          padding:
                                              const EdgeInsets.only(left: 12, right: 8),
                                          child: Icon(
                                            Icons.search_rounded,
                                            color: AppColors.textMuted,
                                            size: 20,
                                          ),
                                        ),
                                        prefixIconConstraints: const BoxConstraints(
                                          minWidth: 40,
                                          minHeight: 20,
                                        ),
                                        suffixIcon:
                                            _searchController.text.isNotEmpty
                                                ? IconButton(
                                                    onPressed: () {
                                                      _searchController.clear();
                                                      utils.closeKeyboard(context);
                                                      setState(() {
                                                        _searchQuery = '';
                                                        _limit = 20;
                                                      });
                                                    },
                                                    icon: Icon(
                                                      Icons.close_rounded,
                                                      size: 18,
                                                      color: AppColors.textMuted,
                                                    ),
                                                  )
                                                : null,
                                        onChanged: (val) {
                                          setState(() {
                                            _searchQuery = val;
                                            _limit = 20;
                                          });
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () {
                                        utils.closeKeyboard(context);
                                        setState(() => _showDatePicker = true);
                                      },
                                      child: Tooltip(
                                        message: 'Filter by Date',
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _selectedDate != null
                                                ? AppColors.tealLight
                                                : AppColors.surface,
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: _selectedDate != null
                                                  ? AppColors.teal
                                                  : AppColors.border,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.calendar_today_rounded,
                                                size: 16,
                                                color: _selectedDate != null
                                                    ? AppColors.teal
                                                    : AppColors.textMuted,
                                              ),
                                              if (_selectedDate != null) ...[
                                                const SizedBox(width: 6),
                                                Text(
                                                  utils.isSameDay(
                                                          _selectedDate!,
                                                          DateTime.now())
                                                      ? 'Today'
                                                      : DateFormat('MMM d')
                                                          .format(_selectedDate!),
                                                  style: AppTextStyles.titleRegular
                                                      .copyWith(color: AppColors.teal),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),

                    // ── Action Row ──────────────────────────────
                    const SizedBox(height: 8),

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
                          AppTextStyles.subtitleRegular.copyWith(color: Colors.red.shade700)),
                );
              } else {
                return AppShimmer(child: AppShimmer.notificationList());
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
                color: AppColors.bgBase,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border)),
            child: Icon(Icons.notifications_none_rounded,
                size: 32, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty
                ? 'No notifications match "$_searchQuery"'
                : 'No Notifications',
            style: AppTextStyles.titleRegular,
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty
                ? 'Try a different search term or clear the filter'
                : 'You\'re all caught up!',
            style: AppTextStyles.subtitleRegular,
          ),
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
    final currentUser = ref.read(unitUserStreamProvider).value ??
        ref.read(userProvider).user.value;
    final currentUid = currentUser?.uid ?? '';
    final currentEstateId = currentUser?.estateId ?? '';
    final userStreet = currentUser?.blockOrStreetName;
    final authCreatedAt =
        FirebaseAuth.instance.currentUser?.metadata.creationTime;
    final userCreatedAt = currentUser?.createdAt ?? authCreatedAt;

    for (var item in data) {
      // ── Skip notifications created before user account creation date ──
      if (userCreatedAt != null) {
        final cutoffDate = userCreatedAt.subtract(const Duration(minutes: 5));
        final notifDate = item.updatedAt ?? item.createdDate;
        if (notifDate.isBefore(cutoffDate)) {
          continue;
        }
      }
      if (ResidentNotificationFilter.shouldShowToResident(
        notification: item,
        currentUserId: currentUid,
        residentEstateId: currentEstateId,
        residentStreet: userStreet,
        residentAccountCreatedAt: userCreatedAt,
      )) {
        notifications.add(item);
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

Widget leadingNotification(
    NotificationType notificationType, bool isAdmin, String direction) {
  final primaryColor = AppColors.primary;
  final bgTint = AppColors.tealLight;

  if (isAdmin || notificationType == NotificationType.admin) {
    return _LeadingBubble(
      bgColor: bgTint,
      borderColor: primaryColor.withValues(alpha: 0.3),
      padding: 7,
      child: SvgPicture.asset(
        AppAssets.adminNotifSVG,
        colorFilter: ColorFilter.mode(primaryColor, BlendMode.srcIn),
      ),
    );
  }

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
      return _LeadingBubble(
        bgColor: bgTint,
        borderColor: primaryColor.withValues(alpha: 0.3),
        child: SvgPicture.asset(
          AppAssets.complaints,
          colorFilter: ColorFilter.mode(primaryColor, BlendMode.srcIn),
        ),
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
        bgColor:
            direction == 'Entry' ? AppColors.primaryLight : Colors.red.shade50,
        borderColor: direction == 'Entry' ? AppColors.primary : Colors.red,
        child: SvgPicture.asset(AppAssets.feet,
            colorFilter: direction == 'Entry'
                ? const ColorFilter.mode(Colors.green, BlendMode.srcIn)
                : const ColorFilter.mode(Colors.red, BlendMode.srcIn)),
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
  if (titleLower.contains('removed from unit') ||
      titleLower.contains('unit accepted') ||
      titleLower.contains('unit invite')) {
    context.push(AppRoutes.myUnit);
    return;
  }

  final type = notificationTypeFromString(notification.notificationType);

  switch (type) {
    case NotificationType.complaint:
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
    case NotificationType.resident:
      context.push(AppRoutes.myUnit);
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
