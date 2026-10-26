// ignore_for_file: avoid_print
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';
import 'package:filter_housing_management_app/src/modules/auth/controller/auth_controller.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/settings_controller.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/account_information.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/edit_password_screen.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/facility_rules_screen.dart';
import 'package:filter_housing_management_app/src/modules/terms/view/terms_of_service_screen.dart';
import 'package:filter_housing_management_app/src/common/services/biometric_service.dart';
import 'package:filter_housing_management_app/src/common/services/passcode_service.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/passcode/passcode_landing_screen.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/passcode/passcode_verify_gate_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/state/payment_state.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/property_details_screen.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../common/widgets/loading_widget.dart';
import '../../auth/state/auth_state.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_switch.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authNotifier = ref.read(authControllerProvider.notifier);
    final authState = ref.watch(authControllerProvider);
    final settingsController = ref.read(settingsControllerProvider.notifier);

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.bgBase,
          appBar: CustomAppBar(
            title: 'SETTINGS',
            subtitle: 'Manage your account',
            onBackPressed: () => Navigator.pop(context),
          ),
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),

                      // ── Profile header ────────────────────────────
                      StreamBuilder(
                        stream: settingsController.residentStream,
                        builder: (context, snapshot) {
                          if (snapshot.hasData) {
                            final user = EstateUser.fromMap(
                              snapshot.data!.docs.first.data()
                                  as Map<String, dynamic>,
                            );
                            return _ProfileHeader(user: user);
                          }
                          return const _ProfileHeaderShimmer();
                        },
                      ),

                      const SizedBox(height: 24),

                      // ── General settings ──────────────────────────
                      const SectionLabel(title: 'ACCOUNT'),
                      const SizedBox(height: 10),
                      _SettingsCard(
                        items: [
                          _SettingsItem(
                            icon: Icons.person_outline_rounded,
                            label: 'Account Information',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => AccountInformationDetails(
                                  user: ref.read(userProvider).user.value!,
                                ),
                              ),
                            ),
                          ),
                          _SettingsItem(
                            icon: Icons.lock_outline_rounded,
                            label: 'Change Password',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => ChangePasswordScreen()),
                            ),
                          ),
                          _SettingsItem(
                            icon: Icons.pin_outlined,
                            label: 'Passcode Lock',
                            onTap: () async {
                              final service = ref.read(passcodeServiceProvider);
                              final isEnabled = await service.isPasscodeEnabled();
                              if (!context.mounted) return;
                              if (isEnabled) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const PasscodeVerifyGateScreen(),
                                  ),
                                );
                              } else {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const PasscodeLandingScreen(),
                                  ),
                                );
                              }
                            },
                          ),
                          if (ref
                                  .watch(estateProvider)
                                  .estate
                                  .valueOrNull
                                  ?.isAutomatedPayments ??
                              false)
                            _SettingsItem(
                              icon: Icons.home_work_outlined,
                              label: 'Property Details',
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const PropertyDetailsScreen(),
                                ),
                              ),
                            ),
                          _SettingsItem(
                            icon: Icons.rule_rounded,
                            label: 'Facility Rules',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const FacilityRulesScreen(),
                              ),
                            ),
                          ),
                          _SettingsItem(
                            icon: Icons.call_outlined,
                            label: 'Estate Contact',
                            onTap: () {
                              final estate =
                                  ref.read(estateProvider).estate.valueOrNull;
                              if (estate != null) {
                                showModalBottomSheet(
                                  context: context,
                                  backgroundColor: Colors.transparent,
                                  isScrollControlled: true,
                                  constraints: const BoxConstraints(maxWidth: 540),
                                  builder: (context) {
                                    return Container(
                                      padding: EdgeInsets.fromLTRB(
                                          16,
                                          16,
                                          16,
                                          MediaQuery.of(context).padding.bottom +
                                              20),
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.vertical(
                                            top: Radius.circular(28)),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 4,
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade300,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                          const SizedBox(height: 20),
                                          Container(
                                            width: 56,
                                            height: 56,
                                            decoration: BoxDecoration(
                                              color: AppColors.teal
                                                  .withValues(alpha: 0.1),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(Icons.support_agent_rounded,
                                                color: AppColors.teal, size: 28),
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            'Estate Support',
                                            style: TextStyle(
                                              fontSize: 15.rf,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Tap a contact method below to reach management',
                                            style: TextStyle(
                                              fontSize: 11.rf,
                                              color: AppColors.textSecondary,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                          const SizedBox(height: 20),
                                          Builder(
                                            builder: (context) {
                                              final displayEmail =
                                                  estate.useNormalContactDetails
                                                      ? estate.email
                                                      : estate.contactEmail;
                                              final displayPhone =
                                                  estate.useNormalContactDetails
                                                      ? estate.phoneNumber
                                                      : estate.contactPhone;

                                              final hasEmail = displayEmail !=
                                                      null &&
                                                  displayEmail.trim().isNotEmpty;
                                              final hasPhone = displayPhone !=
                                                      null &&
                                                  displayPhone.trim().isNotEmpty;

                                              if (!hasEmail && !hasPhone) {
                                                return Padding(
                                                  padding: const EdgeInsets.symmetric(
                                                      vertical: 16),
                                                  child: Text(
                                                    'No contact details provided for this estate.',
                                                    style: TextStyle(
                                                        fontSize: 12.rf,
                                                        color: AppColors
                                                            .textSecondary),
                                                  ),
                                                );
                                              }

                                              return Column(
                                                children: [
                                                  if (hasEmail)
                                                    _ContactCard(
                                                      icon: Icons
                                                          .alternate_email_rounded,
                                                      label: 'Email Support',
                                                      value: displayEmail.trim(),
                                                      actionIcon:
                                                          Icons.open_in_new_rounded,
                                                      onTap: () => launchUrl(Uri.parse(
                                                          'mailto:${displayEmail.trim()}')),
                                                    ),
                                                  if (hasEmail && hasPhone)
                                                    const SizedBox(height: 12),
                                                  if (hasPhone)
                                                    _ContactCard(
                                                      icon: Icons
                                                          .phone_in_talk_rounded,
                                                      label: 'Phone Support',
                                                      value: displayPhone.trim(),
                                                      actionIcon: estate
                                                              .isContactPhoneWhatsApp
                                                          ? Icons
                                                              .chat_bubble_outline_rounded
                                                          : Icons.call_rounded,
                                                      onTap: () {
                                                        if (estate
                                                            .isContactPhoneWhatsApp) {
                                                          showModalBottomSheet(
                                                            context: context,
                                                            backgroundColor:
                                                                Colors.white,
                                                            constraints: const BoxConstraints(maxWidth: 540),
                                                            shape:
                                                                const RoundedRectangleBorder(
                                                              borderRadius:
                                                                  BorderRadius.vertical(
                                                                      top: Radius
                                                                          .circular(
                                                                              24)),
                                                            ),
                                                            builder: (ctx) {
                                                              return SafeArea(
                                                                child: Padding(
                                                                  padding: const EdgeInsets
                                                                      .symmetric(
                                                                          horizontal:
                                                                              16,
                                                                          vertical:
                                                                              16),
                                                                  child: Column(
                                                                    mainAxisSize:
                                                                        MainAxisSize
                                                                            .min,
                                                                    children: [
                                                                      Container(
                                                                        width: 40,
                                                                        height: 4,
                                                                        decoration:
                                                                            BoxDecoration(
                                                                          color: Colors
                                                                              .grey
                                                                              .shade300,
                                                                          borderRadius:
                                                                              BorderRadius.circular(
                                                                                  10),
                                                                        ),
                                                                      ),
                                                                      const SizedBox(height: 16),
                                                                      ListTile(
                                                                        shape: RoundedRectangleBorder(
                                                                            borderRadius:
                                                                                BorderRadius.circular(14)),
                                                                        tileColor: AppColors
                                                                            .teal
                                                                            .withValues(
                                                                                alpha:
                                                                                    0.06),
                                                                        leading: Icon(
                                                                            Icons
                                                                                .phone_rounded,
                                                                            color: AppColors
                                                                                .teal),
                                                                        title: const Text(
                                                                            'Call Number',
                                                                            style: TextStyle(
                                                                                fontWeight:
                                                                                    FontWeight.w700)),
                                                                        subtitle: Text(
                                                                            displayPhone
                                                                                .trim(),
                                                                            style: TextStyle(
                                                                                fontSize:
                                                                                    11.rf)),
                                                                        trailing: const Icon(
                                                                            Icons
                                                                                .arrow_forward_ios_rounded,
                                                                            size:
                                                                                14),
                                                                        onTap: () {
                                                                          Navigator
                                                                              .pop(
                                                                                  ctx);
                                                                          launchUrl(
                                                                              Uri.parse(
                                                                                  'tel:${displayPhone.trim()}'));
                                                                        },
                                                                      ),
                                                                      const SizedBox(height: 8),
                                                                      ListTile(
                                                                        shape: RoundedRectangleBorder(
                                                                            borderRadius:
                                                                                BorderRadius.circular(14)),
                                                                        tileColor: const Color(
                                                                                0xFF25D366)
                                                                            .withValues(
                                                                                alpha:
                                                                                    0.08),
                                                                        leading: const FaIcon(
                                                                            FontAwesomeIcons
                                                                                .whatsapp,
                                                                            color: Color(
                                                                                0xFF25D366)),
                                                                        title: const Text(
                                                                            'Chat on WhatsApp',
                                                                            style: TextStyle(
                                                                                fontWeight:
                                                                                    FontWeight.w700)),
                                                                        subtitle:
                                                                            const Text(
                                                                                'Instant chat with estate desk'),
                                                                        trailing: const Icon(
                                                                            Icons
                                                                                .arrow_forward_ios_rounded,
                                                                            size:
                                                                                14),
                                                                        onTap: () {
                                                                          Navigator
                                                                              .pop(
                                                                                  ctx);
                                                                          String cleanNumber = displayPhone
                                                                              .trim()
                                                                              .replaceAll(
                                                                                  RegExp(r'[^\d+]'),
                                                                                  '');
                                                                          if (cleanNumber
                                                                              .startsWith(
                                                                                  '+')) {
                                                                            cleanNumber =
                                                                                cleanNumber.substring(1);
                                                                          } else if (cleanNumber.startsWith(
                                                                                  '0') &&
                                                                              cleanNumber.length ==
                                                                                  11) {
                                                                            cleanNumber =
                                                                                '234${cleanNumber.substring(1)}';
                                                                          }
                                                                          launchUrl(
                                                                              Uri.parse(
                                                                                  'https://wa.me/$cleanNumber'));
                                                                        },
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ),
                                                              );
                                                            },
                                                          );
                                                        } else {
                                                          launchUrl(Uri.parse(
                                                              'tel:${displayPhone.trim()}'));
                                                        }
                                                      },
                                                    ),
                                                ],
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12)),
                                    content: const Text(
                                        'Estate details not available yet.'),
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // ── More section ──────────────────────────────
                      const SectionLabel(title: 'MORE'),
                      const SizedBox(height: 10),
                      _SettingsCard(
                        items: [
                          _SettingsItem(
                            icon: Icons.gavel_rounded,
                            label: 'Terms of Service & Privacy Policy',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const TermsOfServiceScreen(isReadOnly: true),
                              ),
                            ),
                          ),
                          _SettingsItem(
                            icon: Icons.star_outline_rounded,
                            label: 'Rate Us',
                            onTap: () async {
                              final launchString =
                                  Uri.parse('https://filter.com.ng');
                              try {
                                if (!await canLaunchUrl(launchString)) {
                                  await launchUrl(launchString);
                                }
                              } catch (e) {
                                print(e);
                              }
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // ── Danger zone ───────────────────────────────
                      const SectionLabel(title: 'SESSION'),
                      const SizedBox(height: 10),
                      _SettingsCard(
                        items: [
                          _SettingsItem(
                            icon: Icons.logout_rounded,
                            label: 'Log Out',
                            isDestructive: true,
                            onTap: () => authNotifier.signOut(),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),
                      const _ContactUsFooter(),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        // ── Loading overlay ───────────────────────────────────────
        if (authState.loadingState == AuthLoadingState.loading)
          const LoadingWidget(),
      ],
    );
  }
}

// ── Profile Header ─────────────────────────────────────────────────────────────

class _ProfileHeader extends ConsumerWidget {
  final EstateUser user;
  const _ProfileHeader({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(myHousingPlanProvider);
    final planName = planAsync.valueOrNull?.planName ?? 'Loading plan...';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Avatar
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.teal, width: 2.5),
            ),
            child: ClipOval(
              child: user.imageUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: user.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const LoadingImage(),
                      errorWidget: (_, __, ___) => _AvatarFallback(),
                    )
                  : _AvatarFallback(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            user.name,
            style: TextStyle(
                fontSize: 15.rf,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.2),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            user.address,
            style: TextStyle(
                fontSize: 10.rf,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
          ),
          if (planAsync.hasValue && planAsync.valueOrNull != null) ...[
            const SizedBox(height: 6),
            Text(
              planName,
              style: TextStyle(
                  fontSize: 10.rf,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.tealLight,
      child: Icon(Icons.person_rounded, size: 40, color: AppColors.teal),
    );
  }
}

class _ProfileHeaderShimmer extends StatelessWidget {
  const _ProfileHeaderShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Shimmer.fromColors(
            baseColor: Colors.grey.shade200,
            highlightColor: Colors.grey.shade50,
            child: Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                    color: Colors.white, shape: BoxShape.circle)),
          ),
          const SizedBox(height: 12),
          Shimmer.fromColors(
            baseColor: Colors.grey.shade200,
            highlightColor: Colors.grey.shade50,
            child: Container(
                height: 16,
                width: 160,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8))),
          ),
          const SizedBox(height: 6),
          Shimmer.fromColors(
            baseColor: Colors.grey.shade200,
            highlightColor: Colors.grey.shade50,
            child: Container(
                height: 12,
                width: 112,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6))),
          ),
        ],
      ),
    );
  }
}

// ── Settings Card ──────────────────────────────────────────────────────────────

class _SettingsCard extends StatelessWidget {
  final List<Widget> items;
  const _SettingsCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            items[i],
            if (i != items.length - 1)
              Divider(
                  height: 1,
                  thickness: 1,
                  indent: 64,
                  endIndent: 16,
                  color: AppColors.border),
          ],
        ],
      ),
    );
  }
}

class _SettingsItem extends StatelessWidget {
  final dynamic icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const _SettingsItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final iconBg =
        isDestructive ? AppColors.statusErrorLight : AppColors.tealLight;
    final iconColor = isDestructive ? AppColors.statusError : AppColors.teal;
    final textColor =
        isDestructive ? AppColors.statusError : AppColors.textPrimary;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Icon bubble
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 12.5.rf,
                      fontWeight: FontWeight.w600,
                      color: textColor)),
            ),
            Icon(Icons.chevron_right_rounded,
                color: isDestructive
                    ? AppColors.statusError.withValues(alpha: 0.5)
                    : AppColors.textMuted,
                size: 20),
          ],
        ),
      ),
    );
  }
}

class _SettingsToggleItem extends ConsumerStatefulWidget {
  final dynamic icon;
  final String label;

  const _SettingsToggleItem({required this.icon, required this.label});

  @override
  ConsumerState<_SettingsToggleItem> createState() =>
      _SettingsToggleItemState();
}

class _SettingsToggleItemState extends ConsumerState<_SettingsToggleItem> {
  bool isEnabled = false;
  bool visible = false;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  void visibility() {
    setState(() {
      visible = !visible;
    });
  }

  Future<void> _checkStatus() async {
    final service = ref.read(biometricServiceProvider);
    final enabled = await service.isBiometricEnabled();
    if (mounted) setState(() => isEnabled = enabled);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
                color: AppColors.tealLight, shape: BoxShape.circle),
            child: Icon(widget.icon, color: AppColors.teal, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              widget.label,
              style: TextStyle(
                  fontSize: 12.5.rf,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary),
            ),
          ),
          CustomSwitch(
            value: isEnabled,
            onChanged: (val) async {
              final service = ref.read(biometricServiceProvider);
              if (val) {
                final success = await service.enableBiometrics();
                if (success && mounted) setState(() => isEnabled = true);
              } else {
                await service.disableBiometrics();
                if (mounted) setState(() => isEnabled = false);
              }
            },
          ),
        ],
      ),
    );
  }
}

// ── Contact Us Footer ────────────────────────────────────────────────────────
class _ContactUsFooter extends StatefulWidget {
  const _ContactUsFooter();

  @override
  State<_ContactUsFooter> createState() => _ContactUsFooterState();
}

class _ContactUsFooterState extends State<_ContactUsFooter> {
  Map<String, dynamic> _supportConfig = {};
  bool _isLoading = true;
  String _appVersion = 'v1.0.0';

  @override
  void initState() {
    super.initState();
    _fetchConfig();
  }

  Future<void> _fetchConfig() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      _appVersion = 'v${packageInfo.version} (${packageInfo.buildNumber})';

      final doc = await FirebaseFirestore.instance
          .collection('system_settings')
          .doc('platform_support')
          .get();
      if (doc.exists && doc.data() != null) {
        setState(() {
          _supportConfig = doc.data()!;
        });
      }
    } catch (e) {
      debugPrint('Error fetching support config: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: LoadingWidget.small(
            color: AppColors.primary,
            size: 14.0,
          ),
        ),
      );
    }

    final facebook = _supportConfig['facebook'] as String?;
    final whatsapp = _supportConfig['whatsapp'] as String?;
    final email = _supportConfig['email'] as String?;
    final instagram = _supportConfig['instagram'] as String?;
    final tiktok = _supportConfig['tiktok'] as String?;
    final twitter = _supportConfig['twitter'] as String?;
    final version = _appVersion;

    final hasAnyLink = [facebook, whatsapp, email, instagram, tiktok, twitter]
        .any((link) => link != null && link.isNotEmpty);

    return Column(
      children: [
        if (hasAnyLink) ...[
          Text(
            'Contact Support',
            style: TextStyle(
              fontSize: 10.rf,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 8,
            children: [
              if (facebook?.isNotEmpty ?? false)
                _SocialIcon(
                  icon: FontAwesomeIcons.facebook,
                  color: const Color(0xFF1877F2),
                  onTap: () => launchUrl(Uri.parse(facebook!)),
                ),
              if (instagram?.isNotEmpty ?? false)
                _SocialIcon(
                  icon: FontAwesomeIcons.instagram,
                  color: const Color(0xFFE4405F),
                  onTap: () => launchUrl(Uri.parse(instagram!)),
                ),
              if (twitter?.isNotEmpty ?? false)
                _SocialIcon(
                  icon: FontAwesomeIcons.xTwitter,
                  color: const Color(0xFF1DA1F2),
                  onTap: () => launchUrl(Uri.parse(twitter!)),
                ),
              if (tiktok?.isNotEmpty ?? false)
                _SocialIcon(
                  icon: FontAwesomeIcons.tiktok,
                  color: Colors.black,
                  onTap: () => launchUrl(Uri.parse(tiktok!)),
                ),
              if (whatsapp?.isNotEmpty ?? false)
                _SocialIcon(
                  icon: FontAwesomeIcons.whatsapp,
                  color: const Color(0xFF25D366),
                  onTap: () {
                    String cleanNumber =
                        whatsapp!.replaceAll(RegExp(r'[^\d+]'), '');
                    if (cleanNumber.startsWith('+')) {
                      cleanNumber = cleanNumber.substring(1);
                    } else if (cleanNumber.startsWith('0') &&
                        cleanNumber.length == 11) {
                      cleanNumber = '234${cleanNumber.substring(1)}';
                    }
                    launchUrl(Uri.parse('https://wa.me/$cleanNumber'));
                  },
                ),
              if (email?.isNotEmpty ?? false)
                _SocialIcon(
                  icon: Icons.email_rounded,
                  color: const Color(0xFFEA4335),
                  onTap: () => launchUrl(Uri.parse('mailto:$email')),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        Text(
          version,
          style: TextStyle(
            fontSize: 9.rf,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _SocialIcon extends StatelessWidget {
  final dynamic icon;
  final Color color;
  final VoidCallback onTap;

  const _SocialIcon(
      {required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: icon is IconData
            ? Icon(icon as IconData, color: color, size: 20)
            : FaIcon(icon, color: color, size: 20),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final IconData actionIcon;
  final VoidCallback onTap;

  const _ContactCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.actionIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: () {
          Clipboard.setData(ClipboardData(text: value));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Copied "$value" to clipboard'),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.teal, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 10.rf,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 12.5.rf,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Icon(actionIcon, color: AppColors.teal, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
