import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/modules/invitations/controller/invitation_controller.dart';
import 'package:filter_housing_management_app/src/modules/invitations/state/invitation_state.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/one_time_invite.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/modules/invitations/view/multiple_invite_screen.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';

class CreateInvitationScreen extends ConsumerStatefulWidget {
  const CreateInvitationScreen({super.key});

  @override
  ConsumerState<CreateInvitationScreen> createState() =>
      _CreateInvitationScreenState();
}

class _CreateInvitationScreenState extends ConsumerState<CreateInvitationScreen>
    with TickerProviderStateMixin {
  late TabController controller;
  bool multipleUpload = false;

  @override
  void initState() {
    controller = TabController(length: 2, vsync: this);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final inviteState = ref.watch(invitationControllerProvider);
    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: Text('Create invite', style: AppTextStyles.appBarTitle),
          ),
          body: SafeArea(
            child: FeatureAccessGuard(
              feature: FeatureName.invitations,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 5.w),
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          height: 4.5.h,
                          decoration: BoxDecoration(
                            color: AppColors.greyLight.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                                child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  multipleUpload = false;
                                  controller.animateTo(
                                    0,
                                    duration: const Duration(seconds: 1),
                                  );
                                });
                              },
                              child: Container(
                                margin: EdgeInsets.only(left: 1.w),
                                height: 3.5.h,
                                decoration: BoxDecoration(
                                    color: multipleUpload
                                        ? Colors.transparent
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(4)),
                                child: Center(
                                  child: Text(
                                    'One Time',
                                    style: AppTextStyles.cardTitle.copyWith(
                                      // fontSize: 9.sp,
                                      fontWeight: multipleUpload
                                          ? FontWeight.w400
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            )),
                            Expanded(
                                child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  multipleUpload = true;
                                  controller.animateTo(
                                    1,
                                    duration: const Duration(seconds: 1),
                                  );
                                });
                              },
                              child: Container(
                                margin: EdgeInsets.only(left: 1.w),
                                height: 3.5.h,
                                decoration: BoxDecoration(
                                    color: !multipleUpload
                                        ? Colors.transparent
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(4)),
                                child: Center(
                                  child: Text(
                                    'Multiple',
                                    style: AppTextStyles.cardTitle.copyWith(
                                      // fontSize: 9.sp,
                                      fontWeight: !multipleUpload
                                          ? FontWeight.w200
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            )),
                          ],
                        )
                      ],
                    ),
                    1.sH(),
                    Expanded(
                      child: TabBarView(
                        physics: const NeverScrollableScrollPhysics(),
                        controller: controller,
                        children: const [
                          OneTimeInvite(),
                          MultipleInviteScreen(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Visibility(
          visible: inviteState.invitationLoadingState ==
              InvitationLoadingState.loading,
          child: const LoadingWidget(),
        )
      ],
    );
  }
}
