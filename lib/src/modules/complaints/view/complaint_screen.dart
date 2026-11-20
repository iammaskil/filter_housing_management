// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';
import 'dart:io';

import 'package:filter_housing_management_app/src/common/services/chat_drift_local_db_service.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/utils/complaint_preview_helper.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';
import 'package:filter_housing_management_app/src/modules/complaints/controller/complaint_controller.dart';
import 'package:filter_housing_management_app/src/modules/complaints/repository/complaint_repository.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:filter_housing_management_app/src/routes/app_routes.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_date_picker_header.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_shimmer.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_text_form_field.dart';
import 'package:filter_housing_management_app/src/utils/utils.dart';

import 'package:filter_housing_management_app/src/modules/complaints/view/complaint_chat_screen.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/build_status_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/fading_divider.dart';
import 'package:filter_housing_management_app/src/common/widgets/section_label.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class ComplaintScreen extends ConsumerStatefulWidget {
  const ComplaintScreen({super.key});

  @override
  ConsumerState<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends ConsumerState<ComplaintScreen> {
  DateTime? _selectedDate;
  int _limit = 20;
  bool _isMoreLoading = false;
  final Set<String> _deletingComplaintIds = {};
  bool _showDatePicker = true;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final Map<String, List<ComplaintConversation>> _localMessagesByComplaint = {};
  final Map<String, DateTime> _localPreviewUpdatedAtByComplaint = {};
  final Map<String, Set<String>> _locallyDeletedMessageIdsByComplaint = {};
  final Set<String> _localHydrationInFlight = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final estateId = ref.read(userProvider).user.valueOrNull?.estateId;
      if (estateId != null) {
        ref
            .read(complainrControllerProvider.notifier)
            .autoCloseIdleComplaints(estateId);
      }
    });
  }

  Future<void> _hydrateLocalMessages(
    Iterable<Complaint> complaints, {
    bool refresh = false,
  }) async {
    final toLoad = complaints
        .where((complaint) =>
            (refresh ||
                _localPreviewUpdatedAtByComplaint[complaint.complaintId] !=
                    complaint.updatedAt) &&
            _localHydrationInFlight.add(complaint.complaintId))
        .toList();
    if (toLoad.isEmpty) return;

    try {
      final ownerUid = FirebaseAuth.instance.currentUser?.uid ?? '';
      final latestMessages = await Future.wait(
        toLoad.map((complaint) =>
            ChatLocalDbService.instance.getLastMessageForComplaint(
              complaint.complaintId,
              ownerUid: ownerUid,
            )),
      );
      final deletedMessageIds = await Future.wait(
        toLoad.map((complaint) => ChatLocalDbService.instance
            .getDeletedMessageIdsForComplaint(complaint.complaintId)),
      );
      if (!mounted) return;
      setState(() {
        for (var i = 0; i < toLoad.length; i++) {
          _localMessagesByComplaint[toLoad[i].complaintId] =
              latestMessages[i] == null ? [] : [latestMessages[i]!];
          _localPreviewUpdatedAtByComplaint[toLoad[i].complaintId] =
              toLoad[i].updatedAt;
          _locallyDeletedMessageIdsByComplaint[toLoad[i].complaintId] =
              deletedMessageIds[i];
        }
      });
    } catch (e) {
      debugPrint('Failed to hydrate local complaint previews: $e');
    } finally {
      for (final complaint in toLoad) {
        _localHydrationInFlight.remove(complaint.complaintId);
      }
    }
  }

  List<_ComplaintListItem> _buildFlatItems(List<Complaint> complaints) {
    final grouped = complaints.sortList();
    final List<_ComplaintListItem> items = [];
    for (int g = 0; g < grouped.length; g++) {
      final date = grouped[g].keys.first;
      final list = grouped[g][date] ?? [];
      items.add(_ComplaintDateHeaderItem(date: date, isFirst: g == 0));
      for (int i = 0; i < list.length; i++) {
        items.add(_ComplaintEntryItem(
          complaint: list[i],
          isFirstInGroup: i == 0,
          isLastInGroup: i == list.length - 1,
        ));
      }
    }
    return items;
  }

  Widget _buildComplaintEntry(
    BuildContext context,
    Complaint complaint,
    List<EstateUser> users,
    List<ComplaintConversation> conversations, {
    required bool isFirstInGroup,
    required bool isLastInGroup,
  }) {
    final isDeleting = _deletingComplaintIds.contains(complaint.complaintId);
    final compConversations = conversations
        .where((e) => e.complaintId == complaint.complaintId && !e.isInternal)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final myUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final unreadCount = complaint.unreadCountFor(myUid);
    final locallyDeletedIds =
        _locallyDeletedMessageIdsByComplaint[complaint.complaintId] ??
            const <String>{};
    final serverHiddenIds = compConversations
        .where((message) =>
            message.isDeletedForEveryone ||
            message.deletedForUids.contains(myUid))
        .map((message) => message.id)
        .toSet();
    final mergedConversations = <String, ComplaintConversation>{
      for (final message in compConversations)
        if (!message.isDeletedForEveryone &&
            !message.deletedForUids.contains(myUid) &&
            !locallyDeletedIds.contains(message.id))
          message.id: message,
    };
    for (final message
        in _localMessagesByComplaint[complaint.complaintId] ?? const []) {
      if (!message.isInternal &&
          !message.isDeletedForMe &&
          !message.isDeletedForEveryone &&
          !locallyDeletedIds.contains(message.id) &&
          !serverHiddenIds.contains(message.id)) {
        mergedConversations[message.id] = message;
      }
    }
    compConversations
      ..clear()
      ..addAll(mergedConversations.values)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    BorderRadius borderRadius = BorderRadius.zero;
    BoxBorder border;
    EdgeInsets margin = EdgeInsets.zero;

    if (isFirstInGroup && isLastInGroup) {
      borderRadius = BorderRadius.circular(16);
      border = Border.all(color: AppColors.border);
      margin = const EdgeInsets.only(bottom: 14);
    } else if (isFirstInGroup) {
      borderRadius = const BorderRadius.vertical(top: Radius.circular(16));
      border = Border(
        top: BorderSide(color: AppColors.border),
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
    } else if (isLastInGroup) {
      borderRadius = const BorderRadius.vertical(bottom: Radius.circular(16));
      border = Border(
        bottom: BorderSide(color: AppColors.border),
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
      margin = const EdgeInsets.only(bottom: 14);
    } else {
      border = Border(
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      );
    }

    final entryWidget = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: borderRadius,
        border: border,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ComplaintChatScreen(
                      users: users,
                      complaint: complaint,
                      complaintConversation: compConversations,
                    ),
                  ),
                );
                await _hydrateLocalMessages([complaint], refresh: true);
              },
              onLongPress: () =>
                  _confirmDeleteComplaintForMe(context, complaint),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Icon bubble ──────────────────────────────────
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.tealLight,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppColors.teal.withValues(alpha: 0.35)),
                      ),
                      child: Center(
                        child: SvgPicture.asset(
                          AppAssets.complaints,
                          width: 18,
                          height: 18,
                          colorFilter: ColorFilter.mode(
                              AppColors.primary, BlendMode.srcIn),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // ── Content ──────────────────────────────────────
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            complaint.subjectOfMatter,
                            style: AppTextStyles.titleRegular,
                          ),
                          if (compConversations.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                if (compConversations.first.voiceNoteUrl !=
                                        null &&
                                    compConversations
                                        .first.voiceNoteUrl!.isNotEmpty) ...[
                                  Icon(
                                    Icons.mic,
                                    size: 16,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                if (compConversations.first.isVideo) ...[
                                  Icon(
                                    Icons.videocam_rounded,
                                    size: 16,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                ] else if (compConversations
                                        .first.imageUrls.isNotEmpty ||
                                    compConversations
                                        .first.imageUrl.isNotEmpty) ...[
                                  Icon(
                                    Icons.photo,
                                    size: 16,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Expanded(
                                  child: Text(
                                    ComplaintPreviewHelper.formatLastMessage(
                                        compConversations.first),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.subtitleRegular
                                        .copyWith(
                                            fontSize: 10.5.rf,
                                            color: compConversations
                                                    .first.message
                                                    .startsWith('system:')
                                                ? AppColors.textMuted
                                                : AppColors.textSecondary,
                                            fontStyle: compConversations
                                                    .first.message
                                                    .startsWith('system:')
                                                ? FontStyle.italic
                                                : FontStyle.normal,
                                            height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(
                                'STATUS:',
                                style: AppTextStyles.subtitleRegular.copyWith(
                                    color: AppColors.textMuted,
                                    letterSpacing: 0.5,
                                    fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.textMuted)),
                              const SizedBox(width: 6),
                              buildStatusWidget(complaint.status),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // ── Chevron & Unread Badge ──────────────────────
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (unreadCount > 0)
                            Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$unreadCount',
                                style: AppTextStyles.titleRegular.copyWith(
                                    fontSize: 9.rf, color: Colors.white),
                              ),
                            ),
                          Icon(Icons.chevron_right_rounded,
                              size: 20, color: AppColors.textMuted),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!isLastInGroup)
              FadingDivider(horizontalPadding: 0, verticalPadding: 0),
          ],
        ),
      ),
    );

    return Dismissible(
      key: ValueKey('complaint_${complaint.complaintId}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        return await _confirmDeleteComplaintForMe(context, complaint);
      },
      onDismissed: (_) {
        if (mounted) {
          setState(
            () => _deletingComplaintIds.remove(complaint.complaintId),
          );
        }
      },
      background: Container(
        margin: margin,
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: borderRadius,
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isDeleting) ...[
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              isDeleting ? 'Deleting...' : 'Delete Chat / Ticket',
              style: AppTextStyles.titleRegular.copyWith(color: Colors.white),
            ),
            if (!isDeleting) ...[
              const SizedBox(width: 8),
              const Icon(Icons.delete_outline_rounded, color: Colors.white),
            ],
          ],
        ),
      ),
      child: entryWidget,
    );
  }

  Future<bool> _confirmDeleteComplaintForMe(
      BuildContext context, Complaint complaint) async {
    bool deleteMediaAlso = false;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return ManagerActionConfirmDialog(
            title: 'Delete Chat / Ticket',
            subtitle: 'Only for you',
            description: null,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'This removes the conversation from your list only. Other participants and the complaint record are not deleted.',
                  style: AppTextStyles.subtitleRegular,
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: deleteMediaAlso,
                  onChanged: (value) => setDialogState(
                    () => deleteMediaAlso = value ?? false,
                  ),
                  activeColor: Colors.red.shade700,
                  title: Text(
                    'Also delete all downloaded media for this conversation from this device',
                    style: AppTextStyles.subtitleRegular,
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ],
            ),
            confirmText: 'Delete',
            cancelText: 'Cancel',
            isDelete: true,
          );
        },
      ),
    );

    if (confirm != true) return false;

    final myUid = ref.read(userProvider).user.value?.uid;
    if (myUid == null || myUid.isEmpty) return false;

    if (mounted) {
      setState(() => _deletingComplaintIds.add(complaint.complaintId));
    }

    try {
      await ref
          .read(complainrControllerProvider.notifier)
          .softDeleteComplaint(complaint.complaintId, myUid);
    } catch (error) {
      if (mounted) {
        setState(() => _deletingComplaintIds.remove(complaint.complaintId));
      }
      if (error is ComplaintHasActiveWorkOrderException && context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => const ManagerActionConfirmDialog(
            title: 'Active Work Order',
            subtitle: 'Your complaint/ticket cannot be deleted',
            description:
                'Your complaint/ticket has an active work order and cannot be deleted. Notify your management if you wish to cancel your complaint/ticket.',
            confirmText: 'Got it',
            cancelText: '',
          ),
        );
        return false;
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete conversation: $error')),
        );
      }
      return false;
    }

    var failedMediaDeletes = 0;
    try {
      if (deleteMediaAlso) {
        final messages = await ChatLocalDbService.instance
            .getAllChatMessagesForComplaint(complaint.complaintId);
        final paths =
            messages.expand((message) => message.localMediaPaths).toSet();
        for (final path in paths) {
          final file = File(path);
          try {
            if (await file.exists()) {
              await file.delete();
            }
          } on FileSystemException {
            failedMediaDeletes++;
          }
        }
      }
      if (failedMediaDeletes == 0) {
        await ChatLocalDbService.instance
            .deleteChatMessagesForComplaint(complaint.complaintId);
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Local conversation cleanup failed: $error')),
        );
      }
    }

    if (failedMediaDeletes > 0 && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Conversation deleted, but $failedMediaDeletes downloaded file(s) could not be removed.',
          ),
        ),
      );
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final userNotifier = ref.read(userProvider.notifier);
    final complaintNotifier = ref.read(complainrControllerProvider.notifier);
    final isMember = ref.read(isMemberProvider);

    return Scaffold(
        backgroundColor: AppColors.bgBase,
        appBar: CustomAppBar(
          title: 'COMPLAINTS',
          subtitle: 'Files & Track Issues',
          action: [
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: GestureDetector(
                onTap: () => context.push(AppRoutes.addComplaints),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.teal,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add_rounded,
                      color: Colors.white, size: 20),
                ),
              ),
            ),
          ],
        ),
        body: FeatureAccessGuard(
          feature: FeatureName.complaints,
          isMember: isMember,
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) {
                        return FadeTransition(
                          opacity: animation,
                          child: child,
                        );
                      },
                      child: _showDatePicker
                          ? KeyedSubtree(
                              key: const ValueKey(
                                  'housing_complaint_date_picker_header'),
                              child: AppDatePickerHeader(
                                selectedDate: _selectedDate,
                                allLabel: 'All Complaints',
                                onDateChanged: (newDate) {
                                  setState(() {
                                    _selectedDate = newDate;
                                    _limit = 20;
                                  });
                                },
                                trailing: GestureDetector(
                                  onTap: () {
                                    setState(() => _showDatePicker = false);
                                  },
                                  child: Tooltip(
                                    message: 'Switch to Search',
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _searchQuery.isNotEmpty
                                            ? AppColors.tealLight
                                            : AppColors.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: _searchQuery.isNotEmpty
                                              ? AppColors.teal
                                              : AppColors.border,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.search_rounded,
                                            size: 16,
                                            color: _searchQuery.isNotEmpty
                                                ? AppColors.teal
                                                : AppColors.textMuted,
                                          ),
                                          if (_searchQuery.isNotEmpty) ...[
                                            const SizedBox(width: 6),
                                            ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                  maxWidth: 80),
                                              child: Text(
                                                _searchQuery,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTextStyles
                                                    .titleRegular
                                                    .copyWith(
                                                        color: AppColors.teal),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : KeyedSubtree(
                              key: const ValueKey(
                                  'housing_complaint_search_bar_header'),
                              child: Container(
                                color: AppColors.bgBase,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: AppTextFormField(
                                        controller: _searchController,
                                        hint:
                                            'Search by subject or description...',
                                        borderRadius: 12,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 10,
                                        ),
                                        prefixIcon: Padding(
                                          padding: const EdgeInsets.only(
                                              left: 12, right: 8),
                                          child: Icon(
                                            Icons.search_rounded,
                                            color: AppColors.textMuted,
                                            size: 20,
                                          ),
                                        ),
                                        prefixIconConstraints:
                                            const BoxConstraints(
                                          minWidth: 40,
                                          minHeight: 20,
                                        ),
                                        suffixIcon: _searchController
                                                .text.isNotEmpty
                                            ? IconButton(
                                                onPressed: () {
                                                  _searchController.clear();
                                                  closeKeyboard(context);
                                                  setState(() {
                                                    _searchQuery = '';
                                                    _limit = 20;
                                                  });
                                                },
                                                icon: Icon(
                                                  Icons.close_rounded,
                                                  size: 18,
                                                  color: AppColors.textMuted,
                                                ),
                                              )
                                            : null,
                                        onChanged: (val) {
                                          setState(() {
                                            _searchQuery = val;
                                            _limit = 20;
                                          });
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () {
                                        closeKeyboard(context);
                                        setState(() => _showDatePicker = true);
                                      },
                                      child: Tooltip(
                                        message: 'Filter by Date',
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _selectedDate != null
                                                ? AppColors.tealLight
                                                : AppColors.surface,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: _selectedDate != null
                                                  ? AppColors.teal
                                                  : AppColors.border,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.calendar_today_rounded,
                                                size: 16,
                                                color: _selectedDate != null
                                                    ? AppColors.teal
                                                    : AppColors.textMuted,
                                              ),
                                              if (_selectedDate != null) ...[
                                                const SizedBox(width: 6),
                                                Text(
                                                  isSameDay(_selectedDate!,
                                                          DateTime.now())
                                                      ? 'Today'
                                                      : DateFormat('MMM d')
                                                          .format(
                                                              _selectedDate!),
                                                  style: AppTextStyles
                                                      .titleRegular
                                                      .copyWith(
                                                          color:
                                                              AppColors.teal),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot<Complaint>>(
                        stream: complaintNotifier.getComplaints,
                        builder: (BuildContext context,
                            AsyncSnapshot<QuerySnapshot<Complaint>> snapshot) {
                          if (snapshot.hasError && !snapshot.hasData) {
                            return Center(
                                child: Text('ERROR ${snapshot.error}',
                                    style: AppTextStyles.subtitleRegular
                                        .copyWith(color: Colors.red.shade700)));
                          }

                          if (!snapshot.hasData) {
                            return AppShimmer(
                                child: AppShimmer.groupedList(
                                    dynamicTilesPerGroup: [1, 4, 3]));
                          }

                          List<Complaint> complaints = snapshot.data!.docs
                              .map((doc) => doc.data())
                              .toList()
                            ..sort(
                                (a, b) => b.updatedAt.compareTo(a.updatedAt));

                          return StreamBuilder(
                            stream: userNotifier.usersStream,
                            builder: (context, userSnapshot) {
                              final users = userSnapshot.hasData
                                  ? userSnapshot.data!.docs
                                      .map((e) => EstateUser.fromMap(
                                          e.data() as Map<String, dynamic>))
                                      .toList()
                                  : <EstateUser>[];

                              return StreamBuilder(
                                stream:
                                    complaintNotifier.getComplaintConversation,
                                builder: (context, conversationSnapshot) {
                                  final conversations = conversationSnapshot
                                          .hasData
                                      ? conversationSnapshot.data!.docs
                                          .map((e) =>
                                              e.data() as ComplaintConversation)
                                          .toList()
                                      : <ComplaintConversation>[];

                                  final myUid =
                                      ref.read(userProvider).user.value?.uid ??
                                          '';
                                  List<Complaint> filteredComplaints =
                                      complaints
                                          .where((c) =>
                                              !c.deletedForUids.contains(myUid))
                                          .toList();
                                  if (_selectedDate != null) {
                                    filteredComplaints =
                                        filteredComplaints.where((c) {
                                      return isSameDay(
                                          c.updatedAt, _selectedDate!);
                                    }).toList();
                                  }
                                  if (_searchQuery.trim().isNotEmpty) {
                                    final q = _searchQuery.trim().toLowerCase();
                                    filteredComplaints =
                                        filteredComplaints.where((c) {
                                      final subject =
                                          c.subjectOfMatter.toLowerCase();
                                      final category =
                                          (c.category ?? '').toLowerCase();
                                      return subject.contains(q) ||
                                          category.contains(q);
                                    }).toList();
                                  }

                                  final hasMore =
                                      filteredComplaints.length > _limit;
                                  final List<Complaint> paginatedComplaints =
                                      filteredComplaints.take(_limit).toList();
                                  unawaited(_hydrateLocalMessages(
                                      paginatedComplaints));
                                  final flatItems =
                                      _buildFlatItems(paginatedComplaints);

                                  final listView =
                                      AppPaginatedListView<_ComplaintListItem>(
                                    customItemCount: flatItems.length,
                                    isLoading: false,
                                    isMoreLoading: _isMoreLoading,
                                    hasMore: hasMore,
                                    onRefresh: () async {
                                      ref.invalidate(
                                          complainrControllerProvider);
                                    },
                                    onLoadMore: () async {
                                      if (hasMore && !_isMoreLoading) {
                                        setState(() => _isMoreLoading = true);
                                        await Future.delayed(
                                            const Duration(milliseconds: 200));
                                        if (mounted) {
                                          setState(() {
                                            _limit += 20;
                                            _isMoreLoading = false;
                                          });
                                        }
                                      }
                                    },
                                    emptyBuilder: (_) =>
                                        _buildEmptyState(context),
                                    customItemBuilder: (context, index) {
                                      final item = flatItems[index];
                                      if (item is _ComplaintDateHeaderItem) {
                                        return Padding(
                                          padding: EdgeInsets.only(
                                            top: item.isFirst ? 4 : 16,
                                            bottom: 8,
                                          ),
                                          child: SectionLabel(title: item.date),
                                        );
                                      } else if (item is _ComplaintEntryItem) {
                                        return _buildComplaintEntry(
                                          context,
                                          item.complaint,
                                          users,
                                          conversations,
                                          isFirstInGroup: item.isFirstInGroup,
                                          isLastInGroup: item.isLastInGroup,
                                        );
                                      }
                                      return const SizedBox.shrink();
                                    },
                                  );
                                  if (snapshot.hasError) {
                                    return Column(
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 8,
                                          ),
                                          child: Text(
                                            'Showing saved complaints. Sync failed: ${snapshot.error}',
                                            style: AppTextStyles.subtitleRegular
                                                .copyWith(
                                              color: Colors.red.shade700,
                                            ),
                                          ),
                                        ),
                                        Expanded(child: listView),
                                      ],
                                    );
                                  }
                                  return listView;
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ));
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.tealLight,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.teal.withValues(alpha: 0.3)),
            ),
            child: Center(
              child: SvgPicture.asset(
                AppAssets.complaints,
                colorFilter:
                    ColorFilter.mode(AppColors.primary, BlendMode.srcIn),
                width: 32,
                height: 32,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty
                ? 'No complaints match "$_searchQuery"'
                : _selectedDate == null
                    ? 'No complaints yet'
                    : 'No complaints on this date',
            style: AppTextStyles.titleRegular,
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty
                ? 'Try a different search term or clear the filter'
                : 'Tap + to file a new complaint',
            style: AppTextStyles.subtitleRegular,
          ),
          if (_searchQuery.isEmpty && _selectedDate == null) ...[
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => context.push(AppRoutes.addComplaints),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.teal,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_rounded,
                        color: Colors.white, size: 18),
                    const SizedBox(width: 6),
                    Text('File a Complaint',
                        style: AppTextStyles.titleRegular
                            .copyWith(color: Colors.white)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

sealed class _ComplaintListItem {}

class _ComplaintDateHeaderItem extends _ComplaintListItem {
  final String date;
  final bool isFirst;
  _ComplaintDateHeaderItem({required this.date, required this.isFirst});
}

class _ComplaintEntryItem extends _ComplaintListItem {
  final Complaint complaint;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  _ComplaintEntryItem({
    required this.complaint,
    required this.isFirstInGroup,
    required this.isLastInGroup,
  });
}

// ── Loading shimmer ────────────────────────────────────────────────────────────

class LoadingComplaintTile extends StatelessWidget {
  const LoadingComplaintTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Fake Date Picker Header
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Shimmer.fromColors(
                  baseColor: Colors.grey.shade100,
                  highlightColor: Colors.grey.shade200,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Shimmer.fromColors(
                baseColor: Colors.grey.shade100,
                highlightColor: Colors.grey.shade200,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fake Section Label
                Shimmer.fromColors(
                  baseColor: Colors.grey.shade100,
                  highlightColor: Colors.grey.shade200,
                  child: Container(
                    width: 120,
                    height: 16,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE8EDF4)),
                  ),
                  child: Column(
                    children: List.generate(3, (j) {
                      return Shimmer.fromColors(
                        baseColor: Colors.grey.shade100,
                        highlightColor: Colors.grey.shade200,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            border: j != 2
                                ? Border(
                                    bottom:
                                        BorderSide(color: Colors.grey.shade200))
                                : null,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                        height: 12,
                                        width: 160,
                                        decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(6))),
                                    const SizedBox(height: 4),
                                    Container(
                                        height: 10,
                                        width: 120,
                                        decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(6))),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Container(
                                            height: 10,
                                            width: 60,
                                            decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(6))),
                                        const SizedBox(width: 8),
                                        Container(
                                            height: 20,
                                            width: 70,
                                            decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(10))),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
