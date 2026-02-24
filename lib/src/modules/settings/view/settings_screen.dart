import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';

import 'package:filter_housing_management_app/src/modules/auth/controller/auth_controller.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/settings/controller/settings_controller.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/account_information.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/delete_account_screen.dart';
import 'package:filter_housing_management_app/src/modules/settings/view/edit_password_screen.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sizer/sizer.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../common/widgets/loading_widget.dart';
import '../../auth/state/auth_state.dart';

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
          appBar: AppBar(
            title: Text('Settings', style: AppTextStyles.appBarTitle),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              child: Column(
                children: [
                  StreamBuilder(
                      stream: settingsController.residentStream,
                      builder: (context, snapshot) {
                        if (snapshot.hasData) {
                          EstateUser user = EstateUser.fromMap(
                            snapshot.data!.docs.first.data()
                                as Map<String, dynamic>,
                          );

                          return Column(
                            children: [
                              Center(
                                child: ClipOval(
                                  child: SizedBox(
                                    height: 12.h,
                                    width: 12.h,
                                    child: user.imageUrl.isNotEmpty
                                        ? CachedNetworkImage(
                                            imageUrl: user.imageUrl,
                                            fit: BoxFit.cover,
                                            placeholder: (context, url) =>
                                                const LoadingImage(),
                                            errorWidget:
                                                (context, url, error) =>
                                                    const Icon(Icons.error),
                                          )
                                        : Container(
                                            color: Colors.grey.shade300,
                                          ),
                                  ),
                                ),
                              ),
                              3.sH(),
                              Text(
                                user.name,
                                style: AppTextStyles.cardTitle,
                                textAlign: TextAlign.center,
                              ),
                              1.sH(),
                              Text(
                                ' ${user.address}',
                                style: AppTextStyles.smallLabel.copyWith(
                                  color: Colors.grey.shade600,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          );
                        }
                        return Column(
                          children: [
                            Center(
                              child: Shimmer.fromColors(
                                highlightColor: Colors.grey.shade100,
                                baseColor: Colors.grey.shade300,
                                child: ClipOval(
                                  child: SizedBox(
                                    height: 12.h,
                                    width: 12.h,
                                    child: Container(color: Colors.red),
                                  ),
                                ),
                              ),
                            ),
                            3.sH(),
                            Shimmer.fromColors(
                              highlightColor: Colors.grey.shade100,
                              baseColor: Colors.grey.shade300,
                              child: SizedBox(
                                height: 20,
                                width: 50.w,
                                child: const Card(
                                  color: Colors.red,
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                  5.sH(),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      color: AppColors.white,
                      boxShadow: const [
                        BoxShadow(
                            color: Colors.black12,
                            blurRadius: 15,
                            spreadRadius: 10,
                            offset: Offset(0, 10))
                      ],
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => AccountInformationDetails(
                                  user: ref.read(userProvider).user.value!,
                                ),
                              ),
                            );
                          },
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.grey.shade300,
                            ),
                            child: Icon(
                              Icons.person,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          title: Text(
                            'Account Information',
                            style: AppTextStyles.cardTitle,
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                          ),
                        ),
                        const DividerWidget(),
                        ListTile(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => ChangePasswordScreen(
                                    // user: ref.read(userProvider).user.value!,
                                    ),
                              ),
                            );
                          },
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.grey.shade300,
                            ),
                            child: Icon(
                              Icons.key,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          title: Text(
                            'Change Password',
                            style: AppTextStyles.cardTitle,
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                          ),
                        ),
                        const DividerWidget(),
                        ListTile(
                          onTap: () {
                            // Navigator.of(context).push(
                            //   MaterialPageRoute(
                            //     builder: (context) => ChangePasswordScreen(
                            //       user: ref.read(userProvider).user.value!,
                            //     ),
                            //   ),
                            // );
                          },
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.grey.shade300,
                            ),
                            child: Icon(
                              Icons.call,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          title: Text(
                            'Emergency Lines',
                            style: AppTextStyles.cardTitle,
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                          ),
                        ),
                        const DividerWidget(),
                        ListTile(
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
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.grey.shade300,
                            ),
                            child: Icon(
                              Icons.star,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          title: Text(
                            'Rate Us',
                            style: AppTextStyles.cardTitle,
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                          ),
                        ),
                        const DividerWidget(),
                        ListTile(
                          onTap: () {
                            authNotifier.signOut(ref).then(
                                  (value) => context.go(AppRoutes.login),
                                );
                          },
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.grey.shade300,
                            ),
                            child: Icon(
                              Icons.exit_to_app,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          title: Text(
                            'Log out',
                            style: AppTextStyles.cardTitle,
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                          ),
                        ),
                        const DividerWidget(),
                        ListTile(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) =>
                                    const DeleteAccountScreen(),
                              ),
                            );
                          },
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.red.shade50,
                            ),
                            child: Icon(
                              Icons.delete_forever,
                              color: Colors.red.shade400,
                            ),
                          ),
                          title: Text(
                            'Delete Account',
                            style: AppTextStyles.cardTitle.copyWith(
                              color: Colors.red,
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: Colors.red.shade300,
                          ),
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
        authState.loadingState == AuthLoadingState.loading
            ? const LoadingWidget()
            : const SizedBox()
      ],
    );
  }
}

class DividerWidget extends StatelessWidget {
  const DividerWidget({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Divider(
        height: 10,
        color: Colors.grey.shade300,
      ),
    );
  }
}
