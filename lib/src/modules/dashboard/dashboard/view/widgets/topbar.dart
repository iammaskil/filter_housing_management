// lib/src/modules/dashboard/dashboard/view/widgets/top_alert_banner.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/meeting_model.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/utils/resident_notification_filter.dart';
import 'package:filter_housing_management_app/src/modules/meetings/controller/meeting_controller.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:filter_housing_management_app/src/modules/meetings/view/meeting_screen.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_screen.dart';

/// Flattened shape every alert type gets mapped into. Add a new source
/// later (e.g. overdue payments) by writing one more `_xItems()` method
/// that returns `List<_AlertItem>` and spreading it into `items` in build().
class _AlertItem {
  final String id;
  final Color accentColor;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onDismiss;
  final VoidCallback? onTap;

  _AlertItem({
    required this.id,
    required this.accentColor,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onDismiss,
    this.onTap,
  });
}

class TopAlertBanner extends ConsumerStatefulWidget {
  final Stream<List<NotificationModel>> notificationStream;

  const TopAlertBanner({super.key, required this.notificationStream});

  @override
  ConsumerState<TopAlertBanner> createState() => _TopAlertBannerState();
}

class _TopAlertBannerState extends ConsumerState<TopAlertBanner>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _progressController;
  int _currentPage = 0;
  int _lastItemCount = 0;

  Set<String> _dismissedMeetingIds = {};
  Set<String> _dismissedNotificationIds = {};

  static const _meetingAccent = Color(0xFFD97706);
  static const _featureAccent = Color(0xFF0D9B8A);

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _advance();
      });
    _loadDismissed();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  Future<void> _loadDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _dismissedMeetingIds =
          (prefs.getStringList('dismissed_today_meetings') ?? []).toSet();
      _dismissedNotificationIds =
          (prefs.getStringList('dismissed_feature_notifications') ?? [])
              .toSet();
    });
  }

  Future<void> _dismissMeeting(String meetingId) async {
    final prefs = await SharedPreferences.getInstance();
    _dismissedMeetingIds.add(meetingId);
    await prefs.setStringList(
        'dismissed_today_meetings', _dismissedMeetingIds.toList());
    setState(() {});
  }

  Future<void> _dismissNotification(String notificationId) async {
    final prefs = await SharedPreferences.getInstance();
    _dismissedNotificationIds.add(notificationId);
    await prefs.setStringList(
        'dismissed_feature_notifications', _dismissedNotificationIds.toList());
    setState(() {});
  }

  void _advance() {
    if (!mounted || _lastItemCount == 0) return;
    _pageController.nextPage(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  void _restartProgress(int itemCount) {
    _lastItemCount = itemCount;
    _progressController.stop();
    _progressController.reset();
    if (itemCount > 0) _progressController.forward();
  }

  void _syncItemCount(int itemCount) {
    if (itemCount != _lastItemCount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _restartProgress(itemCount);
      });
    }
  }

  bool _isMeetingToday(Meeting meeting) {
    try {
      final meetingDate = DateTime.parse(meeting.startDate);
      final today = DateTime.now();
      return meetingDate.year == today.year &&
          meetingDate.month == today.month &&
          meetingDate.day == today.day;
    } catch (_) {
      return false;
    }
  }

  DateTime? _getMeetingDateTime(Meeting meeting) {
    try {
      final datePart = DateTime.parse(meeting.startDate);
      final timePart = DateFormat('h:mm a').parse(meeting.startTime);
      return DateTime(datePart.year, datePart.month, datePart.day,
          timePart.hour, timePart.minute);
    } catch (_) {
      return null;
    }
  }

  bool _isExpired(NotificationModel item) {
    if (item.expiresAt == null) return false;
    return DateTime.now().isAfter(item.expiresAt!);
  }

  List<_AlertItem> _meetingItems(List<Meeting> meetings, String estateId) {
    final todayMeetings = meetings.where((meeting) {
      if (!_isMeetingToday(meeting)) return false;
      if (meeting.estateId != estateId) return false;
      if (_dismissedMeetingIds.contains(meeting.meetingId)) return false;
      return true;
    }).toList();

    todayMeetings.sort((a, b) {
      final dtA = _getMeetingDateTime(a);
      final dtB = _getMeetingDateTime(b);
      if (dtA == null || dtB == null) return 0;
      return dtA.compareTo(dtB);
    });

    return todayMeetings.map((meeting) {
      final meetingTime = _getMeetingDateTime(meeting);
      final isPassed =
          meetingTime != null && DateTime.now().isAfter(meetingTime);
      final label = isPassed ? 'Meeting today' : 'Upcoming meeting';

      return _AlertItem(
        id: 'meeting_${meeting.meetingId}',
        accentColor: _meetingAccent,
        icon: Icons.groups_rounded,
        title: '$label · ${meeting.topic}',
        subtitle: '${meeting.startTime} · ${meeting.venue}',
        onDismiss: () => _dismissMeeting(meeting.meetingId),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MeetingScreen()),
        ),
      );
    }).toList();
  }

  List<_AlertItem> _noticeItems(
    List<NotificationModel> notifications,
    String currentUserId,
    String userEstateId,
    String? userStreet,
    DateTime? userCreatedAt,
  ) {
    final filtered = notifications.where((item) {
      if (item.notificationType != NotificationType.notice.name) return false;
      if (_isExpired(item)) return false;
      if (_dismissedNotificationIds.contains(item.id)) return false;

      if (userCreatedAt != null) {
        final cutoffDate = userCreatedAt.subtract(const Duration(minutes: 5));
        final notifDate = item.updatedAt ?? item.createdDate;
        if (notifDate.isBefore(cutoffDate)) return false;
      }

      final shouldShow = ResidentNotificationFilter.shouldShowToResident(
        notification: item,
        currentUserId: currentUserId,
        residentEstateId: userEstateId,
        residentStreet: userStreet,
        residentAccountCreatedAt: userCreatedAt,
      );
      if (!shouldShow) return false;
      return true;
    }).toList();

    filtered.sort((a, b) => b.createdDate.compareTo(a.createdDate));

    return filtered.map((notification) {
      final isMeeting = notification.title.toLowerCase().contains('meeting') ||
          notification.details.toLowerCase().contains('meeting');
      return _AlertItem(
        id: 'notice_${notification.id}',
        accentColor: _featureAccent,
        icon: Icons.campaign_outlined,
        title: notification.title,
        subtitle: notification.details,
        onDismiss: () => _dismissNotification(notification.id),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => isMeeting
                ? const MeetingScreen()
                : const NotificationScreen(goToNotice: true),
          ),
        ),
      );
    }).toList();
  }

  List<_AlertItem> _featureItems(
    List<NotificationModel> notifications,
    String currentUserId,
    String userEstateId,
    DateTime? userCreatedAt,
  ) {
    final filtered = notifications.where((item) {
      if (item.notificationType != NotificationType.feature.name) return false;
      if (_isExpired(item)) return false;
      if (_dismissedNotificationIds.contains(item.id)) return false;
      if (item.estateId != userEstateId) return false;

      if (userCreatedAt != null) {
        final cutoffDate = userCreatedAt.subtract(const Duration(minutes: 5));
        final notifDate = item.updatedAt ?? item.createdDate;
        if (notifDate.isBefore(cutoffDate)) return false;
      }

      if (item.targetUid.isEmpty || item.targetUid.contains(currentUserId)) {
        return true;
      }
      return false;
    }).toList();

    filtered.sort((a, b) => b.createdDate.compareTo(a.createdDate));

    return filtered.map((notification) {
      final isMeeting = notification.title.toLowerCase().contains('meeting') ||
          notification.details.toLowerCase().contains('meeting');
      return _AlertItem(
        id: 'feature_${notification.id}',
        accentColor: _featureAccent,
        icon: Icons.campaign_outlined,
        title: notification.title,
        subtitle: notification.details,
        onDismiss: () => _dismissNotification(notification.id),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => isMeeting
                ? const MeetingScreen()
                : const NotificationScreen(),
          ),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final estateState = ref.watch(estateProvider);
    final estateId = estateState.estate.valueOrNull?.estateId;
    final user = ref.watch(unitUserStreamProvider).value ?? ref.watch(userProvider).user.value;
    final currentUserId = user?.uid ?? '';
    final userEstateId = user?.estateId ?? '';
    final userStreet = user?.blockOrStreetName;
    final authCreatedAt =
        FirebaseAuth.instance.currentUser?.metadata.creationTime;
    final userCreatedAt = user?.createdAt ?? authCreatedAt;

    if (estateId == null) return const SizedBox.shrink();

    final meetingNotifier = ref.read(meetingControllerProvider.notifier);

    return StreamBuilder<QuerySnapshot>(
      stream: meetingNotifier.getMeetings,
      builder: (context, meetingSnapshot) {
        return StreamBuilder<List<NotificationModel>>(
          stream: widget.notificationStream,
          builder: (context, notificationSnapshot) {
            final meetings = meetingSnapshot.hasData
                ? meetingSnapshot.data!.docs
                    .map((d) =>
                        Meeting.fromMap(d.data() as Map<String, dynamic>))
                    .toList()
                : <Meeting>[];
            final notifications = notificationSnapshot.data ?? [];

            final items = [
              ..._meetingItems(meetings, estateId),
              ..._noticeItems(
                  notifications, currentUserId, userEstateId, userStreet, userCreatedAt),
              ..._featureItems(notifications, currentUserId, userEstateId, userCreatedAt),
            ];

            _syncItemCount(items.length);

            if (items.isEmpty) return const SizedBox.shrink();

            return _BannerShell(
              items: items,
              pageController: _pageController,
              progressController: _progressController,
              currentPage: _currentPage,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
                _restartProgress(items.length);
              },
            );
          },
        );
      },
    );
  }
}

class _BannerShell extends StatelessWidget {
  final List<_AlertItem> items;
  final PageController pageController;
  final AnimationController progressController;
  final int currentPage;
  final ValueChanged<int> onPageChanged;

  const _BannerShell({
    required this.items,
    required this.pageController,
    required this.progressController,
    required this.currentPage,
    required this.onPageChanged,
  });

  static const _navy = Color(0xFF1A1A2E);

  @override
  Widget build(BuildContext context) {
    final activeIndex = currentPage % items.length;
    final activeItem = items[activeIndex];
    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 6, top: 4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        decoration: BoxDecoration(
          color: Color.lerp(Colors.white, activeItem.accentColor, 0.07),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.greyLight,
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 54,
              child: PageView.builder(
                controller: pageController,
                itemCount: items.length * 100,
                onPageChanged: (index) => onPageChanged(index % items.length),
                itemBuilder: (context, index) {
                  final item = items[index % items.length];
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: item.onTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: item.accentColor,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(item.icon,
                                  color: Colors.white, size: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.rf,
                                      fontWeight: FontWeight.w700,
                                      color: _navy,
                                    ),
                                  ),
                                  Text(
                                    item.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.rf,
                                      fontWeight: FontWeight.w500,
                                      color: _navy.withValues(alpha: 0.55),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded,
                                color: _navy.withValues(alpha: 0.25), size: 18),
                            const SizedBox(width: 6),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: item.onDismiss,
                              child: Padding(
                                padding: const EdgeInsets.all(4.0),
                                child: Icon(Icons.close_rounded,
                                    color: _navy.withValues(alpha: 0.35),
                                    size: 16),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (items.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: List.generate(items.length, (index) {
                    return Expanded(
                      child: Container(
                        height: 2.5,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          color: _navy.withValues(alpha: 0.10),
                        ),
                        child: AnimatedBuilder(
                          animation: progressController,
                          builder: (context, _) {
                            double fraction;
                            if (index < activeIndex) {
                              fraction = 1;
                            } else if (index == activeIndex) {
                              fraction = progressController.value;
                            } else {
                              fraction = 0;
                            }
                            return FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: fraction,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(2),
                                  color: _navy.withValues(alpha: 0.55),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
