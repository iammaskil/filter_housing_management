// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/widgets/notification_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:sizer/sizer.dart';

import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_tile_widget.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/notifications/controller/notfication_controller.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';

import '../../../common/assets.dart';
import '../../../common/colors.dart';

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
    _tabController = TabController(length: 4, vsync: this);

    if (widget.goToNotice != null) {
      _tabController.animateTo(1, duration: Duration.zero);
    }
    _tabController.addListener(() {
      setState(() {});
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final notificationProvider = ref.read(notificationControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Notifications', style: AppTextStyles.appBarTitle),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: notificationProvider.notificationStream,
        builder:
            ((BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
          if (snapshot.hasData) {
            List<NotificationModel> notifications = [];
            final currentUid = ref.read(userProvider).user.value!.uid;
            final currentEstateId = ref.read(userProvider).user.value!.estateId;
            final userStreet =
                ref.read(userProvider).user.value!.blockOrStreetName;

            for (var data in snapshot.data!.docs) {
              data.data();
              print(data.data());
              final item = NotificationModel.fromMap(
                  data.data() as Map<String, dynamic>);

              // For notices, apply the same filtering as NoticeBoard
              if (item.notificationType == NotificationType.notice.name) {
                // Admin notices (source == 'admin' OR estateId is empty)
                final isAdminNotice =
                    item.source == 'admin' || item.estateId.isEmpty;
                if (isAdminNotice) {
                  if (item.general && item.isShownToResident == true) {
                    notifications.add(item);
                  } else if (item.estateIds != null &&
                      item.estateIds!.contains(currentEstateId) &&
                      item.isShownToResident == true) {
                    notifications.add(item);
                  }
                } else {
                  // Estate notices: must match user's estate
                  if (item.estateId == currentEstateId) {
                    // If notice is for everyone (general), show it
                    if (item.general && item.isShownToResident == true) {
                      notifications.add(item);
                    }
                    // If notice targets specific streets, check if user's street is included
                    else if (item.targetStreets.isNotEmpty) {
                      if (userStreet != null &&
                          item.targetStreets.contains(userStreet)) {
                        notifications.add(item);
                      }
                    }
                    // Otherwise, check if user is specifically targeted
                    else if (item.targetUid.contains(currentUid) &&
                        item.isShownToResident == true) {
                      notifications.add(item);
                    }
                  }
                }
              } else if (item.notificationType ==
                  NotificationType.feature.name) {
                // Feature notifications: only show if for this estate
                if (item.estateId == currentEstateId) {
                  notifications.add(item);
                }
              } else {
                // For non-notice notifications, use the original logic
                final isForUser = item.targetUid.contains(currentUid) &&
                    item.isShownToResident == true;
                final isGeneral = item.general == true;
                final isForEstate = item.estateId == currentEstateId;
                final isForAll =
                    item.notificationTarget == NotificationTarget.all.name;
                final isForResidents = item.notificationTarget ==
                        NotificationTarget.resident.name &&
                    isForEstate;
                final isUserNotification =
                    (isForUser || isGeneral) && (isForAll || isForResidents);

                if (isUserNotification) {
                  notifications.add(item);
                }
              }
            }
            notifications.sort((a, b) {
              final aDate = a.updatedAt ?? a.createdDate;
              final bDate = b.updatedAt ?? b.createdDate;
              return bDate.compareTo(aDate);
            });

            return notifications.isEmpty
                ? Center(
                    child: Text(
                      'No notification found',
                      style: AppTextStyles.cardTitle,
                    ),
                  )
                : Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 5.w),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: ColoredBox(
                            color: AppColors.greyLight.withOpacity(0.5),
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: SizedBox(
                                height: 4.5.h,
                                child: TabBar(
                                  controller: _tabController,
                                  labelColor: Colors.black,
                                  unselectedLabelColor: Colors.black,
                                  indicator: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      10,
                                    ),
                                    color: Colors.white,
                                  ),
                                  padding: EdgeInsets.zero,
                                  labelPadding: EdgeInsets.zero,
                                  unselectedLabelStyle:
                                      AppTextStyles.cardTitle.copyWith(
                                    fontSize: 12.rf,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.grey.shade500,
                                  ),
                                  labelStyle: AppTextStyles.cardTitle.copyWith(
                                    fontSize: 12.rf,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  tabs: const [
                                    Tab(
                                      text: 'All',
                                    ),
                                    Tab(
                                      text: 'Notice',
                                    ),
                                    Tab(
                                      text: 'Invites',
                                    ),
                                    Tab(
                                      text: 'Complaint',
                                    )
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      1.sH(),
                      1.sH(),
                      Expanded(
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            NotificationList(notifications: notifications),
                            NotificationList(
                              notifications: notifications
                                  .where((element) =>
                                      element.notificationType ==
                                      NotificationType.notice.name)
                                  .toList(),
                            ),
                            NotificationList(
                              notifications: notifications
                                  .where((element) =>
                                      element.notificationType ==
                                      NotificationType.invitation.name)
                                  .toList(),
                            ),
                            NotificationList(
                              notifications: notifications
                                  .where((element) =>
                                      element.notificationType ==
                                      NotificationType.complaint.name)
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
          } else if (snapshot.hasError) {
            return Text('ERROR ${snapshot.error}');
          } else {
            return const LoadingTileWidget();
          }
        }),
      ),
    );
  }
}

NotificationType notificationTypeFromString(String type) {
  if (type == NotificationType.notice.name) {
    return NotificationType.notice;
  } else if (type == NotificationType.complaint.name) {
    return NotificationType.complaint;
  } else if (type == NotificationType.poll.name) {
    return NotificationType.poll;
  } else if (type == NotificationType.meeting.name) {
    return NotificationType.meeting;
  } else if (type == NotificationType.admin.name) {
    return NotificationType.admin;
  } else if (type == NotificationType.feature.name) {
    return NotificationType.feature;
  } else {
    return NotificationType.invitation;
  }
}

Widget leadingNotification(NotificationType notificationType, bool isAdmin) {
  Widget leading = const SizedBox();
  switch (notificationType) {
    case NotificationType.notice:
      {
        leading = isAdmin
            ? Image.asset(
                AppAssets.adminNotificationBell,
                fit: BoxFit.cover,
                scale: 2,
                // ignore: deprecated_member_use
              )
            : Container(
                height: 40,
                width: 40,
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFFE4FFFC),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary,
                  ),
                ),
                child: SvgPicture.asset(
                  AppAssets.notification,
                  // ignore: deprecated_member_use
                  color: AppColors.primary,
                ),
              );
      }
    case NotificationType.invitation:
      {
        leading = Container(
          height: 40,
          width: 40,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F4FF),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.purple,
            ),
          ),
          child: SvgPicture.asset(
            AppAssets.addEstate,
            // ignore: deprecated_member_use
            color: AppColors.purple,
          ),
        );
      }
    case NotificationType.meeting:
      {
        leading = Container(
          height: 40,
          width: 40,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: const Color(0xFFFDE3E3),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.error,
            ),
          ),
          child: SvgPicture.asset(
            AppAssets.residents,
            // ignore: deprecated_member_use
            color: AppColors.error,
          ),
        );
      }
    case NotificationType.poll:
      {
        leading = Container(
          height: 40,
          width: 40,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFF4F8FF),
            border: Border.all(
              color: Colors.blue.shade600,
            ),
          ),
          child: SvgPicture.asset(
            AppAssets.poll,

            // ignore: deprecated_member_use
            color: Colors.blue.shade600,
          ),
        );
      }

    case NotificationType.complaint:
      leading = Container(
        height: 40,
        width: 40,
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFFF4),
          shape: BoxShape.circle,
          border: Border.all(
            color: const Color(0xFF34D719),
          ),
        ),
        child: SvgPicture.asset(
          AppAssets.complaints,
          color: const Color(0xFF34D719),
        ),
      );
    case NotificationType.admin:
      {
        leading = Container(
          height: 40,
          width: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFE4FFFC),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.greyLight,
            ),
          ),
          child: Image.asset(
            AppAssets.adminNotificationBell,
            fit: BoxFit.cover,
            // ignore: deprecated_member_use
          ),
        );
      }
    case NotificationType.feature:
      {
        leading = Container(
          height: 40,
          width: 40,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.green,
            ),
          ),
          child: const Icon(
            Icons.settings,
            color: Colors.green,
            size: 20,
          ),
        );
      }
    // Payment-related notification types
    case NotificationType.paymentDue:
    case NotificationType.graceStarted:
    case NotificationType.restrictionApplied:
    case NotificationType.duesChanged:
    case NotificationType.newMandatoryBill:
      {
        leading = Container(
          height: 40,
          width: 40,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: Colors.orange.shade50,
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.orange,
            ),
          ),
          child: const Icon(
            Icons.payment,
            color: Colors.orange,
            size: 20,
          ),
        );
      }
  }
  return leading;
}
