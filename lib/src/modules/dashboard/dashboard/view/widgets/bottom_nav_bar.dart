import 'package:filter_housing_management_app/src/common/model/panic_model.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/panic/controller/panic_controller.dart';
import 'package:filter_housing_management_app/src/modules/panic/state/panic_state.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import 'package:uuid/uuid.dart';
import '../../../../../common/assets.dart';
import '../../../../../common/colors.dart';
import '../../../../../common/theme/text_style.dart';
import '../../../../../routes/app_routes.dart';

class BottomNavBar extends ConsumerWidget {
  const BottomNavBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final panicNotifier = ref.read(panicControllerProvider.notifier);
    final panicState = ref.watch(panicControllerProvider);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black12, offset: Offset(0, -5), blurRadius: 20)
        ],
      ),
      child: SizedBox(
        height: 70,
        width: double.infinity,
        child: Row(
          children: [
            BottomNavItem(
              active: true,
              asset: AppAssets.home,
              route: AppRoutes.dashboard,
              title: 'Home',
            ),
            BottomNavItem(
              active: false,
              asset: AppAssets.meetingBnb,
              route: AppRoutes.meetings,
              title: 'Meetings',
            ),
            Expanded(
              child: Container(
                padding: EdgeInsets.only(bottom: 2.h, top: 0.8.h),
                color: Colors.white,
                child: InkWell(
                  onTap: () {
                    context.push(AppRoutes.createInvitation);
                  },
                  child: Container(
                    width: double.infinity,
                    height: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.add,
                      color: Colors.white,
                      size: 5.h,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: InkWell(
                onTap: () {
                  _showPanicSliderDialog(
                    context,
                    ref,
                    panicNotifier,
                    panicState,
                  );
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      AppAssets.panic,
                      height: 20,
                      color: AppColors.error,
                    ),
                    0.5.sH(),
                    Text(
                      'Panic',
                      style: AppTextStyles.estateInfoCardText.copyWith(
                        // fontSize: 9.sp,
                        fontWeight: FontWeight.w500,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            BottomNavItem(
              active: false,
              asset: AppAssets.settingsBnb,
              route: AppRoutes.settings,
              title: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

void _showPanicSliderDialog(
  BuildContext context,
  WidgetRef ref,
  PanicController panicNotifier,
  PanicState panicState,
) {
  double sliderValue = 0.0;

  showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            insetPadding: const EdgeInsets.symmetric(horizontal: 20),
            title: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: SvgPicture.asset(
                    AppAssets.panic,
                    height: 5.h,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Confirm Panic Alarm',
                  style: AppTextStyles.headings.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Slide to the right to confirm',
                  style: AppTextStyles.subHeadings.copyWith(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                // Simple Slider
                SliderTheme(
                  data: SliderThemeData(
                    activeTrackColor: AppColors.error,
                    inactiveTrackColor: Colors.grey.shade300,
                    thumbColor: AppColors.error,
                    overlayColor: AppColors.error.withOpacity(0.2),
                    trackHeight: 8,
                    thumbShape: const CustomThumbShape(thumbRadius: 16),
                    overlayShape: RoundSliderOverlayShape(overlayRadius: 24),
                    trackShape: const RoundedRectSliderTrackShape(),
                  ),
                  child: Slider(
                    value: sliderValue,
                    min: 0,
                    max: 100,
                    onChanged: (value) {
                      setState(() {
                        sliderValue = value;
                      });
                      if (value >= 80) {
                        Navigator.pop(context);
                        showToastMessage('Panic Initiated', false);
                        if (panicState.panicLoadingState ==
                            PanicLoadingState.idle) {
                          panicNotifier.createPanic(
                            PanicModel(
                              uid: ref.read(userProvider).user.value!.uid,
                              createdAt: DateTime.now().toString(),
                              panicId: const Uuid().v4(),
                              estateId:
                                  ref.read(userProvider).user.value!.estateId,
                            ),
                            context,
                          );
                        }
                      }
                    },
                  ),
                ),
              ],
            ),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.grey.shade700,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: AppTextStyles.buttonTextStyle.copyWith(
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );
    },
  );
}

class CustomThumbShape extends SliderComponentShape {
  final double thumbRadius;

  const CustomThumbShape({this.thumbRadius = 10});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) {
    return Size.fromRadius(thumbRadius);
  }

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final Canvas canvas = context.canvas;

    final paint = Paint()
      ..color = sliderTheme.thumbColor!
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, thumbRadius, paint);


    // Inner white circle for depth
    canvas.drawCircle(
      center,
      10,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
  }
}

class BottomNavItem extends StatelessWidget {
  final String asset;
  final String route;
  final String title;
  final bool active;
  const BottomNavItem({
    super.key,
    required this.asset,
    required this.route,
    required this.title,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: route == AppRoutes.dashboard ? null : () => context.push(route),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              asset,
              height: 20,
            ),
            0.5.sH(),
            Text(
              title,
              style: AppTextStyles.estateInfoCardText.copyWith(
                // fontSize: 9.sp,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.primary : AppColors.textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
