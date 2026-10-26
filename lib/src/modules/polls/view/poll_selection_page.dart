import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/full_screen_photo_viewer.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/polls/controller/poll_controller.dart';
import 'package:filter_housing_management_app/src/modules/polls/state/poll_state.dart';
import 'package:filter_housing_management_app/src/modules/polls/view/poll_result_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import '../../../common/model/polls.dart';

// ── Model ──────────────────────────────────────────────────────────────────────

class PollSelction {
  final String id;
  bool active;
  PollSelction({required this.id, required this.active});
}

// ── Screen ─────────────────────────────────────────────────────────────────────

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
      selectedOptions.add(PollSelction(id: element.text, active: false));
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
          backgroundColor: AppColors.bgBase,
          appBar: CustomAppBar(
            title: 'VOTE ON POLL',
            subtitle: 'Cast Your Vote',
            onBackPressed: context.pop,
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                children: [
                  // ── Closes strip ──────────────────────────────────
                  Container(
                    width: double.infinity,
                    color: AppColors.surface,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                              color: AppColors.tealLight,
                              shape: BoxShape.circle),
                          child: Icon(Icons.access_time_rounded,
                              size: 18, color: AppColors.teal),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Closes ${widget.poll.endDate.formatDateExt()}',
                          style: TextStyle(
                              fontSize: 10.rf,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, thickness: 1, color: AppColors.border),

                  // ── Scrollable body ───────────────────────────────
                  Expanded(
                    child: StreamBuilder(
                      initialData: widget.poll,
                      stream: pollNotifier.pollStream,
                      builder: (context, snapshot) {
                        Poll displayPoll = widget.poll;

                        if (snapshot.hasData &&
                            snapshot.data is QuerySnapshot) {
                          final querySnapshot = snapshot.data as QuerySnapshot;
                          final pollList = querySnapshot.docs
                              .map((d) => Poll.fromMap(
                                  d.data() as Map<String, dynamic>))
                              .toList();
                          displayPoll = pollList.firstWhere(
                            (e) => e.id == widget.poll.id,
                            orElse: () => widget.poll,
                          );
                          for (var option in displayPoll.options) {
                            bool exists =
                                selectedOptions.any((s) => s.id == option.text);
                            if (!exists) {
                              selectedOptions.add(
                                  PollSelction(id: option.text, active: false));
                            }
                          }
                          polldata = displayPoll;
                        }

                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Poll image
                              if (displayPoll.imageUrl != null &&
                                  displayPoll.imageUrl!.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                GestureDetector(
                                  onTap: () {
                                    DateTime timestamp = DateTime.now();
                                    try {
                                      timestamp =
                                          DateTime.parse(displayPoll.createdAt);
                                    } catch (_) {}
                                    FullScreenPhotoViewer.openGallery(
                                      context,
                                      imageUrls: [displayPoll.imageUrl!],
                                      description: displayPoll.question,
                                      timestamp: timestamp,
                                    );
                                  },
                                  child: Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: AspectRatio(
                                          aspectRatio: 16 / 9,
                                          child: CachedNetworkImage(
                                            imageUrl: displayPoll.imageUrl!,
                                            fit: BoxFit.cover,
                                            placeholder: (_, __) =>
                                                const LoadingImage(),
                                            errorWidget: (_, __, ___) =>
                                                const Icon(Icons.error),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: 10,
                                        bottom: 10,
                                        child: Container(
                                          padding: const EdgeInsets.all(5),
                                          decoration: BoxDecoration(
                                            color: Colors.black
                                                .withValues(alpha: 0.5),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.zoom_out_map_rounded,
                                            size: 15,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 20),

                              // Question
                              Text(
                                displayPoll.question,
                                style: TextStyle(
                                    fontSize: 15.rf,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                    height: 1.3,
                                    letterSpacing: -0.3),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Select one option',
                                style: TextStyle(
                                    fontSize: 10.rf,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500),
                              ),
                              const SizedBox(height: 16),

                              // Options
                              ...List.generate(displayPoll.options.length,
                                  (index) {
                                final isSelected =
                                    selectedOptions[index].active;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: InkWell(
                                    onTap: () {
                                      for (var e in selectedOptions) {
                                        e.active = false;
                                      }
                                      setState(() =>
                                          selectedOptions[index].active = true);
                                    },
                                    borderRadius: BorderRadius.circular(14),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 14),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.tealLight
                                            : AppColors.surface,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.teal
                                              : AppColors.border,
                                          width: isSelected ? 2 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              displayPoll.options[index].text,
                                              style: TextStyle(
                                                fontSize: 12.5.rf,
                                                fontWeight: isSelected
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: isSelected
                                                    ? AppColors.teal
                                                    : AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                          AnimatedContainer(
                                            duration: const Duration(
                                                milliseconds: 180),
                                            width: 22,
                                            height: 22,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: isSelected
                                                  ? AppColors.teal
                                                  : Colors.transparent,
                                              border: Border.all(
                                                  color: isSelected
                                                      ? AppColors.teal
                                                      : AppColors.textMuted,
                                                  width: 2),
                                            ),
                                            child: isSelected
                                                ? const Icon(
                                                    Icons.check_rounded,
                                                    size: 14,
                                                    color: Colors.white)
                                                : null,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(height: 24),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  // ── Submit button ─────────────────────────────────
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      border: Border(top: BorderSide(color: AppColors.border)),
                    ),
                    child: SafeArea(
                      top: false,
                      child: AppButton.solid(
                        text: 'Submit Vote',
                        onPressed: () {
                          final optionSelected =
                              selectedOptions.any((e) => e.active);
                          if (optionSelected) {
                            List<PollOption> options = polldata.options;
                            final selectedIndex =
                                selectedOptions.indexWhere((e) => e.active);
                            options[selectedIndex].votes++;
                            final userId =
                                ref.read(userProvider).user.value!.uid;
                            options[selectedIndex].voters = [
                              ...options[selectedIndex].voters,
                              userId,
                            ];
                            final userIds = polldata.usersVotedId..add(userId);
                            final newPoll = polldata.copyWith(
                                options: options, usersVotedId: userIds);
                            showSnackBar(
                                context: context, ref: ref, poll: newPoll);
                          } else {
                            showErrorSnack(
                              context: context,
                              errorMessage: 'Please select an option',
                            );
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (pollState.loadingState == PollLoadingState.loading)
          const LoadingWidget(),
      ],
    );
  }

// ── Confirmation bottom sheet (logic unchanged) ────────────────────────────────

  void showSnackBar({
    required BuildContext context,
    required WidgetRef ref,
    required Poll poll,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drag handle
                    Container(
                      margin: const EdgeInsets.only(top: 12, bottom: 16),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2)),
                    ),

                    // Success icon
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF059669).withValues(alpha: 0.1),
                        border: Border.all(
                            color:
                                const Color(0xFF059669).withValues(alpha: 0.2),
                            width: 2),
                      ),
                      child: const Icon(Icons.check_circle_rounded,
                          size: 48, color: Color(0xFF059669)),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Vote Submitted!',
                      style: TextStyle(
                          fontSize: 16.rf,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        'Your vote has been successfully recorded',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 11.5.rf,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                            height: 1.5),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // View results button
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: AppButton.solid(
                        text: 'View Results',
                        onPressed: () {
                          ref
                              .read(pollControllerProvider.notifier)
                              .updatePoll(poll, context);
                          Future.delayed(Duration.zero, () => context.pop())
                              .then(
                                  (_) => Navigator.of(context).pushReplacement(
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                PollResultScreen(poll.id)),
                                      ));
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
