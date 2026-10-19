import 'package:filter_housing_management_app/src/modules/access_cards/view/access_cards_main.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/add_complaint.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/complaint_screen.dart';
import 'package:filter_housing_management_app/src/modules/dashboard/dashboard/view/dashboard_screen.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/create_invitation_screen.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/invitation_screen.dart';
import 'package:filter_housing_management_app/src/modules/meetings/view/meeting_screen.dart';
import 'package:filter_housing_management_app/src/modules/notifications/views/notification_screen.dart';
import 'package:filter_housing_management_app/src/modules/onboarding/view/onboarding_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/view/resident_bills_screen.dart';
import 'package:filter_housing_management_app/src/modules/polls/view/poll_screen.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/forget_password_screen.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/settings_screen.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/view/widget/add_dependent_screen.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/view/widget/card_detail_view.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/view/widget/card_request_view.dart';
import 'package:filter_housing_management_app/src/modules/splash/view/force_update_screen.dart';
import 'package:filter_housing_management_app/src/modules/splash/view/splash_screen.dart';
import 'package:filter_housing_management_app/src/modules/terms/view/welcome_terms_screen.dart';
import 'package:filter_housing_management_app/src/modules/unit/view/my_unit_screen.dart';
import 'package:filter_housing_management_app/src/modules/auth/view/device_challenge_wait_screen.dart';
import 'package:filter_housing_management_app/src/modules/auth/view/device_approval_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../modules/auth/view/login_screen.dart';

const _splash = '/splash';
const _login = '/login';
const _welcomeTerms = '/welcome-terms';
const _dashboard = '/dashboard';
const _estate = '/estate';
const _editEstate = '/editEstate';
const _addEstate = '/addEstate';
const _uploadEstateImage = '/uploadEstateImage';
const _ads = '/ads';
const _resident = '/resident';
const _addAds = '/addAds';
const _editAds = '/editAds';
const _notification = '/notification';
const _addNotification = '/addNotification';
const _meetings = '/meetings';
const _security = '/security';
const _settings = '/settings';
const _notice = '/notice';
const _createMeetings = '/createMeetings';
const _invitations = '/invitations';
const _createinvitation = '/createInvitations';
const _poll = '/poll';
const _createPoll = '/createPoll';
const _onboarding = '/onboarding';
const _complaints = '/complaints';
const _addComplaints = '/addComplaints';
const _forgetPassword = '/forgetPassword';
const _myUnit = '/myUnit';
const _accessCards = '/access-cards';
const _addDependent = '/add-dependent';
const _payments = '/payments';
const _deviceChallengeWait = '/deviceChallengeWait';
const _deviceApproval = '/deviceApproval';
const _forceUpdate = '/forceUpdate';

abstract class AppRoutes {
  static String get splash => _splash;
  static String get welcomeTerms => _welcomeTerms;
  static String get dashboard => _dashboard;
  static String get deviceChallengeWait => _deviceChallengeWait;
  static String get deviceApproval => _deviceApproval;
  static String get uploadEstateImage => _uploadEstateImage;
  static String get editEstate => _editEstate;
  static String get addEstate => _addEstate;
  static String get login => _login;
  static String get estate => _estate;
  static String get ads => _ads;
  static String get resident => _resident;
  static String get addAds => _addAds;
  static String get editAds => _editAds;
  static String get notifiaction => _notification;
  static String get addNotidfication => _addNotification;
  static String get meetings => _meetings;
  static String get security => _security;
  static String get settings => _settings;
  static String get notice => _notice;
  static String get createMeetings => _createMeetings;
  static String get invitations => _invitations;
  static String get poll => _poll;
  static String get createPoll => _createPoll;
  static String get onboarding => _onboarding;
  static String get createInvitation => _createinvitation;
  static String get complaints => _complaints;
  static String get addComplaints => _addComplaints;
  static String get forgetPassword => _forgetPassword;
  static String get myUnit => _myUnit;
  static String get accessCards => _accessCards;
  static String get addDependent => _addDependent;
  static String get cardDetail => '/card-detail';
  static String get cardRequest => '/card-request';
  static String get payments => _payments;
  static String get forceUpdate => _forceUpdate;
}
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

final router = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: _splash,
  routes: [
    GoRoute(
      path: _splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: _onboarding,
      builder: (conetxt, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: _login,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: _forceUpdate,
      builder: (context, state) => const ForceUpdateScreen(),
    ),
    GoRoute(
      path: _welcomeTerms,
      builder: (context, state) => const WelcomeTermsScreen(),
    ),
    GoRoute(
      path: _dashboard,
      builder: (conetext, state) => const DashboardScreen(),
    ),
    GoRoute(
        path: _notification,
        builder: (conetext, state) {
          bool? sample = state.extra as bool?;
          return NotificationScreen(
            goToNotice: sample,
          );
        }),
    GoRoute(
      path: _meetings,
      builder: (context, state) => const MeetingScreen(),
    ),
    GoRoute(
      path: _poll,
      builder: (context, state) => const PollScreen(),
    ),
    GoRoute(
      path: _invitations,
      builder: (context, state) => const InvitationScreen(),
    ),
    GoRoute(
      path: _createinvitation,
      builder: (context, state) => const CreateInvitationScreen(),
    ),
    GoRoute(
      path: _settings,
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: _complaints,
      builder: (context, state) => const ComplaintScreen(),
    ),
    GoRoute(
      path: _addComplaints,
      builder: (context, state) => const AddComplaintScreen(),
    ),
    GoRoute(
      path: _forgetPassword,
      builder: (context, state) => const ForgotPasswordScreen(
        isLoginScreen: true,
      ),
    ),
    GoRoute(
      path: _myUnit,
      builder: (context, state) => const MyUnitScreen(),
    ),
    GoRoute(
      path: _accessCards,
      builder: (context, state) => const AccessCardsMain(),
    ),
    GoRoute(
      path: _addDependent,
      builder: (context, state) => const AddDependentScreen(),
    ),
    GoRoute(
      path: '/card-detail',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        return CardDetailScreen(
          targetId: extra['targetId'] as String? ?? '',
          targetName: extra['targetName'] as String? ?? 'Unknown',
          targetType: extra['targetType'] as String? ?? 'dependent',
          imageUrl: extra['imageUrl'] as String?,
          requestId: extra['requestId'] as String?,
          isNewRequest: extra['isNewRequest'] as bool? ?? false,
        );
      },
    ),
    GoRoute(
      path: '/card-request',
      builder: (context, state) => const CardRequestScreen(),
    ),
    GoRoute(
      path: _payments,
      builder: (context, state) => const ResidentBillsScreen(),
    ),
    GoRoute(
      path: _deviceChallengeWait,
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        return DeviceChallengeWaitScreen(
          challengeId: extra['challengeId'] as String? ?? '',
          uid: extra['uid'] as String? ?? '',
          estateId: extra['estateId'] as String? ?? '',
          activeDeviceName: extra['activeDeviceName'] as String? ?? '',
          maskedEmail: extra['maskedEmail'] as String? ?? '',
        );
      },
    ),
    GoRoute(
      path: _deviceApproval,
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        return DeviceApprovalScreen(
          challengeId: extra['challengeId'] as String? ?? '',
          requesterDeviceName: extra['requesterDeviceName'] as String? ?? '',
          uid: extra['uid'] as String? ?? '',
        );
      },
    ),
    // ── Resilient Push Notification Aliases ──
    GoRoute(path: '/home', redirect: (_, __) => _dashboard),
    GoRoute(path: '/notifications', redirect: (_, __) => _notification),
    GoRoute(path: _addNotification, redirect: (_, __) => _notification),
    GoRoute(path: '/notice/detail', redirect: (_, __) => _notification),
    GoRoute(path: '/access-log', redirect: (_, __) => _notification),
    GoRoute(path: '/panic_details', redirect: (_, __) => _dashboard),
    GoRoute(path: '/panic', redirect: (_, __) => _dashboard),
    GoRoute(path: '/maintenance', redirect: (_, __) => _dashboard),
  ],
  errorBuilder: (context, state) => const DashboardScreen(),
);
