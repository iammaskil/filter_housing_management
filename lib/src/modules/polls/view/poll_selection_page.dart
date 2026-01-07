// ignore_for_file: public_member_api_docs, sort_constructors_first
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
          appBar: AppBar(title: Text('Poll', style: AppTextStyles.appBarTitle)),
          body: Padding(
            padding: EdgeInsets.symmetric(horizontal: 5.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: StreamBuilder(
                    initialData: widget.poll,
                    stream: pollNotifier.pollStream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Closes ${widget.poll.createdAt.formatDateExt()}',
                                style: AppTextStyles.hintText,
                              ),
                              Visibility(
                                visible: widget.poll.imageUrl!.isNotEmpty,
                                child: Column(
                                  children: [
                                    2.sH(),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: SizedBox(
                                        height: 18.h,
                                        width: double.infinity,
                                        child: CachedNetworkImage(
                                          imageUrl: widget.poll.imageUrl!,
                                          fit: BoxFit.cover,
                                          placeholder: (context, url) =>
                                              const LoadingImage(),
                                          errorWidget: (context, url, error) =>
                                              const Icon(Icons.error),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              2.sH(),
                              Expanded(
                                child: SingleChildScrollView(
                                  physics: const BouncingScrollPhysics(),
                                  child: Column(
                                    children: [
                                      Text(
                                        widget.poll.question,
                                        style: AppTextStyles.cardTitle,
                                      ),
                                      2.sH(),
                                      Column(
                                        children: List.generate(
                                          widget.poll.options.length,
                                          (index) {
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                  bottom: 10.0),
                                              child: ListTile(
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                onTap: () {
                                                  for (var element
                                                      in selectedOptions) {
                                                    element.active = false;
                                                  }

                                                  setState(() {
                                                    selectedOptions[index]
                                                        .active = true;
                                                  });
                                                },
                                                tileColor:
                                                    AppColors.greyExtremeLight,
                                                title: Text(
                                                  widget
                                                      .poll.options[index].text,
                                                  style:
                                                      AppTextStyles.cardTitle,
                                                ),
                                                trailing: SizedBox(
                                                  width: 20,
                                                  child: Stack(
                                                    alignment: Alignment.center,
                                                    children: [
                                                      Container(
                                                        decoration:
                                                            BoxDecoration(
                                                          border: Border.all(
                                                            color: selectedOptions[
                                                                        index]
                                                                    .active
                                                                ? AppColors
                                                                    .primary
                                                                : AppColors
                                                                    .greyStroke,
                                                          ),
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                      ),
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .all(4),
                                                        child: Container(
                                                          decoration:
                                                              BoxDecoration(
                                                            color:
                                                                selectedOptions[
                                                                            index]
                                                                        .active
                                                                    ? AppColors
                                                                        .primary
                                                                    : null,
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                        ),
                                                      )
                                                    ],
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
                              ),
                            ]);
                      } else if (snapshot.hasData) {
                        QuerySnapshot querySnapshot =
                            snapshot.data as QuerySnapshot;
                        List<Poll> pollList = [];

                        for (var data in querySnapshot.docs) {
                          final poll =
                              Poll.fromMap(data.data() as Map<String, dynamic>);

                          pollList.add(poll);
                        }

                        Poll poll = pollList.firstWhere(
                          (element) => element.id == widget.poll.id,
                        );

                        // selectedOptions.clear();
                        // for (var option in poll.options) {
                        //   selectedOptions.add(
                        //     PollSelction(
                        //       id: option.text,
                        //       active: false,
                        //     ),
                        //   );
                        // }
                        for (var option in poll.options) {
                          bool optionExists = selectedOptions.any(
                              (selectedOption) =>
                                  selectedOption.id == option.text);

                          // If the option doesn't exist, add it to selectedOptions
                          if (!optionExists) {
                            selectedOptions.add(
                                PollSelction(id: option.text, active: false));
                          }
                        }

                        polldata = poll;
                        return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Closes ${poll.createdAt.formatDateExt()}',
                                style: AppTextStyles.hintText,
                              ),
                              Visibility(
                                visible: poll.imageUrl!.isNotEmpty,
                                child: Column(
                                  children: [
                                    2.sH(),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: SizedBox(
                                        height: 18.h,
                                        width: double.infinity,
                                        child: CachedNetworkImage(
                                          imageUrl: poll.imageUrl!,
                                          fit: BoxFit.cover,
                                          placeholder: (context, url) =>
                                              const LoadingImage(),
                                          errorWidget: (context, url, error) =>
                                              const Icon(Icons.error),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              2.sH(),
                              Expanded(
                                child: SingleChildScrollView(
                                  physics: const BouncingScrollPhysics(),
                                  child: Column(
                                    children: [
                                      Text(
                                        poll.question,
                                        style: AppTextStyles.cardTitle,
                                      ),
                                      2.sH(),
                                      Column(
                                        children: List.generate(
                                            poll.options.length, (index) {
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 10.0),
                                            child: ListTile(
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              onTap: () {
                                                for (var element
                                                    in selectedOptions) {
                                                  element.active = false;
                                                }

                                                setState(() {
                                                  selectedOptions[index]
                                                      .active = true;
                                                });
                                              },
                                              tileColor:
                                                  AppColors.greyExtremeLight,
                                              title: Text(
                                                poll.options[index].text,
                                                style: AppTextStyles.cardTitle,
                                              ),
                                              trailing: SizedBox(
                                                width: 20,
                                                child: Stack(
                                                  alignment: Alignment.center,
                                                  children: [
                                                    Container(
                                                      decoration: BoxDecoration(
                                                        border: Border.all(
                                                          color: selectedOptions[
                                                                      index]
                                                                  .active
                                                              ? AppColors
                                                                  .primary
                                                              : AppColors
                                                                  .greyStroke,
                                                        ),
                                                        shape: BoxShape.circle,
                                                      ),
                                                    ),
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              4),
                                                      child: Container(
                                                        decoration:
                                                            BoxDecoration(
                                                          color:
                                                              selectedOptions[
                                                                          index]
                                                                      .active
                                                                  ? AppColors
                                                                      .primary
                                                                  : null,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                      ),
                                                    )
                                                  ],
                                                ),
                                              ),
                                            ),
                                          );
                                        }),
                                      ),
                                      3.sH(),
                                    ],
                                  ),
                                ),
                              ),
                            ]);
                      } else {
                        print(
                            "💙💙💙 never active error: ${snapshot.error} 💙💙💙");

                        return const CircularProgressIndicator();
                      }
                    },
                  ),
                ),
                ElevatedButton(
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
                      final newPoll = widget.poll
                          .copyWith(options: options, usersVotedId: userIds);

                      print("Selected Index: 🫵🏾  $selectedOptionIndex");
                      print("New Options: 🎾 ${newPoll.toString()} ");

                      showSnackBar(context: context, ref: ref, poll: newPoll);
                    } else {
                      print('SELECT AN OPTION');
                    }
                  },
                  child: const Text('Submit'),
                ),
                3.sH(),
              ],
            ),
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
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(25),
        topRight: Radius.circular(25),
      ),
    ),
    builder: (context) {
      return SizedBox(
        height: 45.h,
        width: double.infinity,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 2.h),
              child: Container(
                height: 1.h,
                width: 10.w,
                decoration: BoxDecoration(
                  color: AppColors.greyLight,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 14.h,
                        width: 14.h,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primaryLight,
                        ),
                      ),
                      Image.asset(
                        AppAssets.deliveredImage,
                        height: 8.h,
                      ),
                    ],
                  ),
                  5.sH(),
                  Text(
                    'Poll Successful Submitted',
                    style: AppTextStyles.cardTitle,
                  ),
                  3.sH(),
                  InkWell(
                    onTap: () {
                      ref
                          .read(pollControllerProvider.notifier)
                          .updatePoll(poll, context);
                      Future.delayed(Duration.zero, () => context.pop()).then(
                          (value) => Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      PollResultScreen(poll.id),
                                ),
                              ));
                    },
                    child: Text(
                      'Continue',
                      style: AppTextStyles.buttonTextStyle.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
