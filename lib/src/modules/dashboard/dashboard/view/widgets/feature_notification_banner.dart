import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sizer/sizer.dart';
import 'dart:async';

class FeatureNotificationBanner extends ConsumerStatefulWidget {
  final Stream<List<DocumentSnapshot>> notificationStream;

  const FeatureNotificationBanner({
    super.key,
    required this.notificationStream,
  });

  @override
  ConsumerState<FeatureNotificationBanner> createState() =>
      _FeatureNotificationBannerState();
}

class _FeatureNotificationBannerState
    extends ConsumerState<FeatureNotificationBanner> {
  late PageController _pageController;
  Timer? _autoScrollTimer;
  int _currentPage = 0;
  Set<String> _dismissedNotificationIds = {};
  int _lastNotificationCount = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _loadDismissedNotifications();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _autoScrollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadDismissedNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final dismissed =
        prefs.getStringList('dismissed_feature_notifications') ?? [];
    setState(() {
      _dismissedNotificationIds = dismissed.toSet();
    });
  }

  Future<void> _dismissNotification(String notificationId) async {
    final prefs = await SharedPreferences.getInstance();
    _dismissedNotificationIds.add(notificationId);
    await prefs.setStringList(
      'dismissed_feature_notifications',
      _dismissedNotificationIds.toList(),
    );
    setState(() {});
  }

  void _startAutoScroll(int totalCount) {
    _autoScrollTimer?.cancel();
    if (totalCount <= 1) return;

    _autoScrollTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_pageController.hasClients && mounted) {
        final nextPage = (_currentPage % totalCount) + 1;
        _pageController.animateToPage(
          _currentPage + 1,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _updateAutoScroll(int notificationCount) {
    if (notificationCount != _lastNotificationCount) {
      _lastNotificationCount = notificationCount;
      _autoScrollTimer?.cancel();
      _autoScrollTimer = null;

      if (notificationCount > 1) {
        // Delay initial auto-scroll to give user time to see first item
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            _startAutoScroll(notificationCount);
          }
        });
      }
    }
  }

  bool _isExpired(NotificationModel notification) {
    if (notification.expiresAt == null) return false;
    return DateTime.now().isAfter(notification.expiresAt!);
  }

  _FeatureStatus _getFeatureStatus(NotificationModel notification) {
    final details = notification.details.toLowerCase();
    final hasEnabled = details.contains('enabled:');
    final hasDisabled = details.contains('disabled:');

    if (hasEnabled && hasDisabled) {
      return _FeatureStatus.mixed;
    }
    if (hasDisabled) {
      return _FeatureStatus.disabled;
    }
    return _FeatureStatus.enabled;
  }

  String _formatTimeRemaining(DateTime expiresAt) {
    final now = DateTime.now();
    final difference = expiresAt.difference(now);

    if (difference.isNegative) return 'Expired';

    final days = difference.inDays;
    final hours = difference.inHours % 24;

    if (days > 0) {
      return '${days}d ${hours}h';
    } else if (hours > 0) {
      return '${hours}h';
    } else {
      return '${difference.inMinutes}m';
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = ref.read(userProvider).user.value!.uid;
    final userEstateId = ref.read(userProvider).user.value!.estateId;

    return StreamBuilder<List<DocumentSnapshot>>(
      stream: widget.notificationStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();

        final featureNotifications = snapshot.data!
            .map((e) =>
                NotificationModel.fromMap(e.data() as Map<String, dynamic>))
            .where((item) {
          if (item.notificationType != NotificationType.feature.name) {
            return false;
          }
          if (_isExpired(item)) return false;
          if (_dismissedNotificationIds.contains(item.id)) return false;
          if (item.estateId != userEstateId) return false;
          if (item.general) return true;
          if (item.targetUid.contains(currentUserId)) return true;
          return false;
        }).toList();

        if (featureNotifications.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _updateAutoScroll(0);
          });
          return const SizedBox.shrink();
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _updateAutoScroll(featureNotifications.length);
        });

        featureNotifications
            .sort((a, b) => b.createdDate.compareTo(a.createdDate));

        return Container(
          margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 0.8.h),
          child: Column(
            children: [
              SizedBox(
                height: 5.h,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: featureNotifications.length * 100,
                  onPageChanged: (index) {
                    setState(() {
                      _currentPage = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    final notification = featureNotifications[
                        index % featureNotifications.length];
                    final status = _getFeatureStatus(notification);

                    return _FeatureBannerCard(
                      notification: notification,
                      status: status,
                      onDismiss: () => _dismissNotification(notification.id),
                    );
                  },
                ),
              ),
              if (featureNotifications.length > 1) ...[
                SizedBox(height: 0.5.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    featureNotifications.length,
                    (index) => Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            _currentPage % featureNotifications.length == index
                                ? Colors.black45
                                : Colors.black12,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _FeatureBannerCard extends StatelessWidget {
  final NotificationModel notification;
  final _FeatureStatus status;
  final VoidCallback onDismiss;

  const _FeatureBannerCard({
    required this.notification,
    required this.status,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    // Clean inline design without container
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 3.w),
      child: Row(
        children: [
          // Status badge
          _FeatureStatusBadge(status: status),
          SizedBox(width: 2.5.w),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  notification.title,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: (10.5).rf,
                    color: Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (notification.details.isNotEmpty) ...[
                  SizedBox(height: 0.2.h),
                  Text(
                    notification.details,
                    style: AppTextStyles.hintText.copyWith(
                      fontSize: (8.5).rf,
                      color: Colors.black45,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 1.5.w),
          // Dismiss button
          SizedBox(
            width: 24,
            height: 24,
            child: GestureDetector(
              onTap: onDismiss,
              child: Icon(
                Icons.close,
                color: Colors.black26,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _FeatureStatus { enabled, disabled, mixed }

class _FeatureStatusBadge extends StatelessWidget {
  final _FeatureStatus status;

  const _FeatureStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    String label;
    Color background;
    Color textColor;

    if (status == _FeatureStatus.disabled) {
      label = 'DISABLED';
      background = Colors.orange.shade50;
      textColor = Colors.orange.shade700;
    } else if (status == _FeatureStatus.mixed) {
      label = 'UPDATED';
      background = Colors.purple.shade50;
      textColor = Colors.purple.shade700;
    } else {
      label = 'NEW';
      background = Colors.blue.shade50;
      textColor = Colors.blue.shade700;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.4.h),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: (8).rf,
          fontWeight: FontWeight.w600,
          color: textColor,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
