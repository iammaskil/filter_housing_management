import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/polls/controller/poll_controller.dart';
import 'package:filter_housing_management_app/src/modules/polls/state/poll_state.dart';
import 'package:filter_housing_management_app/src/modules/polls/view/poll_result_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import '../../../common/model/polls.dart';

class PollSelction {
  final String id;
  bool active;
  PollSelction({
    required this.id,
    required this.active,
  });
}

class PollSelectionPage extends ConsumerStatefulWidget {
  final Poll poll;
  const PollSelectionPage({super.key, required this.poll});

  @override
  ConsumerState<PollSelectionPage> createState() => _PollSelectionPageState();
}

class _PollSelectionPageState extends ConsumerState<PollSelectionPage> {
  List<PollSelction> selectedOptions = [];
  late Poll polldata;

  @override
  void initState() {
    polldata = widget.poll;
    for (var element in widget.poll.options) {
      selectedOptions.add(
        PollSelction(id: element.text, active: false),
      );
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final pollNotifier = ref.read(pollControllerProvider.notifier);
    final pollState = ref.read(pollControllerProvider);

    return Stack(
      children: [
        Scaffold(
          backgroundColor: Colors.grey.shade50,
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            title: Text('Vote on Poll', style: AppTextStyles.appBarTitle),
          ),
          body: Column(
            children: [
              // Header Card
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 2.w),
                    Text(
                      'Closes ${widget.poll.createdAt.formatDateExt()}',
                      style: AppTextStyles.hintText.copyWith(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: StreamBuilder(
                  initialData: widget.poll,
                  stream: pollNotifier.pollStream,
                  builder: (context, snapshot) {
                    Poll displayPoll = widget.poll;

                    if (snapshot.hasData && snapshot.data is QuerySnapshot) {
                      QuerySnapshot querySnapshot =
                          snapshot.data as QuerySnapshot;
                      List<Poll> pollList = [];
                      for (var data in querySnapshot.docs) {
                        final poll =
                            Poll.fromMap(data.data() as Map<String, dynamic>);
                        pollList.add(poll);
                      }

                      displayPoll = pollList.firstWhere(
                        (element) => element.id == widget.poll.id,
                        orElse: () => widget.poll,
                      );

                      for (var option in displayPoll.options) {
                        bool optionExists = selectedOptions.any(
                            (selectedOption) =>
                                selectedOption.id == option.text);
                        if (!optionExists) {
                          selectedOptions.add(
                              PollSelction(id: option.text, active: false));
                        }
                      }
                      polldata = displayPoll;
                    }

                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 5.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (displayPoll.imageUrl!.isNotEmpty) ...[
                              3.sH(),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  height: 20.h,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.08),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: CachedNetworkImage(
                                    imageUrl: displayPoll.imageUrl!,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) =>
                                        const LoadingImage(),
                                    errorWidget: (context, url, error) =>
                                        const Icon(Icons.error),
                                  ),
                                ),
                              ),
                            ],
                            3.sH(),
                            Text(
                              displayPoll.question,
                              style: AppTextStyles.cardTitle.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            2.sH(),
                            Text(
                              'Select one option',
                              style: AppTextStyles.hintText.copyWith(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            2.sH(),
                            Column(
                              children: List.generate(
                                displayPoll.options.length,
                                (index) {
                                  final isSelected =
                                      selectedOptions[index].active;
                                  return Padding(
                                    padding: EdgeInsets.only(bottom: 1.5.h),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () {
                                          for (var element in selectedOptions) {
                                            element.active = false;
                                          }
                                          setState(() {
                                            selectedOptions[index].active =
                                                true;
                                          });
                                        },
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 4.w,
                                            vertical: 2.h,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: isSelected
                                                  ? AppColors.primary
                                                  : Colors.grey.shade200,
                                              width: isSelected ? 2 : 1,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: isSelected
                                                    ? AppColors.primary
                                                        .withOpacity(0.1)
                                                    : Colors.black
                                                        .withOpacity(0.02),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  displayPoll
                                                      .options[index].text,
                                                  style: AppTextStyles.cardTitle
                                                      .copyWith(
                                                    fontSize: 14,
                                                    color: isSelected
                                                        ? AppColors.primary
                                                        : AppColors.textColor,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                width: 24,
                                                height: 24,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: isSelected
                                                        ? AppColors.primary
                                                        : Colors.grey.shade400,
                                                    width: 2,
                                                  ),
                                                  color: isSelected
                                                      ? AppColors.primary
                                                      : Colors.transparent,
                                                ),
                                                child: isSelected
                                                    ? const Icon(
                                                        Icons.check,
                                                        size: 16,
                                                        color: Colors.white,
                                                      )
                                                    : null,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            3.sH(),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Submit Button
              Container(
                padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 3.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 12,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        bool optionSelected =
                            selectedOptions.any((element) => element.active);
                        List<String> userIds = polldata.usersVotedId;

                        if (optionSelected) {
                          List<PollOption> options = polldata.options;
                          final selectedOptionIndex = selectedOptions
                              .indexWhere((element) => element.active);
                          options[selectedOptionIndex].votes++;
                          userIds.add(ref.read(userProvider).user.value!.uid);
                          final newPoll = widget.poll.copyWith(
                              options: options, usersVotedId: userIds);

                          showSnackBar(
                              context: context, ref: ref, poll: newPoll);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Please select an option'),
                              backgroundColor: Colors.red.shade400,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Submit Vote'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Visibility(
          visible: pollState.loadingState == PollLoadingState.loading,
          child: const LoadingWidget(),
        )
      ],
    );
  }
}

void showSnackBar({
  required BuildContext context,
  required WidgetRef ref,
  required Poll poll,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return SafeArea(
        child: Container(
          height: 45.h,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(vertical: 2.h),
                child: Container(
                  height: 0.5.h,
                  width: 12.w,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      height: 14.h,
                      width: 14.h,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withOpacity(0.1),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.check_circle,
                          size: 8.h,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    4.sH(),
                    Text(
                      'Vote Submitted!',
                      style: AppTextStyles.cardTitle.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    1.5.sH(),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10.w),
                      child: Text(
                        'Your vote has been successfully recorded',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.hintText.copyWith(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                    4.sH(),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 5.w),
                      child: SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: () {
                            ref
                                .read(pollControllerProvider.notifier)
                                .updatePoll(poll, context);
                            Future.delayed(Duration.zero, () => context.pop())
                                .then((value) =>
                                    Navigator.of(context).pushReplacement(
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            PollResultScreen(poll.id),
                                      ),
                                    ));
                          },
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('View Results'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
