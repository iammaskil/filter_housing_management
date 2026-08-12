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
import 'package:filter_housing_management_app/src/modules/settings/view/delete_account_screen.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/edit_password_screen.dart';
import 'package:filter_housing_management_app/src/modules/terms/view/terms_of_service_screen.dart';
import 'package:filter_housing_management_app/src/common/services/biometric_service.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sizer/sizer.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../common/widgets/loading_widget.dart';
import '../../auth/state/auth_state.dart';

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
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 5.w),
              child: Column(
                children: [
                  SizedBox(height: 2.h),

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

                  SizedBox(height: 3.h),
                                    SizedBox(height: 3.h),

                  // ── General settings ──────────────────────────
                  SectionLabel(title: 'ACCOUNT'),
                  SizedBox(height: 1.2.h),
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
                      const _SettingsToggleItem(
                        icon: Icons.fingerprint_rounded,
                        label: 'Biometric Login',
                      ),
                      _SettingsItem(
                        icon: Icons.call_outlined,
                        label: 'Emergency Lines',
                        onTap: () {
                          // Navigator.of(context).push(...)
                        },
                      ),
                    ],
                  ),

                  SizedBox(height: 2.h),

                  // ── More section ──────────────────────────────
                  SectionLabel(title: 'MORE'),
                  SizedBox(height: 1.2.h),
                  _SettingsCard(
                    items: [
                      _SettingsItem(
                        icon: Icons.gavel_rounded,
                        label: 'Terms of Service & Privacy Policy',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const TermsOfServiceScreen(isReadOnly: true),
                          ),
                        ),
                      ),
                      _SettingsItem(
                        icon: Icons.star_outline_rounded,
                        label: 'Rate Us',
                        onTap: () async {
                          final launchString =
                              Uri.parse('https://filterems.com');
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

                  SizedBox(height: 2.h),

                  // ── Danger zone ───────────────────────────────
                  SectionLabel(title: 'SESSION'),
                  SizedBox(height: 1.2.h),
                  _SettingsCard(
                    items: [
                      _SettingsItem(
                        icon: Icons.logout_rounded,
                        label: 'Log Out',
                        onTap: () => authNotifier.signOut(ref).then(
                              (_) => context.go(AppRoutes.login),
                            ),
                      ),
                      _SettingsItem(
                        icon: Icons.delete_forever_rounded,
                        label: 'Delete Account',
                        isDestructive: true,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const DeleteAccountScreen()),
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 6.h),
                ],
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

class _ProfileHeader extends StatelessWidget {
  final EstateUser user;
  const _ProfileHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 2.5.h, horizontal: 4.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        //
      ),
      child: Column(
        children: [
          // Avatar
          Container(
            width: 12.h,
            height: 12.h,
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
          SizedBox(height: 1.5.h),
          Text(
            user.name,
            style: TextStyle(
                fontSize: 12.rf,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.2),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 0.5.h),
          Text(
            user.address,
            style: TextStyle(
                fontSize: 10.rf,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
          ),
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
      child: Icon(Icons.person_rounded, size: 10.w, color: AppColors.teal),
    );
  }
}

class _ProfileHeaderShimmer extends StatelessWidget {
  const _ProfileHeaderShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 2.5.h, horizontal: 4.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        //
      ),
      child: Column(
        children: [
          Shimmer.fromColors(
            baseColor: Colors.grey.shade200,
            highlightColor: Colors.grey.shade50,
            child: Container(
                width: 12.h,
                height: 12.h,
                decoration: const BoxDecoration(
                    color: Colors.white, shape: BoxShape.circle)),
          ),
          SizedBox(height: 1.5.h),
          Shimmer.fromColors(
            baseColor: Colors.grey.shade200,
            highlightColor: Colors.grey.shade50,
            child: Container(
                height: 16,
                width: 40.w,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8))),
          ),
          SizedBox(height: 0.8.h),
          Shimmer.fromColors(
            baseColor: Colors.grey.shade200,
            highlightColor: Colors.grey.shade50,
            child: Container(
                height: 12,
                width: 28.w,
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
        //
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
                  indent: 16.w,
                  endIndent: 4.w,
                  color: AppColors.border),
          ],
        ],
      ),
    );
  }
}

class _SettingsItem extends StatelessWidget {
  final IconData icon;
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
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
        child: Row(
          children: [
            // Icon bubble
            Container(
              width: 9.w,
              height: 9.w,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 4.5.w),
            ),
            SizedBox(width: 3.5.w),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 12.rf,
                      fontWeight: FontWeight.w600,
                      color: textColor)),
            ),
            Icon(Icons.chevron_right_rounded,
                color: isDestructive
                    ? AppColors.statusError.withOpacity(0.5)
                    : AppColors.textMuted,
                size: 5.w),
          ],
        ),
      ),
    );
  }
}

class _SettingsToggleItem extends ConsumerStatefulWidget {
  final IconData icon;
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
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 0.5.h),
      child: Row(
        children: [
          Container(
            width: 9.w,
            height: 9.w,
            decoration: BoxDecoration(
                color: AppColors.tealLight, shape: BoxShape.circle),
            child: Icon(widget.icon, color: AppColors.teal, size: 4.5.w),
          ),
          SizedBox(width: 3.5.w),
          Expanded(
            child: Text(
              widget.label,
              style: TextStyle(
                  fontSize: 12.rf,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary),
            ),
          ),
          Switch(
            value: isEnabled,
            activeColor: AppColors.teal,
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
