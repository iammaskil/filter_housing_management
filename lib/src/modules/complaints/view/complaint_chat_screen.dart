// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/widgets/circle_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/chat_link_preview.dart';
import 'package:filter_housing_management_app/src/common/widgets/reply_media_thumbnail.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/build_status_widget.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/user_bubble.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/manager_bubble.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/technician_bubble.dart';
import 'package:filter_housing_management_app/src/common/widgets/voice_recording_bar.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'package:filter_housing_management_app/src/utils/utils.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/complaint_preview_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/model/failure.dart';
import 'package:filter_housing_management_app/src/modules/complaints/controller/complaint_controller.dart';
import 'package:filter_housing_management_app/src/modules/complaints/local/chat_unread_helper.dart';
import 'package:filter_housing_management_app/src/modules/complaints/local/chat_outbox_policy.dart';
import 'package:filter_housing_management_app/src/utils/network_notifier.dart';
import 'package:filter_housing_management_app/src/utils/safe_firestore.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:uuid/uuid.dart';
import 'dart:async';
import 'package:filter_housing_management_app/src/common/services/typing_indicator_service.dart';
import 'package:filter_housing_management_app/src/common/widgets/typing_status_widget.dart';
import 'package:filter_housing_management_app/src/modules/complaints/view/widgets/sleek_chat_loading_view.dart';
import 'package:filter_housing_management_app/src/common/services/chat_media_storage_service.dart';
import 'package:filter_housing_management_app/src/common/services/chat_drift_local_db_service.dart';
import 'package:filter_housing_management_app/src/common/services/unsent_event_watcher.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/optional_bill_payment_sheet.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

class ComplaintChatScreen extends ConsumerStatefulWidget {
  final Complaint complaint;
  final List<EstateUser> users;
  final List<ComplaintConversation> complaintConversation;
  const ComplaintChatScreen({
    super.key,
    required this.complaint,
    required this.users,
    required this.complaintConversation,
  });

  @override
  ConsumerState<ComplaintChatScreen> createState() =>
      _ComplaintChatScreenState();
}

class _PendingUploadItem {
  ComplaintConversation conversation;
  final List<UploadTask> uploadTasks;
  double progress;
  String? sizeText;

  _PendingUploadItem({
    required this.conversation,
    required this.uploadTasks,
    this.progress = 0.0,
  });
}

class _ComplaintChatScreenState extends ConsumerState<ComplaintChatScreen> {
  final messageController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  ComplaintConversation? _replyingTo;
  ComplaintConversation? _editingMsg;
  String? _selectedMsgId;
  final Map<String, GlobalKey> _messageKeys = {};
  final ScrollController _scrollController = ScrollController();
  int _messageLimit = 30;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _hasMoreLocalMessages = true;
  bool _isLoadingLocalPage = false;
  bool _localMessagesReady = false;
  bool _showScrollToBottom = false;
  int _lastMessageCount = 0;
  List<ComplaintConversation> _latestConversations = [];
  List<ComplaintConversation> _cachedLocalMessages = [];
  final Set<String> _locallyDeletedMessageIds = {};
  StreamSubscription<List<ComplaintConversation>>? _localMessagesSub;
  UnsentEventWatcher? _remoteUnsentMessagesSub;
  final focusNode = FocusNode();
  final List<File> _selectedImages = [];
  bool _isRecordingVoice = false;
  final Map<String, _PendingUploadItem> _pendingUploads = {};
  final Map<String, int> _automaticRetryAttempts = {};
  bool _isDrainingOutbox = false;
  bool _startupOutboxDrainScheduled = false;

  String get _currentOwnerUid => FirebaseAuth.instance.currentUser?.uid ?? '';

  void _loadMoreMessages() {
    if (_isLoadingMore || (!_hasMore && !_hasMoreLocalMessages)) return;
    setState(() {
      _isLoadingMore = true;
      if (_hasMore) _messageLimit += 30;
    });
    _loadOlderLocalMessages();
  }

  void _mergeLocalMessages(List<ComplaintConversation> messages) {
    final merged = {
      for (final message in _cachedLocalMessages) message.id: message
    };
    for (final message in messages) {
      merged[message.id] = message;
    }
    _cachedLocalMessages = merged.values.toList()
      ..sort((a, b) {
        final byDate = b.createdAt.compareTo(a.createdAt);
        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });
  }

  void _restorePendingUploads(Iterable<ComplaintConversation> messages) {
    final myUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    for (final message in messages) {
      if (message.uid != myUid ||
          !const {
            'pending',
            'uploading',
            'failed',
            'retryable',
            'unconfirmed',
          }.contains(message.uploadStatus) ||
          _pendingUploads.containsKey(message.id)) {
        continue;
      }
      final failedMessage = message.copyWith(
        isPending: false,
        isFailed: true,
        uploadStatus: message.uploadStatus == 'pending' ||
                message.uploadStatus == 'uploading'
            ? 'retryable'
            : message.uploadStatus,
        lastError: message.lastError ?? 'The previous send was interrupted.',
      );
      _pendingUploads[message.id] = _PendingUploadItem(
        conversation: failedMessage,
        uploadTasks: [],
      );
      unawaited(ChatLocalDbService.instance
          .insertOrUpdateChatMessage(failedMessage)
          .catchError((Object error) {
        debugPrint('Failed to persist upload state for ${message.id}: $error');
      }));
    }
    if (!_startupOutboxDrainScheduled) {
      _startupOutboxDrainScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_drainRetryableOutbox());
      });
    }
  }

  Future<void> _drainRetryableOutbox() async {
    if (_isDrainingOutbox ||
        !mounted ||
        !ref.read(networkProvider).isOnline ||
        _currentOwnerUid.isEmpty) {
      return;
    }
    _isDrainingOutbox = true;
    try {
      final messages =
          await ChatLocalDbService.instance.getRetryableOutboxMessages(
        widget.complaint.complaintId,
        _currentOwnerUid,
      );
      for (final message in messages) {
        if (!mounted || !ref.read(networkProvider).isOnline) break;
        if (!ChatOutboxPolicy.shouldAutomaticallyRetry(
          message.uploadStatus,
          message.retryAttempts,
        )) {
          continue;
        }
        if (_automaticRetryAttempts[message.id] == message.retryAttempts) {
          continue;
        }
        if (_pendingUploads[message.id]?.conversation.isPending == true) {
          continue;
        }
        _automaticRetryAttempts[message.id] = message.retryAttempts;
        if (message.retryAttempts > 0) {
          await Future.delayed(
            Duration(seconds: message.retryAttempts.clamp(1, 3)),
          );
        }
        if (!mounted || !ref.read(networkProvider).isOnline) break;
        await _retryPendingMessage(
          message.copyWith(isPending: false, isFailed: true),
        );
      }
    } catch (e) {
      debugPrint('Failed to drain complaint chat outbox: $e');
    } finally {
      _isDrainingOutbox = false;
    }
  }

  Future<TaskSnapshot> _waitForUpload(UploadTask task) async {
    try {
      return await task.timeout(const Duration(minutes: 5));
    } on TimeoutException {
      await task.cancel();
      rethrow;
    }
  }

  List<ComplaintConversation> _composeVisibleMessages(
    Iterable<ComplaintConversation> remoteMessages,
    String myUid,
  ) {
    final merged = <String, ComplaintConversation>{};
    for (final message in _cachedLocalMessages) {
      if (!message.deletedForUids.contains(myUid) &&
          !message.isInternal &&
          !message.isDeletedForEveryone &&
          !_locallyDeletedMessageIds.contains(message.id)) {
        merged[message.id] = _enrichWithLocalMedia(message, myUid);
      }
    }
    for (final message in remoteMessages) {
      if (!message.deletedForUids.contains(myUid) &&
          !message.isInternal &&
          !message.isDeletedForEveryone &&
          !_locallyDeletedMessageIds.contains(message.id)) {
        merged[message.id] = _enrichWithLocalMedia(message, myUid);
      }
    }
    for (final item in _pendingUploads.values) {
      final message = item.conversation;
      if (!message.deletedForUids.contains(myUid) &&
          !message.isInternal &&
          !message.isDeletedForEveryone &&
          !_locallyDeletedMessageIds.contains(message.id)) {
        merged[message.id] = _enrichWithLocalMedia(message, myUid);
      }
    }
    final messages = merged.values.toList()
      ..sort((a, b) {
        final byDate = b.createdAt.compareTo(a.createdAt);
        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });
    return messages;
  }

  Future<bool> _commitComplaintMessage({
    required ComplaintConversation message,
    required Complaint complaint,
    required ComplaintController controller,
  }) async {
    final result = await controller.createComplaintConversation(
      message,
      complaint,
      context,
    );
    final failure = result.fold<Failure?>((_) => null, (value) => value);
    final updatedMessage = failure == null
        ? message.copyWith(
            isPending: false,
            isFailed: false,
            uploadStatus: 'completed',
            transferProgress: 1,
            retryAttempts: 0,
            clearLastError: true,
          )
        : message.copyWith(
            isPending: false,
            isFailed: true,
            uploadStatus: ChatOutboxPolicy.statusForFailure(
              isRetryable: failure.isRetryable,
              isUnconfirmed: failure.isUnconfirmed,
            ),
            retryAttempts: message.retryAttempts + 1,
            lastError: failure.message,
          );
    _pendingUploads
        .putIfAbsent(
          message.id,
          () => _PendingUploadItem(conversation: message, uploadTasks: []),
        )
        .conversation = updatedMessage;
    try {
      await ChatLocalDbService.instance
          .insertOrUpdateChatMessage(updatedMessage);
    } catch (e) {
      debugPrint('Failed to persist complaint message delivery state: $e');
    }
    if (failure != null) {
      debugPrint('Complaint message send failed: ${failure.message}');
    }
    if (mounted) setState(() {});
    return failure == null;
  }

  ComplaintConversation _failedDeliveryMessage(
    ComplaintConversation message,
    Object error,
  ) {
    final isUnconfirmed = error is UnconfirmedWriteException;
    final isRetryable = ChatOutboxPolicy.isRetryableError(error);
    return message.copyWith(
      isPending: false,
      isFailed: true,
      uploadStatus: ChatOutboxPolicy.statusForFailure(
        isRetryable: isRetryable,
        isUnconfirmed: isUnconfirmed,
      ),
      retryAttempts: message.retryAttempts + 1,
      lastError: error.toString(),
    );
  }

  Future<void> _sendTextOptimistically(
    ComplaintConversation message,
    Complaint complaint,
    ComplaintController complaintNotifier,
  ) async {
    final pendingMessage = message.copyWith(
      isPending: true,
      isFailed: false,
      uploadStatus: 'pending',
      transferProgress: 0,
    );
    final pendingItem = _PendingUploadItem(
      conversation: pendingMessage,
      uploadTasks: [],
    );
    setState(() => _pendingUploads[message.id] = pendingItem);

    try {
      await ChatLocalDbService.instance
          .insertOrUpdateChatMessage(pendingMessage);
    } catch (e) {
      debugPrint('Failed to persist pending complaint text: $e');
    }

    try {
      if (!mounted) return;
      await _commitComplaintMessage(
        message: pendingMessage,
        complaint: complaint,
        controller: complaintNotifier,
      );
    } catch (e) {
      debugPrint('Complaint text send failed: $e');
      final failedMessage = _failedDeliveryMessage(pendingMessage, e);
      pendingItem.conversation = failedMessage;
      try {
        await ChatLocalDbService.instance
            .insertOrUpdateChatMessage(failedMessage);
      } catch (dbError) {
        debugPrint('Failed to persist complaint text failure: $dbError');
      }
      if (mounted) setState(() {});
    }
  }

  Future<void> _retryTextMessage(ComplaintConversation message) async {
    if (message.mediaType != 'text' || message.message.isEmpty) return;
    final pendingItem = _pendingUploads.putIfAbsent(
      message.id,
      () => _PendingUploadItem(conversation: message, uploadTasks: []),
    );
    pendingItem.conversation = message.copyWith(
      isPending: true,
      isFailed: false,
      uploadStatus: 'pending',
    );
    setState(() {});
    await _sendTextOptimistically(
      pendingItem.conversation,
      widget.complaint,
      ref.read(complainrControllerProvider.notifier),
    );
  }

  Future<void> _retryPendingMessage(ComplaintConversation message) async {
    final currentUid = ref.read(userProvider).user.value?.uid ?? '';
    if (currentUid.isEmpty || message.uid != currentUid) return;
    if (message.mediaType == 'text') {
      await _retryTextMessage(message);
      return;
    }

    final notifier = ref.read(complainrControllerProvider.notifier);
    final pendingItem = _pendingUploads.putIfAbsent(
      message.id,
      () => _PendingUploadItem(conversation: message, uploadTasks: []),
    );
    if (message.isVoiceNote) {
      final path = message.localMediaPaths.firstOrNull;
      if (path == null || !File(path).existsSync()) {
        debugPrint(
            'Cannot retry voice note ${message.id}: local file is missing');
        return;
      }
      final retryingMessage = message.copyWith(
        isPending: true,
        isFailed: false,
        uploadStatus: 'uploading',
      );
      pendingItem.conversation = retryingMessage;
      pendingItem.uploadTasks.clear();
      setState(() {});
      await ChatLocalDbService.instance
          .insertOrUpdateChatMessage(retryingMessage);
      final task = FirebaseStorage.instance
          .ref()
          .child('complaints/${message.complaintId}/voice_${message.id}.m4a')
          .putFile(File(path));
      pendingItem.uploadTasks.add(task);
      try {
        final snapshot = await _waitForUpload(task);
        final finalMessage = retryingMessage.copyWith(
          voiceNoteUrl: await snapshot.ref.getDownloadURL(),
          isPending: true,
          isFailed: false,
          uploadStatus: 'pending',
          transferProgress: 1,
        );
        pendingItem.conversation = finalMessage;
        if (!mounted) return;
        await ChatLocalDbService.instance
            .insertOrUpdateChatMessage(finalMessage);
        await _commitComplaintMessage(
          message: finalMessage,
          complaint: widget.complaint,
          controller: notifier,
        );
      } catch (e) {
        debugPrint('Voice note retry failed: $e');
        final failedMessage = _failedDeliveryMessage(retryingMessage, e);
        pendingItem.conversation = failedMessage;
        await ChatLocalDbService.instance
            .insertOrUpdateChatMessage(failedMessage);
        if (mounted) setState(() {});
      }
      return;
    }

    final files = message.localMediaPaths
        .where((path) => File(path).existsSync())
        .map(File.new)
        .toList();
    if (files.isEmpty) {
      debugPrint(
          'Cannot retry media message ${message.id}: local files are missing');
      return;
    }
    pendingItem.conversation = message.copyWith(
      isPending: true,
      isFailed: false,
      uploadStatus: 'uploading',
    );
    pendingItem.uploadTasks.clear();
    setState(() {});
    await _uploadImagesAndSend(
      messageId: message.id,
      images: files,
      optimisticConversation: pendingItem.conversation,
      complaint: widget.complaint,
      complaintNotifier: notifier,
    );
  }

  Future<void> _loadOlderLocalMessages() async {
    if (_isLoadingLocalPage || !_hasMoreLocalMessages) {
      if (mounted) setState(() => _isLoadingMore = false);
      return;
    }
    final oldest =
        _cachedLocalMessages.isEmpty ? null : _cachedLocalMessages.last;
    if (oldest == null) {
      if (mounted) {
        setState(() {
          _hasMoreLocalMessages = false;
          _isLoadingMore = false;
        });
      }
      return;
    }

    _isLoadingLocalPage = true;
    try {
      final rows = await ChatLocalDbService.instance.getChatMessagesBefore(
        widget.complaint.complaintId,
        beforeCreatedAt: oldest.createdAt,
        beforeId: oldest.id,
        ownerUid: _currentOwnerUid,
      );
      if (!mounted) return;
      setState(() {
        _mergeLocalMessages(rows);
        _restorePendingUploads(_cachedLocalMessages);
        _hasMoreLocalMessages = rows.length == 30;
        _isLoadingMore = false;
      });
    } catch (e) {
      debugPrint('Failed to load older local complaint messages: $e');
      if (mounted) setState(() => _isLoadingMore = false);
    } finally {
      _isLoadingLocalPage = false;
    }
  }

  void _cancelPendingUpload(String messageId) {
    final item = _pendingUploads[messageId];
    if (item != null) {
      for (final task in item.uploadTasks) {
        try {
          task.cancel();
        } catch (e) {
          debugPrint('Error cancelling upload task: $e');
        }
      }
      final failedMessage = item.conversation.copyWith(
        isPending: false,
        isFailed: true,
        uploadStatus: 'failed',
      );
      item.conversation = failedMessage;
      unawaited(ChatLocalDbService.instance
          .insertOrUpdateChatMessage(failedMessage)
          .catchError((Object error) {
        debugPrint('Failed to persist cancelled upload: $error');
      }));
      setState(() {
        _pendingUploads[messageId] = item;
      });
    }
  }

  final Map<String, double?> _downloadingProgress = {};
  final Map<String, String> _downloadingSizeText = {};
  final Map<String, bool> _cancelledDownloads = {};
  final Map<String, List<String>> _sentMediaCache = {};
  final Map<String, List<String>> _downloadedMediaCache = {};

  Future<void> _setDownloadStatus(String messageId, String status) async {
    try {
      await ChatLocalDbService.instance.updateChatMediaDownload(
        messageId,
        downloadStatus: status,
      );
    } catch (e) {
      debugPrint('Failed to persist download state for $messageId: $e');
    }
  }

  void _cancelDownload(String msgId) {
    _cancelledDownloads[msgId] = true;
    unawaited(_setDownloadStatus(msgId, 'failed'));
    setState(() {
      _downloadingProgress.remove(msgId);
      _downloadingSizeText.remove(msgId);
    });
  }

  Future<void> _downloadMediaForMessage(ComplaintConversation msg) async {
    if (_downloadingProgress.containsKey(msg.id)) return;
    final remoteUrls = <String>{
      ...msg.imageUrls,
      ...msg.videoUrls,
      if (msg.imageUrl.isNotEmpty) msg.imageUrl,
    }.where((u) => u.startsWith('http')).toList();
    if (remoteUrls.isEmpty) return;

    _cancelledDownloads.remove(msg.id);
    setState(() {
      _downloadingProgress[msg.id] = null;
      final totalSize = msg.fileSizeBytes;
      _downloadingSizeText[msg.id] = totalSize == null
          ? '0 B / X B'
          : '0 B / ${ChatMediaStorageService.formatBytes(totalSize)}';
    });

    try {
      await ChatLocalDbService.instance.insertOrUpdateChatMessage(
        msg.copyWith(downloadStatus: 'downloading'),
      );
      await ChatLocalDbService.instance.updateChatMediaDownload(
        msg.id,
        downloadStatus: 'downloading',
      );
      final List<String> downloadedPaths = [];
      int totalBytesAll = 0;

      for (int i = 0; i < remoteUrls.length; i++) {
        if (_cancelledDownloads[msg.id] == true) break;
        final url = remoteUrls[i];
        final isVid = ChatMediaStorageService.isVideoPath(url);
        final ext = ChatMediaStorageService.getExtension(url);
        final filename = '${isVid ? "VID" : "IMG"}_${msg.id}_$i$ext';

        final file = await ChatMediaStorageService.instance.downloadMedia(
          remoteUrl: url,
          type: isVid ? ChatMediaType.video : ChatMediaType.image,
          filename: filename,
          shouldCancel: () => _cancelledDownloads[msg.id] == true,
          onProgress: (prog, downBytes, totBytes) {
            if (mounted && _cancelledDownloads[msg.id] != true) {
              setState(() {
                _downloadingProgress[msg.id] =
                    ((i + prog) / remoteUrls.length).clamp(0.0, 1.0);
                if (totBytes > 0) {
                  final downStr =
                      ChatMediaStorageService.formatBytes(downBytes);
                  final totStr = ChatMediaStorageService.formatBytes(totBytes);
                  _downloadingSizeText[msg.id] = '$downStr / $totStr';
                }
              });
            }
          },
        );

        if (file != null && file.existsSync()) {
          downloadedPaths.add(file.path);
          totalBytesAll += file.lengthSync();
        } else if (_cancelledDownloads[msg.id] != true) {
          throw StateError('Could not download media file $i for ${msg.id}');
        }
      }

      if (_cancelledDownloads[msg.id] == true) {
        _cancelledDownloads.remove(msg.id);
        return;
      }

      if (downloadedPaths.length == remoteUrls.length) {
        _downloadedMediaCache[msg.id] = downloadedPaths;
        await ChatLocalDbService.instance.updateChatMediaDownload(
          msg.id,
          downloadStatus: 'completed',
          localPaths: downloadedPaths,
          progress: 1.0,
          fileSizeBytes: totalBytesAll,
        );
        if (mounted) setState(() {});
      } else {
        throw StateError('Media download was incomplete for ${msg.id}');
      }
    } catch (e) {
      debugPrint('Media download failed: $e');
      try {
        await ChatLocalDbService.instance.updateChatMediaDownload(
          msg.id,
          downloadStatus: 'failed',
        );
      } catch (statusError) {
        debugPrint('Failed to persist media download failure: $statusError');
      }
    } finally {
      if (mounted) {
        setState(() {
          _downloadingProgress.remove(msg.id);
          _downloadingSizeText.remove(msg.id);
          _cancelledDownloads.remove(msg.id);
        });
      }
    }
  }

  Future<void> _captureMedia({required bool isVideo}) async {
    try {
      final picker = ImagePicker();
      final XFile? file;
      if (isVideo) {
        file = await picker.pickVideo(
          source: ImageSource.camera,
          maxDuration: const Duration(minutes: 3),
        );
      } else {
        file = await picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
        );
      }

      if (file == null || !mounted) return;

      final availableSlots = 5 - _selectedImages.length;
      if (availableSlots <= 0) {
        showInfoSnack(context: context, message: 'Maximum 5 files allowed');
        return;
      }

      final saved = await ChatMediaStorageService.instance.saveMedia(
        File(file.path),
        isVideo ? ChatMediaType.video : ChatMediaType.image,
        isSent: true,
      );

      if (mounted) {
        setState(() {
          _selectedImages.add(saved);
        });
      }
    } catch (e) {
      debugPrint('Error capturing media: $e');
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickMultipleMedia();
      if (!mounted) return;
      if (picked.isNotEmpty) {
        final availableSlots = 5 - _selectedImages.length;
        if (availableSlots <= 0) {
          showInfoSnack(context: context, message: 'Maximum 5 files allowed');
          return;
        }

        for (final item in picked.take(availableSlots)) {
          final isVid = ChatMediaStorageService.isVideoPath(item.path);
          final saved = await ChatMediaStorageService.instance.saveMedia(
            File(item.path),
            isVid ? ChatMediaType.video : ChatMediaType.image,
            isSent: true,
          );
          if (mounted) {
            setState(() {
              _selectedImages.add(saved);
            });
          }
        }

        if (picked.length > availableSlots) {
          showInfoSnack(
              context: context, message: 'Only 5 media items can be attached');
        }
      }
    } catch (e) {
      debugPrint('Error picking media from gallery: $e');
    }
  }

  void _showAttachmentMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 4,
                      width: 36,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildMediaOption(
                          icon: Icons.camera_alt_rounded,
                          label: 'Take Photo',
                          color: AppColors.primary,
                          onTap: () {
                            Navigator.pop(context);
                            _captureMedia(isVideo: false);
                          },
                        ),
                        _buildMediaOption(
                          icon: Icons.videocam_rounded,
                          label: 'Record Video',
                          color: const Color(0xFFEF4444),
                          onTap: () {
                            Navigator.pop(context);
                            _captureMedia(isVideo: true);
                          },
                        ),
                        _buildMediaOption(
                          icon: Icons.photo_library_rounded,
                          label: 'Gallery',
                          color: const Color(0xFF10B981),
                          onTap: () {
                            Navigator.pop(context);
                            _pickFromGallery();
                          },
                        ),
                      ],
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

  Widget _buildMediaOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: AppTextStyles.titleRegular.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF374151),
            ),
          ),
        ],
      ),
    );
  }

  // Typing indicator
  final TypingIndicatorService _typingService = TypingIndicatorService();
  List<TypingParticipant> _activeParticipants = [];
  StreamSubscription<List<TypingParticipant>>? _participantsSub;
  Timer? _typingDebounce;

  @override
  void initState() {
    super.initState();
    unawaited(ChatLocalDbService.instance
        .getDeletedMessageIdsForComplaint(widget.complaint.complaintId)
        .then((ids) {
      if (!mounted) return;
      setState(() => _locallyDeletedMessageIds.addAll(ids));
    }).catchError((Object error) {
      debugPrint('Failed to load locally deleted chat messages: $error');
    }));
    final unsentCollection = FirebaseFirestore.instance
        .collection('estates')
        .doc(widget.complaint.estateId)
        .collection('complaints')
        .doc(widget.complaint.complaintId)
        .collection('unsent_messages');
    final unsentWatcher = UnsentEventWatcher(
      collection: unsentCollection,
      scopeKey: '${unsentCollection.path}|chat',
      applyEvent: _applyRemoteUnsentMessage,
    );
    _remoteUnsentMessagesSub = unsentWatcher;
    unawaited(unsentWatcher.start());
    _localMessagesSub = ChatLocalDbService.instance
        .watchChatMessages(
      widget.complaint.complaintId,
      ownerUid: _currentOwnerUid,
    )
        .listen((messages) {
      if (!mounted) return;
      setState(() {
        _mergeLocalMessages(messages);
        _restorePendingUploads(_cachedLocalMessages);
        _hasMoreLocalMessages = messages.length == 30;
        _localMessagesReady = true;
      });
    });
    ChatLocalDbService.instance
        .getChatMessages(
      widget.complaint.complaintId,
      ownerUid: _currentOwnerUid,
    )
        .then((msgs) {
      if (mounted) {
        setState(() {
          _mergeLocalMessages(msgs);
          _restorePendingUploads(_cachedLocalMessages);
          _hasMoreLocalMessages = msgs.length == 30;
          _localMessagesReady = true;
        });
      }
    }).catchError((Object error) {
      debugPrint('Failed to hydrate local complaint messages: $error');
      if (mounted) setState(() => _localMessagesReady = true);
    });
    _scrollController.addListener(() {
      if (_scrollController.hasClients &&
          _scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200) {
        if (!_isLoadingMore && (_hasMore || _hasMoreLocalMessages)) {
          _loadMoreMessages();
        }
      }
      if (_scrollController.offset > 200 && !_showScrollToBottom) {
        setState(() => _showScrollToBottom = true);
      } else if (_scrollController.offset <= 200 && _showScrollToBottom) {
        setState(() => _showScrollToBottom = false);
      }
      if (_scrollController.hasClients && _scrollController.offset <= 60) {
        _markMessagesAsRead(_latestConversations);
      }
    });

    // Start watching typing / recording participants
    final myUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final complaintId = widget.complaint.complaintId;
    _participantsSub = _typingService
        .watchActiveParticipants(
      complaintId: complaintId,
      myUid: myUid,
      nameResolver: (uid, role) {
        final u = widget.users.where((x) => x.uid == uid).firstOrNull;
        if (u != null && u.name.isNotEmpty) return u.name;
        if (uid == widget.complaint.userId) {
          return ref.read(userProvider).user.value?.name ?? 'Resident';
        }
        if (uid == widget.complaint.assignedTechnicianId) {
          return widget.complaint.assignedTechnicianName ?? 'Technician';
        }
        if (role == 'manager') return 'Manager';
        if (role == 'technician') return 'Technician';
        return 'Resident';
      },
    )
        .listen((participants) {
      if (mounted) {
        final wasEmpty = _activeParticipants.isEmpty;
        setState(() => _activeParticipants = participants);
        if (wasEmpty &&
            participants.isNotEmpty &&
            _scrollController.hasClients &&
            _scrollController.offset <= 60) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      }
    });

    // Broadcast our own typing state on controller changes
    messageController.addListener(() {
      if (mounted) setState(() {});
      _typingDebounce?.cancel();
      final text = messageController.text;
      final residentName =
          ref.read(userProvider).user.value?.name ?? 'Resident';
      if (text.isNotEmpty) {
        _typingService.setTyping(
          complaintId: complaintId,
          uid: myUid,
          isTyping: true,
          name: residentName,
          role: 'resident',
        );
        _typingDebounce = Timer(const Duration(seconds: 3), () {
          _typingService.setTyping(
            complaintId: complaintId,
            uid: myUid,
            isTyping: false,
          );
        });
      } else {
        _typingService.setTyping(
          complaintId: complaintId,
          uid: myUid,
          isTyping: false,
        );
      }
    });
  }

  @override
  void dispose() {
    _participantsSub?.cancel();
    _localMessagesSub?.cancel();
    unawaited(_remoteUnsentMessagesSub?.dispose());
    _typingDebounce?.cancel();
    // Clear our typing state on exit
    final myUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    _typingService.setTyping(
      complaintId: widget.complaint.complaintId,
      uid: myUid,
      isTyping: false,
    );
    _typingService.setRecording(
      complaintId: widget.complaint.complaintId,
      uid: myUid,
      isRecording: false,
    );
    _typingService.dispose();
    _scrollController.dispose();
    messageController.dispose();
    focusNode.dispose();
    super.dispose();
  }

  Future<void> _applyRemoteUnsentMessage(
    String messageId,
    Map<String, dynamic> _,
  ) async {
    final service = ChatLocalDbService.instance;
    if (mounted) {
      setState(() {
        _locallyDeletedMessageIds.add(messageId);
        _cachedLocalMessages.removeWhere((message) => message.id == messageId);
        _latestConversations.removeWhere((message) => message.id == messageId);
      });
    }
    await service.deleteChatMessage(
      messageId,
      widget.complaint.complaintId,
    );
  }

  String? _replyLocalMediaPath(ComplaintConversation? message) {
    if (message == null) return null;
    for (final path in message.localMediaPaths) {
      if (File(path).existsSync()) return path;
    }
    for (final url in message.replyMediaUrls) {
      if (File(url).existsSync()) return url;
    }
    return null;
  }

  Future<void> _sendVoiceNote(
    File audioFile,
    int durationSeconds,
    Complaint complaint,
    ComplaintController complaintNotifier,
  ) async {
    final messageId = const Uuid().v4();
    final replyMsg = _replyingTo;
    setState(() => _replyingTo = null);

    final userState = ref.read(userProvider);
    final residentUser = widget.users.firstWhere(
      (element) => element.uid == complaint.userId,
      orElse: () => userState.user.value!,
    );

    var optimisticConversation = ComplaintConversation(
      id: messageId,
      complaintId: complaint.complaintId,
      createdAt: DateTime.now(),
      message: '',
      imageUrl: '',
      voiceNoteUrl: audioFile.path,
      localMediaPaths: [audioFile.path],
      mediaType: 'voice_note',
      voiceNoteDurationSeconds: durationSeconds,
      isManger: false,
      uid: FirebaseAuth.instance.currentUser?.uid ?? '',
      authorRole: 'resident',
      authorName: residentUser.name,
      isPending: true,
      uploadStatus: 'uploading',
      downloadStatus: 'completed',
      transferProgress: 0,
      repliedToMsgId: replyMsg?.id,
      repliedToText: replyMsg != null
          ? (replyMsg.message.isNotEmpty
              ? replyMsg.message
              : ComplaintPreviewHelper.formatLastMessage(replyMsg))
          : null,
      repliedToSenderName: replyMsg != null
          ? (replyMsg.authorRole == 'technician'
              ? 'Technician'
              : (replyMsg.isManger ? 'Manager' : 'Resident'))
          : null,
      repliedToImageUrl: replyMsg?.replyMediaUrls.isNotEmpty == true
          ? replyMsg!.replyMediaUrls.first
          : null,
      repliedToImageUrls: replyMsg?.replyMediaUrls ?? const [],
      repliedToThumbUrl: replyMsg?.thumbUrl,
      repliedToLocalMediaPath: _replyLocalMediaPath(replyMsg),
    );

    final pendingItem = _PendingUploadItem(
      conversation: optimisticConversation,
      uploadTasks: [],
      progress: 0.0,
    );

    setState(() {
      _pendingUploads[messageId] = pendingItem;
    });

    _scrollController.animateTo(
      0.0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );

    try {
      await ChatLocalDbService.instance
          .insertOrUpdateChatMessage(optimisticConversation);
    } catch (e) {
      debugPrint('Failed to persist optimistic voice note: $e');
    }

    late final File savedVoice;
    try {
      savedVoice = await ChatMediaStorageService.instance.saveMedia(
        audioFile,
        ChatMediaType.voiceNote,
        customFileName: 'PTT_$messageId',
        isSent: true,
      );
      _sentMediaCache[messageId] = [savedVoice.path];
      optimisticConversation = optimisticConversation.copyWith(
        voiceNoteUrl: savedVoice.path,
        localMediaPaths: [savedVoice.path],
      );
      pendingItem.conversation = optimisticConversation;
      await ChatLocalDbService.instance
          .insertOrUpdateChatMessage(optimisticConversation);
    } catch (e) {
      debugPrint('Failed to save voice note locally: $e');
      final failedMessage = _failedDeliveryMessage(optimisticConversation, e);
      pendingItem.conversation = failedMessage;
      await ChatLocalDbService.instance
          .insertOrUpdateChatMessage(failedMessage);
      if (mounted) setState(() {});
      return;
    }

    final storageRef = FirebaseStorage.instance
        .ref()
        .child('complaints/${complaint.complaintId}/voice_$messageId.m4a');
    final uploadTask = storageRef.putFile(savedVoice);
    pendingItem.uploadTasks.add(uploadTask);

    uploadTask.snapshotEvents.listen((snapshot) {
      if (!mounted || !_pendingUploads.containsKey(messageId)) return;
      if (snapshot.totalBytes > 0) {
        setState(() {
          _pendingUploads[messageId]?.progress =
              snapshot.bytesTransferred / snapshot.totalBytes;
        });
      }
    });

    try {
      final taskSnapshot = await _waitForUpload(uploadTask);
      final voiceUrl = await taskSnapshot.ref.getDownloadURL();

      if (!_pendingUploads.containsKey(messageId)) return;

      final finalConversation = optimisticConversation.copyWith(
        voiceNoteUrl: voiceUrl,
        isPending: true,
        isFailed: false,
        uploadStatus: 'pending',
        transferProgress: 1.0,
      );
      pendingItem.conversation = finalConversation;

      await ChatLocalDbService.instance
          .insertOrUpdateChatMessage(finalConversation);

      if (!mounted) return;

      await _commitComplaintMessage(
        message: finalConversation,
        complaint: complaint,
        controller: complaintNotifier,
      );
    } catch (e) {
      debugPrint('Voice note upload failed or cancelled: $e');
      final failedMessage = _failedDeliveryMessage(optimisticConversation, e);
      pendingItem.conversation = failedMessage;
      try {
        await ChatLocalDbService.instance
            .insertOrUpdateChatMessage(failedMessage);
      } catch (dbError) {
        debugPrint('Failed to persist voice note failure: $dbError');
      }
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _uploadImagesAndSend({
    required String messageId,
    required List<File> images,
    required ComplaintConversation optimisticConversation,
    required Complaint complaint,
    required ComplaintController complaintNotifier,
  }) async {
    final tasks = <UploadTask>[];
    final uploadedBytes = List<int>.filled(images.length, 0);
    final totalBytes = List<int>.filled(images.length, 0);
    var persistedMessage = optimisticConversation;
    try {
      final pendingItem = _pendingUploads[messageId];
      if (pendingItem == null) return;
      persistedMessage = optimisticConversation.copyWith(
        isPending: true,
        isFailed: false,
        uploadStatus: 'uploading',
        transferProgress: 0,
      );
      pendingItem.conversation = persistedMessage;
      await ChatLocalDbService.instance
          .insertOrUpdateChatMessage(persistedMessage);

      final localFiles = images;
      if (localFiles.any((file) => !file.existsSync())) {
        throw StateError('A selected media file is no longer available');
      }
      final localPaths = localFiles.map((file) => file.path).toList();
      final fileSize = localFiles.fold<int>(
        0,
        (total, file) => total + file.lengthSync(),
      );
      persistedMessage = optimisticConversation.copyWith(
        isPending: true,
        isFailed: false,
        uploadStatus: 'uploading',
        transferProgress: 0,
        localMediaPaths: localPaths,
        fileSizeBytes: fileSize,
      );
      pendingItem.conversation = persistedMessage;
      pendingItem.sizeText =
          '0.0 / ${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
      await ChatLocalDbService.instance
          .insertOrUpdateChatMessage(persistedMessage);

      // thumb_url per video index (populated before video upload)
      final thumbUrls = <int, String>{};

      for (var i = 0; i < localFiles.length; i++) {
        final isVideo = ChatMediaStorageService.isVideoPath(localFiles[i].path);
        final ext = ChatMediaStorageService.getExtension(localFiles[i].path);

        // ── Pre-generate & upload video thumbnail (thumb first) ──────────
        if (isVideo) {
          try {
            final thumbFile =
                await ChatMediaStorageService.generateVideoThumbnail(
              localFiles[i].path,
            );
            if (thumbFile != null) {
              final thumbRef = FirebaseStorage.instance.ref().child(
                    'complaints/${complaint.complaintId}/thumb_${messageId}_$i.jpg',
                  );
              await thumbRef.putFile(
                thumbFile,
                SettableMetadata(contentType: 'image/jpeg'),
              );
              thumbUrls[i] = await thumbRef.getDownloadURL();
            }
          } catch (e) {
            debugPrint('Thumb generation/upload skipped: $e');
          }
        }

        final storageRef = FirebaseStorage.instance.ref().child(
            'complaints/${complaint.complaintId}/${isVideo ? "video" : "image"}_${messageId}_$i$ext');
        final task = storageRef.putFile(localFiles[i]);
        tasks.add(task);
        pendingItem.uploadTasks.add(task);
        final index = i;
        task.snapshotEvents.listen((snapshot) {
          if (!mounted || !_pendingUploads.containsKey(messageId)) return;
          uploadedBytes[index] = snapshot.bytesTransferred;
          totalBytes[index] = snapshot.totalBytes;
          final totalUploaded = uploadedBytes.fold<int>(0, (a, b) => a + b);
          final totalSize = totalBytes.fold<int>(0, (a, b) => a + b);
          if (totalSize > 0) {
            final progress = (totalUploaded / totalSize).clamp(0.0, 1.0);
            final uploadedMb =
                (totalUploaded / (1024 * 1024)).toStringAsFixed(1);
            final totalMb = (totalSize / (1024 * 1024)).toStringAsFixed(1);
            setState(() {
              pendingItem.progress = progress;
              pendingItem.sizeText = '$uploadedMb / $totalMb MB';
            });
          }
        });
      }

      final List<String> uploadedUrls = [];
      for (final task in tasks) {
        final snap = await _waitForUpload(task);
        final url = await snap.ref.getDownloadURL();
        uploadedUrls.add(url);
      }

      if (!_pendingUploads.containsKey(messageId)) return;

      final List<String> uploadedImageUrls = [];
      final List<String> uploadedVideoUrls = [];
      for (int i = 0; i < uploadedUrls.length; i++) {
        if (ChatMediaStorageService.isVideoPath(localFiles[i].path)) {
          uploadedVideoUrls.add(uploadedUrls[i]);
        } else {
          uploadedImageUrls.add(uploadedUrls[i]);
        }
      }

      _sentMediaCache[messageId] = localPaths;
      final finalConversation = persistedMessage.copyWith(
        imageUrl: uploadedImageUrls.isNotEmpty
            ? uploadedImageUrls.first
            : (uploadedVideoUrls.isNotEmpty ? uploadedVideoUrls.first : ''),
        imageUrls: uploadedImageUrls,
        videoUrls: uploadedVideoUrls,
        mediaType: uploadedVideoUrls.isNotEmpty
            ? (uploadedImageUrls.isNotEmpty ? 'mixed' : 'video')
            : 'photo',
        isPending: true,
        isFailed: false,
        uploadStatus: 'pending',
        transferProgress: 1.0,
        localMediaPaths: localPaths,
        downloadStatus: 'completed',
        thumbUrl: thumbUrls.isNotEmpty ? thumbUrls.values.first : null,
      );

      pendingItem.conversation = finalConversation;
      await ChatLocalDbService.instance
          .insertOrUpdateChatMessage(finalConversation);

      if (!mounted) return;

      await _commitComplaintMessage(
        message: finalConversation,
        complaint: complaint,
        controller: complaintNotifier,
      );
    } catch (e) {
      debugPrint('Error uploading images or cancelled: $e');
      final failedMessage = _failedDeliveryMessage(persistedMessage, e);
      final pendingItem = _pendingUploads[messageId];
      if (pendingItem != null) pendingItem.conversation = failedMessage;
      try {
        await ChatLocalDbService.instance
            .insertOrUpdateChatMessage(failedMessage);
      } catch (dbError) {
        debugPrint('Failed to persist upload failure: $dbError');
      }
      if (mounted) {
        setState(() {});
      }
    }
  }

  void _scrollToMessage(String msgId) {
    final key = _messageKeys[msgId];
    if (key != null && key.currentContext != null) {
      Scrollable.ensureVisible(
        key.currentContext!,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        alignment: 0.5,
      );
      setState(() {
        _selectedMsgId = msgId;
      });
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) setState(() => _selectedMsgId = null);
      });
    }
  }

  void _markMessagesAsRead(List<ComplaintConversation> conversations) {
    final complaintId = widget.complaint.complaintId;
    final myUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (myUid.isEmpty) return;
    final currentRole = ref.read(userProvider).user.value?.userType ?? '';
    final unreadMessages = conversations
        .where((message) => isUnreadIncomingChatMessage(
              message,
              currentUid: myUid,
              currentRole: currentRole,
            ))
        .toList();
    if (unreadMessages.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(() async {
        try {
          await ref
              .read(complainrControllerProvider.notifier)
              .markConversationMessagesRead(
                complaintId: complaintId,
                messageIds:
                    unreadMessages.map((message) => message.id).toList(),
                readerUid: myUid,
              );
          for (final message in unreadMessages) {
            final readByUids = {...message.readByUids, myUid}.toList();
            final isRead = message.recipientUids.isEmpty ||
                message.recipientUids.every(readByUids.contains);
            await ChatLocalDbService.instance.insertOrUpdateChatMessage(
              message.copyWith(readByUids: readByUids, isRead: isRead),
            );
          }
        } catch (e) {
          debugPrint('Failed to mark complaint messages as read: $e');
        }
      }());
    });
  }

  Future<void> _manuallyCloseTicket(String estateId, String complaintId) async {
    if (widget.complaint.status == StatusType.pendingApproval ||
        widget.complaint.status == StatusType.pendingSignoff) {
      await showDialog(
        context: context,
        builder: (context) => const ManagerActionConfirmDialog(
          title: 'Pending Resolution',
          subtitle: 'Cannot close ticket yet',
          description:
              'Cannot close ticket while pending approval or sign-off. Please review and resolve the pending items first.',
          confirmText: 'Understood',
          cancelText: '',
          iconData: Icons.lock_clock_rounded,
        ),
      );
      return;
    }

    final isAssigned = (widget.complaint.assignedTechnicianId != null &&
            widget.complaint.assignedTechnicianId!.isNotEmpty) ||
        widget.complaint.status == StatusType.assigned ||
        widget.complaint.status == StatusType.inProgress ||
        widget.complaint.status == StatusType.assessment;

    if (isAssigned) {
      final techName =
          widget.complaint.assignedTechnicianName?.isNotEmpty == true
              ? ' (${widget.complaint.assignedTechnicianName})'
              : '';
      await showDialog(
        context: context,
        builder: (context) => ManagerActionConfirmDialog(
          title: 'Ticket In Progress',
          subtitle: 'Cannot close an assigned complaint',
          description:
              'A technician has already been assigned to this ticket$techName. '
              'Assigned complaints cannot be closed by residents. If you no longer require assistance, please message management in this chat.',
          confirmText: 'Understood',
          cancelText: '',
          iconData: Icons.engineering_rounded,
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => const ManagerActionConfirmDialog(
        title: 'Close Ticket',
        subtitle: 'Are you sure you want to close this ticket?',
        description:
            'You will not be able to send new messages once the ticket is closed.',
        confirmText: 'Close Ticket',
        cancelText: 'Cancel',
        isDelete: true,
      ),
    );

    if (confirm != true) return;

    try {
      final closingUid = FirebaseAuth.instance.currentUser?.uid ?? '';
      if (mounted) {
        setState(() {
          widget.complaint.status = 'Closed';
        });
      }

      final db = FirebaseFirestore.instance;
      await SafeFirestore.write(db, (tx) async {
        final complaintRef = db
            .collection('estates')
            .doc(estateId)
            .collection('complaints')
            .doc(complaintId);

        tx.update(complaintRef, {'status': 'Closed'});

        final msgId = const Uuid().v4();
        final msgRef = complaintRef.collection('conversations').doc(msgId);
        tx.set(msgRef, {
          'id': msgId,
          'complaint_id': complaintId,
          'created_at': Timestamp.now(),
          'message': 'system:closed_by_resident',
          'image_url': '',
          'is_manger': false,
          'uid': closingUid,
        });
      });
      if (closingUid.isNotEmpty) {
        await ref
            .read(complainrControllerProvider.notifier)
            .notifyComplaintClosed(
              complaint: widget.complaint,
              closedByUid: closingUid,
            );
      }
    } catch (e) {
      debugPrint('Error manually closing ticket: $e');
    }
  }

  // ---------------------------------------------------------------------
  // Small reusable style helpers (pure UI — no business logic here)
  // ---------------------------------------------------------------------

  BoxDecoration _softCardDecoration({Color? color, double radius = 18}) {
    return BoxDecoration(
      color: color ?? Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(networkProvider, (previous, next) {
      if (previous?.isOnline != true && next.isOnline) {
        unawaited(_drainRetryableOutbox());
      }
    });
    EstateUser estate = widget.users.firstWhere(
      (element) =>
          element.estateId == widget.complaint.estateId &&
          element.userType == UserType.manager,
      orElse: () => widget.users.isNotEmpty
          ? widget.users.first
          : EstateUser(
              uid: 'manager',
              phoneNumber: '',
              name: 'Estate Manager',
              estateId: widget.complaint.estateId,
              userType: UserType.manager,
              imageUrl: '',
              address: '',
              password: '',
            ),
    );

    final userState = ref.read(userProvider);
    final complaintNotifier = ref.read(complainrControllerProvider.notifier);
    final complaintState = ref.watch(complainrControllerProvider);
    final estateState = ref.watch(estateProvider);

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('estates')
          .doc(widget.complaint.estateId)
          .collection('complaints')
          .doc(widget.complaint.complaintId)
          .snapshots(),
      builder: (context, snapshot) {
        Complaint complaint = widget.complaint;
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          if (data != null) {
            complaint = Complaint.fromMap(data);
          }
        }

        final isClosed =
            complaint.status.toLowerCase() == StatusType.close.toLowerCase() ||
                complaint.status.toLowerCase() ==
                    StatusType.completed.toLowerCase() ||
                complaint.status.toLowerCase() == 'closed';

        return Stack(
          children: [
            Scaffold(
              backgroundColor: AppColors.bgBase,
              appBar: AppBar(
                elevation: 0,
                scrolledUnderElevation: 0,
                backgroundColor: AppColors.bgBase,
                surfaceTintColor: AppColors.bgBase,
                leadingWidth: 54,
                leading: Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: CircleBackButton(
                    onTap: () => Navigator.pop(context),
                  ),
                ),
                titleSpacing: 0,
                title: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showDetailsBottomSheet(
                    context,
                    complaint,
                    complaintNotifier,
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 40,
                        width: 40,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [AppColors.primary, AppColors.teal],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: ClipOval(
                          child: Container(
                            color: Colors.white,
                            padding: const EdgeInsets.all(1.5),
                            child: ClipOval(
                              child: estate.imageUrl.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: estate.imageUrl,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) =>
                                          const LoadingImage(),
                                      errorWidget: (context, url, error) =>
                                          const Icon(Icons.error),
                                    )
                                  : Container(
                                      color: Colors.grey.shade200,
                                      child: Icon(Icons.business,
                                          color: Colors.grey.shade500),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              estateState.estate.valueOrNull?.name ??
                                  estate.name,
                              style: AppTextStyles.titleRegular
                                  .copyWith(letterSpacing: -0.2),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (estate.address.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 1),
                                child: Row(
                                  children: [
                                    Icon(Icons.place_outlined,
                                        size: 11, color: AppColors.textMuted),
                                    const SizedBox(width: 2),
                                    Expanded(
                                      child: Text(
                                        estate.address,
                                        style: AppTextStyles.subtitleRegular
                                            .copyWith(
                                                color: AppColors.textMuted),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert_rounded,
                        color: AppColors.textPrimary),
                    color: AppColors.surface,
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: AppColors.border),
                    ),
                    position: PopupMenuPosition.under,
                    onSelected: (value) {
                      if (value == 'info') {
                        _showDetailsBottomSheet(
                          context,
                          complaint,
                          complaintNotifier,
                        );
                      } else if (value == 'close') {
                        _manuallyCloseTicket(
                          estate.estateId,
                          complaint.complaintId,
                        );
                      }
                    },
                    itemBuilder: (BuildContext context) => [
                      PopupMenuItem<String>(
                        value: 'info',
                        child: Text(
                          'Ticket Details',
                          style: AppTextStyles.subtitleRegular,
                        ),
                      ),
                      if (!isClosed)
                        PopupMenuItem<String>(
                          value: 'close',
                          child: Text(
                            'Close Ticket',
                            style: AppTextStyles.subtitleRegular
                                .copyWith(color: AppColors.statusError),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              body: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    children: [
                      // Sleek top info bar
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: _softCardDecoration(radius: 18),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(Icons.topic_outlined,
                                  size: 16, color: AppColors.primary),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                complaint.subjectOfMatter,
                                style: AppTextStyles.titleRegular,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (complaint.priority != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 5),
                                decoration: BoxDecoration(
                                  color: _getPriorityColor(complaint.priority)
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color:
                                          _getPriorityColor(complaint.priority)
                                              .withValues(alpha: 0.3)),
                                ),
                                child: Text(
                                  complaint.priority!.toUpperCase(),
                                  style: AppTextStyles.titleRegular.copyWith(
                                      fontSize: 9.rf,
                                      color:
                                          _getPriorityColor(complaint.priority),
                                      letterSpacing: 0.3),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            buildStatusWidget(complaint.status),
                          ],
                        ),
                      ),

                      if (complaint.status == StatusType.pendingSignoff)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          padding: const EdgeInsets.all(16),
                          decoration: _softCardDecoration(
                                  color: AppColors.teal.withValues(alpha: 0.06),
                                  radius: 18)
                              .copyWith(
                            border: Border.all(
                                color: AppColors.teal.withValues(alpha: 0.2)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: AppColors.teal
                                          .withValues(alpha: 0.15),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                        Icons.check_circle_outline_rounded,
                                        color: AppColors.teal,
                                        size: 16),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Job Ready for Sign-off',
                                      style: AppTextStyles.titleRegular
                                          .copyWith(color: AppColors.teal),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'The technician has completed the tasks. Please verify and sign off to close this complaint.',
                                style: AppTextStyles.subtitleRegular.copyWith(
                                    color: Colors.grey.shade700, height: 1.3),
                              ),
                              const SizedBox(height: 12),
                              _primaryActionButton(
                                label: "Sign-off (Job Completed)",
                                icon: Icons.verified_outlined,
                                color: AppColors.teal,
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (context) =>
                                        const ManagerActionConfirmDialog(
                                      title: 'Sign-off & Close Ticket',
                                      subtitle:
                                          'Are you sure you want to sign off on this job?',
                                      description:
                                          'Signing off confirms that the work has been satisfactorily completed and will close this complaint ticket. You will not be able to send further messages.',
                                      confirmText: 'Sign-off & Close',
                                      cancelText: 'Cancel',
                                      isDelete: false,
                                    ),
                                  );

                                  if (confirm != true) return;

                                  try {
                                    await complaintNotifier.signOffComplaint(
                                      complaint.complaintId,
                                      userState.user.value!.uid,
                                    );
                                  } catch (_) {}
                                },
                              ),
                            ],
                          ),
                        ),

                      // Messages Area
                      Expanded(
                        child: Stack(
                          children: [
                            NotificationListener<ScrollNotification>(
                              onNotification: (notification) {
                                if (notification is ScrollStartNotification) {
                                  FocusScope.of(context).unfocus();
                                }
                                return false;
                              },
                              child: StreamBuilder<
                                  QuerySnapshot<ComplaintConversation>>(
                                stream: complaintNotifier
                                    .getComplaintConversationById(
                                        complaint.complaintId,
                                        limit: _messageLimit),
                                builder: (context, snapshot) {
                                  if (!_localMessagesReady &&
                                      _cachedLocalMessages.isEmpty &&
                                      _pendingUploads.isEmpty) {
                                    return const SleekChatLoadingView();
                                  }
                                  if (snapshot.hasData) {
                                    final docs = snapshot.data!.docs;
                                    _hasMore = docs.length >= _messageLimit;
                                    final myUid =
                                        userState.user.value?.uid ?? '';
                                    List<ComplaintConversation>
                                        conversations = snapshot.data!.docs
                                            .map((e) {
                                              final data = e.data();
                                              data.isPending =
                                                  e.metadata.hasPendingWrites;
                                              return data;
                                            })
                                            .where((c) =>
                                                !c.deletedForUids
                                                    .contains(myUid) &&
                                                !c.isInternal)
                                            .map((c) =>
                                                _enrichWithLocalMedia(c, myUid))
                                            .toList();

                                    try {
                                      ChatLocalDbService.instance
                                          .syncRemoteMessages(conversations);
                                    } catch (e) {
                                      debugPrint(
                                          'Error syncing chat to SQLite: $e');
                                    }

                                    final serverIds = conversations
                                        .where((c) => !c.isPending)
                                        .map((c) => c.id)
                                        .toSet();
                                    _pendingUploads.removeWhere(
                                        (id, _) => serverIds.contains(id));

                                    final allConversations =
                                        _composeVisibleMessages(
                                            conversations, myUid);
                                    _isLoadingMore = false;
                                    _latestConversations = allConversations;

                                    if (_lastMessageCount > 0 &&
                                        allConversations.length >
                                            _lastMessageCount) {
                                      WidgetsBinding.instance
                                          .addPostFrameCallback((_) {
                                        if (_scrollController.hasClients &&
                                            _scrollController.offset <= 60) {
                                          _scrollController.animateTo(
                                            0.0,
                                            duration: const Duration(
                                                milliseconds: 250),
                                            curve: Curves.easeOutCubic,
                                          );
                                        }
                                      });
                                    }
                                    _lastMessageCount = allConversations.length;

                                    final isAtBottom =
                                        !_scrollController.hasClients ||
                                            _scrollController.offset <= 60;
                                    if (isAtBottom) {
                                      _markMessagesAsRead(allConversations);
                                    }

                                    return _buildMessageList(context, userState,
                                        allConversations, complaint, estate,
                                        isClosed: isClosed);
                                  } else {
                                    final myUid =
                                        userState.user.value?.uid ?? '';
                                    final initialData =
                                        List<ComplaintConversation>.from(
                                                widget.complaintConversation)
                                            .where((c) =>
                                                !c.deletedForUids
                                                    .contains(myUid) &&
                                                !c.isInternal)
                                            .toList();
                                    final effectiveLocal =
                                        _cachedLocalMessages.isNotEmpty
                                            ? _cachedLocalMessages
                                            : initialData;

                                    if (snapshot.connectionState ==
                                            ConnectionState.waiting &&
                                        effectiveLocal.isEmpty &&
                                        _pendingUploads.isEmpty) {
                                      return const SleekChatLoadingView();
                                    }

                                    final serverIds = effectiveLocal
                                        .where((c) =>
                                            !c.isPending &&
                                            c.uploadStatus == 'completed')
                                        .map((c) => c.id)
                                        .toSet();
                                    _pendingUploads.removeWhere(
                                        (id, _) => serverIds.contains(id));

                                    final allConversations =
                                        _composeVisibleMessages(
                                            effectiveLocal, myUid);
                                    _latestConversations = allConversations;

                                    return _buildMessageList(context, userState,
                                        allConversations, complaint, estate,
                                        isClosed: isClosed);
                                  }
                                },
                              ),
                            ),
                            if (_showScrollToBottom)
                              Builder(builder: (context) {
                                final myUid = userState.user.value?.uid ??
                                    FirebaseAuth.instance.currentUser?.uid ??
                                    '';
                                final currentRole =
                                    userState.user.value?.userType ?? '';
                                final unreadBelowCount =
                                    _latestConversations.where((msg) {
                                  return isUnreadIncomingChatMessage(
                                    msg,
                                    currentUid: myUid,
                                    currentRole: currentRole,
                                  );
                                }).length;

                                return Positioned(
                                  right: 16,
                                  bottom: 16,
                                  child: Badge(
                                    label: Text(
                                      '$unreadBelowCount',
                                      style: AppTextStyles.subtitleRegular
                                          .copyWith(color: Colors.white),
                                    ),
                                    isLabelVisible: unreadBelowCount > 0,
                                    backgroundColor: const Color(0xFFEF4444),
                                    child: FloatingActionButton(
                                      mini: true,
                                      elevation: 2,
                                      backgroundColor: AppColors.primary,
                                      child: const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: Colors.white,
                                          size: 22),
                                      onPressed: () {
                                        _scrollController.animateTo(
                                          0,
                                          duration:
                                              const Duration(milliseconds: 300),
                                          curve: Curves.easeOutCubic,
                                        );
                                        _markMessagesAsRead(
                                            _latestConversations);
                                      },
                                    ),
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),

                      // Input Area
                      if (isClosed)
                        Container(
                          width: double.infinity,
                          color: AppColors.surface,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 16),
                          child: SafeArea(
                            top: false,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade100,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.lock_outline_rounded,
                                      color: AppColors.textMuted, size: 15),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'This complaint is closed',
                                  style: AppTextStyles.subtitleRegular
                                      .copyWith(color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            border: Border(
                              top: BorderSide(color: AppColors.border),
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                          child: SafeArea(
                            top: false,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (messageController.text.trim().isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: ChatLinkPreview(
                                      text: messageController.text,
                                      debounce:
                                          const Duration(milliseconds: 450),
                                    ),
                                  ),
                                if (_selectedImages.isNotEmpty) ...[
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color: AppColors.border
                                              .withValues(alpha: 0.5)),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                '${_selectedImages.length}/5 photos attached',
                                                style: AppTextStyles
                                                    .subtitleRegular,
                                              ),
                                              GestureDetector(
                                                onTap: () => setState(() =>
                                                    _selectedImages.clear()),
                                                child: Text(
                                                  'Remove all',
                                                  style: AppTextStyles
                                                      .titleRegular
                                                      .copyWith(
                                                          color: Colors
                                                              .red.shade600),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        SizedBox(
                                          height: 70,
                                          child: ListView.separated(
                                            scrollDirection: Axis.horizontal,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 4),
                                            itemCount: _selectedImages.length +
                                                (_selectedImages.length < 5
                                                    ? 1
                                                    : 0),
                                            separatorBuilder: (_, __) =>
                                                const SizedBox(width: 8),
                                            itemBuilder: (context, index) {
                                              if (index ==
                                                  _selectedImages.length) {
                                                return GestureDetector(
                                                  onTap: _showAttachmentMenu,
                                                  child: Container(
                                                    width: 70,
                                                    height: 70,
                                                    decoration: BoxDecoration(
                                                      color:
                                                          Colors.grey.shade50,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                      border: Border.all(
                                                        color: AppColors.border,
                                                      ),
                                                    ),
                                                    child: Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Icon(
                                                            Icons
                                                                .add_photo_alternate_outlined,
                                                            color: AppColors
                                                                .primary,
                                                            size: 22),
                                                        const SizedBox(
                                                            height: 2),
                                                        Text(
                                                          'Add',
                                                          style: AppTextStyles
                                                              .titleRegular
                                                              .copyWith(
                                                                  color: AppColors
                                                                      .primary),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              }
                                              final file =
                                                  _selectedImages[index];
                                              final isVid =
                                                  ChatMediaStorageService
                                                      .isVideoPath(file.path);
                                              return Stack(
                                                children: [
                                                  ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                    child: isVid
                                                        ? Container(
                                                            width: 70,
                                                            height: 70,
                                                            color:
                                                                Colors.black87,
                                                            child: const Center(
                                                              child: Icon(
                                                                  Icons
                                                                      .videocam_rounded,
                                                                  color: Colors
                                                                      .white,
                                                                  size: 28),
                                                            ),
                                                          )
                                                        : Image.file(
                                                            file,
                                                            width: 70,
                                                            height: 70,
                                                            fit: BoxFit.cover,
                                                          ),
                                                  ),
                                                  Positioned(
                                                    top: 4,
                                                    right: 4,
                                                    child: GestureDetector(
                                                      onTap: () {
                                                        setState(() {
                                                          _selectedImages
                                                              .removeAt(index);
                                                        });
                                                      },
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .all(3),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: Colors.black
                                                              .withValues(
                                                                  alpha: 0.65),
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                        child: const Icon(
                                                          Icons.close,
                                                          size: 12,
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                if (_replyingTo != null) ...[
                                  GestureDetector(
                                    onTap: () =>
                                        _scrollToMessage(_replyingTo!.id),
                                    behavior: HitTestBehavior.opaque,
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 6),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.04),
                                        border: Border(
                                          left: BorderSide(
                                            color: AppColors.primary,
                                            width: 3,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const SizedBox(height: 6),
                                                Text(
                                                  _replyingTo!.isManger
                                                      ? 'Manager'
                                                      : 'You',
                                                  style: AppTextStyles
                                                      .titleRegular
                                                      .copyWith(
                                                          color: AppColors
                                                              .primary),
                                                ),
                                                const SizedBox(height: 2),
                                                Row(
                                                  children: [
                                                    if (_replyingTo!
                                                                .voiceNoteUrl !=
                                                            null &&
                                                        _replyingTo!
                                                            .voiceNoteUrl!
                                                            .isNotEmpty) ...[
                                                      Icon(
                                                        Icons.mic,
                                                        size: 16,
                                                        color: AppColors
                                                            .textSecondary,
                                                      ),
                                                      const SizedBox(width: 4),
                                                    ],
                                                    if (_replyingTo!
                                                        .isVideo) ...[
                                                      Icon(
                                                        Icons.videocam_rounded,
                                                        size: 16,
                                                        color: AppColors
                                                            .textSecondary,
                                                      ),
                                                      const SizedBox(width: 4),
                                                    ] else if (_replyingTo!
                                                            .imageUrls
                                                            .isNotEmpty ||
                                                        _replyingTo!.imageUrl
                                                            .isNotEmpty) ...[
                                                      Icon(
                                                        Icons.photo,
                                                        size: 16,
                                                        color: AppColors
                                                            .textSecondary,
                                                      ),
                                                      const SizedBox(width: 4),
                                                    ],
                                                    Expanded(
                                                      child: Text(
                                                        ComplaintPreviewHelper
                                                            .formatLastMessage(
                                                                _replyingTo),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: AppTextStyles
                                                            .subtitleRegular,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                              ],
                                            ),
                                          ),
                                          Builder(
                                            builder: (context) {
                                              final rImgs = _replyingTo!
                                                      .imageUrls.isNotEmpty
                                                  ? _replyingTo!.imageUrls
                                                  : _replyingTo!.replyMediaUrls;
                                              if (rImgs.isEmpty)
                                                return const SizedBox();
                                              return Container(
                                                margin: const EdgeInsets.only(
                                                    right: 12),
                                                child: Stack(
                                                  children: [
                                                    ReplyMediaThumbnail(
                                                      mediaUrl: rImgs.first,
                                                      thumbUrl:
                                                          _replyingTo!.thumbUrl,
                                                      localMediaPath:
                                                          _replyLocalMediaPath(
                                                              _replyingTo),
                                                      isVideo: _replyingTo!
                                                              .videoUrls
                                                              .contains(rImgs
                                                                  .first) ||
                                                          ChatMediaStorageService
                                                              .isVideoPath(rImgs
                                                                  .first) ||
                                                          _replyingTo!.thumbUrl
                                                                  ?.isNotEmpty ==
                                                              true,
                                                      size: 36,
                                                    ),
                                                    if (rImgs.length > 1)
                                                      Positioned(
                                                        right: 0,
                                                        bottom: 0,
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal: 3,
                                                                  vertical: 1),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: Colors.black
                                                                .withValues(
                                                                    alpha: 0.7),
                                                            borderRadius:
                                                                const BorderRadius
                                                                    .only(
                                                              topLeft: Radius
                                                                  .circular(4),
                                                              bottomRight:
                                                                  Radius
                                                                      .circular(
                                                                          4),
                                                            ),
                                                          ),
                                                          child: Text(
                                                            '+${rImgs.length}',
                                                            style: AppTextStyles
                                                                .titleRegular
                                                                .copyWith(
                                                                    fontSize:
                                                                        9.rf,
                                                                    color: Colors
                                                                        .white),
                                                          ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              );
                                            },
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                                Icons.close_rounded,
                                                size: 18),
                                            color: AppColors.textSecondary,
                                            onPressed: () {
                                              setState(() {
                                                _replyingTo = null;
                                              });
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                ],
                                if (_editingMsg != null) ...[
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: Colors.grey.shade200),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.edit_rounded,
                                            color: AppColors.primary, size: 16),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Editing message',
                                                style: AppTextStyles
                                                    .titleRegular
                                                    .copyWith(
                                                        color:
                                                            AppColors.primary),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                _editingMsg!.message,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTextStyles
                                                    .subtitleRegular,
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () {
                                            setState(() {
                                              _editingMsg = null;
                                              messageController.clear();
                                            });
                                          },
                                          icon: const Icon(Icons.close_rounded,
                                              size: 18),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                if (_isRecordingVoice)
                                  VoiceRecordingBar(
                                    primaryColor: AppColors.primary,
                                    onRecordingStopped: () {
                                      _typingService.setRecording(
                                        complaintId: complaint.complaintId,
                                        uid: FirebaseAuth
                                                .instance.currentUser?.uid ??
                                            '',
                                        isRecording: false,
                                      );
                                    },
                                    onCancel: () {
                                      setState(() => _isRecordingVoice = false);
                                      _typingService.setRecording(
                                        complaintId: complaint.complaintId,
                                        uid: FirebaseAuth
                                                .instance.currentUser?.uid ??
                                            '',
                                        isRecording: false,
                                      );
                                    },
                                    onSend: (file, duration) async {
                                      _typingService.setRecording(
                                        complaintId: complaint.complaintId,
                                        uid: FirebaseAuth
                                                .instance.currentUser?.uid ??
                                            '',
                                        isRecording: false,
                                      );
                                      await _sendVoiceNote(file, duration,
                                          complaint, complaintNotifier);
                                      if (mounted)
                                        setState(
                                            () => _isRecordingVoice = false);
                                    },
                                  )
                                else
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Container(
                                        margin: const EdgeInsets.only(right: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: AppColors.border
                                                .withValues(alpha: 0.5),
                                          ),
                                        ),
                                        child: IconButton(
                                          onPressed: _showAttachmentMenu,
                                          icon: Icon(
                                            Icons.attach_file_rounded,
                                            color: AppColors.primary,
                                            size: 22,
                                          ),
                                          tooltip:
                                              'Attach photos or videos (up to 5)',
                                        ),
                                      ),
                                      Expanded(
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(28),
                                            border: Border.all(
                                              color: AppColors.border
                                                  .withValues(alpha: 0.5),
                                            ),
                                          ),
                                          child: Form(
                                            key: formKey,
                                            child: TextFormField(
                                              focusNode: focusNode,
                                              style: AppTextStyles.chatRegular(
                                                color: AppColors.textPrimary,
                                              ),
                                              controller: messageController,
                                              minLines: 1,
                                              maxLines: 4,
                                              textInputAction:
                                                  TextInputAction.newline,
                                              decoration: InputDecoration(
                                                filled: true,
                                                fillColor: Colors.transparent,
                                                border: InputBorder.none,
                                                enabledBorder: InputBorder.none,
                                                focusedBorder: InputBorder.none,
                                                errorBorder: InputBorder.none,
                                                focusedErrorBorder:
                                                    InputBorder.none,
                                                contentPadding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 16,
                                                  vertical: 10,
                                                ),
                                                hintStyle: AppTextStyles
                                                    .subtitleRegular
                                                    .copyWith(
                                                        color: AppColors
                                                            .textMuted),
                                                hintText: 'Type a message...',
                                              ),
                                              validator: (value) {
                                                if ((value == null ||
                                                        value.trim().isEmpty) &&
                                                    _selectedImages.isEmpty) {
                                                  return 'Message cannot be empty';
                                                }
                                                return null;
                                              },
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (messageController.text
                                              .trim()
                                              .isNotEmpty ||
                                          _selectedImages.isNotEmpty ||
                                          _editingMsg != null)
                                        Container(
                                          height: 48,
                                          width: 48,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                AppColors.primary,
                                                AppColors.primary
                                                    .withValues(alpha: 0.8)
                                              ],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: AppColors.primary
                                                    .withValues(alpha: 0.3),
                                                blurRadius: 8,
                                                offset: const Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: IconButton(
                                            onPressed: () async {
                                              closeKeyboard(context);
                                              if (formKey.currentState!
                                                      .validate() ||
                                                  _selectedImages.isNotEmpty) {
                                                final attachmentBytes =
                                                    _selectedImages.fold<int>(
                                                  0,
                                                  (total, file) =>
                                                      total + file.lengthSync(),
                                                );
                                                if (attachmentBytes >
                                                    200 * 1024 * 1024) {
                                                  showInfoSnack(
                                                    context: context,
                                                    message:
                                                        'Media attachments must total 200 MB or less.',
                                                  );
                                                  return;
                                                }
                                                final messageText =
                                                    messageController.text;
                                                messageController.clear();
                                                _scrollController.animateTo(
                                                  0.0,
                                                  duration: const Duration(
                                                      milliseconds: 300),
                                                  curve: Curves.easeOut,
                                                );
                                                if (_editingMsg != null) {
                                                  final updated =
                                                      _editingMsg!.copyWith(
                                                    message: messageText,
                                                    isEdited: true,
                                                    createdAt: DateTime.now(),
                                                  );
                                                  setState(() {
                                                    _editingMsg = null;
                                                  });
                                                  await complaintNotifier
                                                      .updateComplaintConversation(
                                                          true,
                                                          updated,
                                                          context);
                                                } else {
                                                  final imagesToUpload =
                                                      List<File>.from(
                                                          _selectedImages);
                                                  final replyMsg = _replyingTo;
                                                  setState(() {
                                                    _selectedImages.clear();
                                                    _replyingTo = null;
                                                  });

                                                  final residentUser =
                                                      widget.users.firstWhere(
                                                    (element) =>
                                                        element.uid ==
                                                        complaint.userId,
                                                    orElse: () =>
                                                        userState.user.value!,
                                                  );

                                                  final messageId =
                                                      const Uuid().v4();

                                                  if (imagesToUpload.isEmpty) {
                                                    await _sendTextOptimistically(
                                                      ComplaintConversation(
                                                        id: messageId,
                                                        complaintId: complaint
                                                            .complaintId,
                                                        createdAt:
                                                            DateTime.now(),
                                                        message: messageText,
                                                        imageUrl: '',
                                                        imageUrls: const [],
                                                        isManger: false,
                                                        uid: userState
                                                            .user.value!.uid,
                                                        authorRole: 'resident',
                                                        authorName:
                                                            residentUser.name,
                                                        repliedToMsgId:
                                                            replyMsg?.id,
                                                        repliedToText: replyMsg !=
                                                                null
                                                            ? (replyMsg.message
                                                                    .isNotEmpty
                                                                ? replyMsg
                                                                    .message
                                                                : ComplaintPreviewHelper
                                                                    .formatLastMessage(
                                                                        replyMsg))
                                                            : null,
                                                        repliedToSenderName: replyMsg !=
                                                                null
                                                            ? (replyMsg.authorRole ==
                                                                    'technician'
                                                                ? 'Technician'
                                                                : (replyMsg
                                                                        .isManger
                                                                    ? 'Manager'
                                                                    : 'Resident'))
                                                            : null,
                                                        repliedToImageUrl: replyMsg
                                                                    ?.replyMediaUrls
                                                                    .isNotEmpty ==
                                                                true
                                                            ? replyMsg!
                                                                .replyMediaUrls
                                                                .first
                                                            : null,
                                                        repliedToImageUrls:
                                                            replyMsg?.replyMediaUrls ??
                                                                const [],
                                                        repliedToThumbUrl:
                                                            replyMsg?.thumbUrl,
                                                        repliedToLocalMediaPath:
                                                            _replyLocalMediaPath(
                                                                replyMsg),
                                                      ),
                                                      complaint,
                                                      complaintNotifier,
                                                    );
                                                  } else {
                                                    final localPaths =
                                                        imagesToUpload
                                                            .map((f) => f.path)
                                                            .toList();
                                                    _sentMediaCache[messageId] =
                                                        localPaths;
                                                    final optimisticConversation =
                                                        ComplaintConversation(
                                                      id: messageId,
                                                      complaintId:
                                                          complaint.complaintId,
                                                      createdAt: DateTime.now(),
                                                      message: messageText,
                                                      imageUrl:
                                                          localPaths.first,
                                                      imageUrls: localPaths,
                                                      localMediaPaths:
                                                          localPaths,
                                                      mediaType: imagesToUpload
                                                              .any(
                                                        (file) =>
                                                            ChatMediaStorageService
                                                                .isVideoPath(
                                                          file.path,
                                                        ),
                                                      )
                                                          ? (imagesToUpload.any(
                                                              (file) =>
                                                                  !ChatMediaStorageService
                                                                      .isVideoPath(
                                                                file.path,
                                                              ),
                                                            )
                                                              ? 'mixed'
                                                              : 'video')
                                                          : 'photo',
                                                      downloadStatus:
                                                          'completed',
                                                      isManger: false,
                                                      uid: userState
                                                          .user.value!.uid,
                                                      authorRole: 'resident',
                                                      authorName:
                                                          residentUser.name,
                                                      isPending: true,
                                                      uploadStatus: 'uploading',
                                                      transferProgress: 0,
                                                      fileSizeBytes:
                                                          imagesToUpload
                                                              .fold<int>(
                                                        0,
                                                        (total, file) =>
                                                            total +
                                                            file.lengthSync(),
                                                      ),
                                                      repliedToMsgId:
                                                          replyMsg?.id,
                                                      repliedToText: replyMsg !=
                                                              null
                                                          ? (replyMsg.message
                                                                  .isNotEmpty
                                                              ? replyMsg.message
                                                              : ComplaintPreviewHelper
                                                                  .formatLastMessage(
                                                                      replyMsg))
                                                          : null,
                                                      repliedToSenderName: replyMsg !=
                                                              null
                                                          ? (replyMsg.authorRole ==
                                                                  'technician'
                                                              ? 'Technician'
                                                              : (replyMsg
                                                                      .isManger
                                                                  ? 'Manager'
                                                                  : 'Resident'))
                                                          : null,
                                                      repliedToImageUrl: replyMsg
                                                                  ?.replyMediaUrls
                                                                  .isNotEmpty ==
                                                              true
                                                          ? replyMsg!
                                                              .replyMediaUrls
                                                              .first
                                                          : null,
                                                      repliedToImageUrls: replyMsg
                                                              ?.replyMediaUrls ??
                                                          const [],
                                                      repliedToThumbUrl:
                                                          replyMsg?.thumbUrl,
                                                      repliedToLocalMediaPath:
                                                          _replyLocalMediaPath(
                                                              replyMsg),
                                                    );

                                                    final pendingItem =
                                                        _PendingUploadItem(
                                                      conversation:
                                                          optimisticConversation,
                                                      uploadTasks: [],
                                                      progress: 0.0,
                                                    );

                                                    setState(() {
                                                      _pendingUploads[
                                                              messageId] =
                                                          pendingItem;
                                                    });

                                                    _uploadImagesAndSend(
                                                      messageId: messageId,
                                                      images: imagesToUpload,
                                                      optimisticConversation:
                                                          optimisticConversation,
                                                      complaint: complaint,
                                                      complaintNotifier:
                                                          complaintNotifier,
                                                    );
                                                  }
                                                }
                                              }
                                            },
                                            icon: const Icon(
                                              Icons.send_rounded,
                                              color: Colors.white,
                                              size: 20,
                                            ),
                                          ),
                                        )
                                      else if (!isClosed)
                                        Container(
                                          height: 48,
                                          width: 48,
                                          decoration: BoxDecoration(
                                            color: AppColors.primary
                                                .withValues(alpha: 0.12),
                                            shape: BoxShape.circle,
                                          ),
                                          child: IconButton(
                                            onPressed: () {
                                              closeKeyboard(context);
                                              setState(() {
                                                _isRecordingVoice = true;
                                              });
                                              final myName = ref
                                                      .read(userProvider)
                                                      .user
                                                      .value
                                                      ?.name ??
                                                  'Resident';
                                              _typingService.setRecording(
                                                complaintId:
                                                    complaint.complaintId,
                                                uid: FirebaseAuth.instance
                                                        .currentUser?.uid ??
                                                    '',
                                                isRecording: true,
                                                name: myName,
                                                role: 'resident',
                                              );
                                            },
                                            icon: Icon(
                                              Icons.mic_rounded,
                                              color: AppColors.primary,
                                              size: 24,
                                            ),
                                            tooltip: 'Record voice note',
                                          ),
                                        ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showMessageOptions(BuildContext context, ComplaintConversation msg,
      {bool isClosed = false}) {
    HapticFeedback.mediumImpact();
    setState(() => _selectedMsgId = msg.id);
    final myUid = ref.read(userProvider).user.value?.uid ?? '';
    final now = DateTime.now();
    final age = now.difference(msg.createdAt);
    final isOwnMessage = myUid.isNotEmpty && msg.uid == myUid;
    final isWithinTimeLimit =
        !age.isNegative && age < const Duration(minutes: 5);
    final isFailedOrPending = msg.isFailed ||
        msg.isPending ||
        const {'pending', 'uploading', 'failed'}.contains(msg.uploadStatus);
    final hasText = msg.message.trim().isNotEmpty;
    final isEditable = isOwnMessage &&
        !isFailedOrPending &&
        isWithinTimeLimit &&
        hasText &&
        !isClosed;
    final canUnsend = isOwnMessage && isWithinTimeLimit && !isClosed;
    final canReply = !isClosed && !isFailedOrPending;

    showModalBottomSheet(
      context: context,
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
                    const BorderRadius.vertical(top: Radius.circular(18)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        height: 4,
                        width: 36,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    if (canReply)
                      _sheetActionTile(
                        icon: Icons.reply_rounded,
                        label: 'Reply',
                        onTap: () {
                          Navigator.pop(context);
                          setState(() {
                            _replyingTo = msg;
                            _editingMsg = null;
                          });
                          focusNode.requestFocus();
                        },
                      ),
                    if (hasText && !msg.isVoiceNote && !isFailedOrPending)
                      _sheetActionTile(
                        icon: Icons.copy_rounded,
                        label: 'Copy Text',
                        onTap: () {
                          Navigator.pop(context);
                          Clipboard.setData(ClipboardData(text: msg.message));
                          showSuccessSnack(
                            context: context,
                            message: 'Copied to clipboard',
                          );
                        },
                      ),
                    if (msg.hasMedia && !isFailedOrPending)
                      _sheetActionTile(
                        icon: Icons.forward_rounded,
                        label: 'Forward',
                        onTap: () {
                          Navigator.pop(context);
                          _forwardMessage(msg);
                        },
                      ),
                    if (isEditable)
                      _sheetActionTile(
                        icon: Icons.edit_outlined,
                        label: 'Edit Message',
                        onTap: () {
                          Navigator.pop(context);
                          setState(() {
                            _editingMsg = msg;
                            _replyingTo = null;
                            messageController.text = msg.message;
                          });
                          focusNode.requestFocus();
                        },
                      ),
                    if (canUnsend)
                      _sheetActionTile(
                        icon: Icons.delete_outline_rounded,
                        label: 'Unsend',
                        isDestructive: true,
                        onTap: () {
                          Navigator.pop(context);
                          unawaited(_unsendMessage(msg));
                        },
                      ),
                    _sheetActionTile(
                      icon: Icons.delete_sweep_outlined,
                      label: 'Delete for me',
                      isDestructive: true,
                      onTap: () {
                        Navigator.pop(context);
                        unawaited(_deleteMessageForMe(msg));
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ).whenComplete(() {
      if (mounted) setState(() => _selectedMsgId = null);
    });
  }

  Future<void> _deleteMessageForMe(ComplaintConversation msg) async {
    if (_locallyDeletedMessageIds.contains(msg.id)) return;
    setState(() {
      _locallyDeletedMessageIds.add(msg.id);
      _cachedLocalMessages.removeWhere((message) => message.id == msg.id);
      _latestConversations.removeWhere((message) => message.id == msg.id);
    });

    var persistedLocally = false;
    try {
      await ChatLocalDbService.instance
          .insertOrUpdateChatMessage(msg.copyWith(isDeletedForMe: true));
      persistedLocally = true;
      _sentMediaCache.remove(msg.id);
      _downloadedMediaCache.remove(msg.id);

      final myUid = ref.read(userProvider).user.value?.uid ?? '';
      if (myUid.isNotEmpty) {
        try {
          await ref
              .read(complainrControllerProvider.notifier)
              .softDeleteComplaintConversation(
                widget.complaint.complaintId,
                msg.id,
                myUid,
              );
        } catch (error) {
          debugPrint('Failed to sync delete-for-me for ${msg.id}: $error');
          if (mounted) {
            showInfoSnack(
              context: context,
              message: 'Deleted here, but could not sync across devices.',
            );
          }
        }
      }
    } catch (error) {
      debugPrint('Could not delete complaint message ${msg.id}: $error');
      if (!persistedLocally && mounted) {
        setState(() {
          _locallyDeletedMessageIds.remove(msg.id);
          _mergeLocalMessages([msg]);
          if (!_latestConversations.any((message) => message.id == msg.id)) {
            _latestConversations.add(msg);
          }
        });
        showInfoSnack(context: context, message: 'Could not delete message.');
      }
    }
  }

  Future<void> _unsendMessage(ComplaintConversation msg) async {
    final myUid = ref.read(userProvider).user.value?.uid ?? '';
    final age = DateTime.now().difference(msg.createdAt);
    if (myUid.isEmpty ||
        msg.uid != myUid ||
        age.isNegative ||
        age >= const Duration(minutes: 5)) {
      return;
    }

    setState(() {
      _locallyDeletedMessageIds.add(msg.id);
      _cachedLocalMessages.removeWhere((message) => message.id == msg.id);
      _latestConversations.removeWhere((message) => message.id == msg.id);
    });
    var tombstoneCreated = false;
    try {
      final pendingUpload = _pendingUploads.remove(msg.id);
      if (pendingUpload != null) {
        for (final task in pendingUpload.uploadTasks) {
          await task.cancel();
        }
      }
      final remoteUrls = [
        msg.imageUrl,
        ...msg.imageUrls,
        ...msg.videoUrls,
        if (msg.voiceNoteUrl != null) msg.voiceNoteUrl!,
      ].where((url) => url.isNotEmpty).toList();
      final localPaths = <String>{
        ...msg.localMediaPaths.where(
          (path) => !path.startsWith('http') && !path.startsWith('gs://'),
        ),
        ...await ChatMediaStorageService.instance
            .findExistingLocalMediaPathsForMessage(
          messageId: msg.id,
          imageUrls: msg.imageUrls.isNotEmpty ? msg.imageUrls : [msg.imageUrl],
          videoUrls: msg.videoUrls,
          voiceNoteUrl: msg.voiceNoteUrl,
        ),
      };
      final storagePaths = ChatMediaStorageService.complaintMessageStoragePaths(
        complaintId: msg.complaintId,
        messageId: msg.id,
        localPaths: localPaths,
        isVoiceNote: msg.isVoiceNote,
      );
      await ref
          .read(complainrControllerProvider.notifier)
          .unsendComplaintConversation(
            complaintId: widget.complaint.complaintId,
            messageId: msg.id,
            deletedBy: myUid,
            mediaUrls: remoteUrls,
            storagePaths: storagePaths,
          );
      tombstoneCreated = true;
      await ChatLocalDbService.instance
          .deleteChatMessage(msg.id, msg.complaintId);
      if (!mounted) return;
      setState(() {
        _cachedLocalMessages.removeWhere((message) => message.id == msg.id);
        _latestConversations.removeWhere((message) => message.id == msg.id);
      });
      _sentMediaCache.remove(msg.id);
      _downloadedMediaCache.remove(msg.id);
      showSuccessSnack(context: context, message: 'Message unsent');
    } catch (error) {
      debugPrint('Could not unsend complaint message ${msg.id}: $error');
      if (mounted) {
        if (!tombstoneCreated) {
          setState(() {
            _locallyDeletedMessageIds.remove(msg.id);
            _mergeLocalMessages([msg]);
            if (!_latestConversations.any((message) => message.id == msg.id)) {
              _latestConversations.add(msg);
            }
          });
        }
        showInfoSnack(
          context: context,
          message: tombstoneCreated
              ? 'Unsend recorded, but cleanup failed: $error'
              : 'Could not unsend message: $error',
        );
      }
    }
  }

  Future<void> _forwardMessage(ComplaintConversation message) async {
    try {
      final localFiles = message.localMediaPaths
          .where((path) => File(path).existsSync())
          .map((path) => XFile(path))
          .toList();
      if (localFiles.isNotEmpty) {
        await Share.shareXFiles(localFiles, text: message.message);
        return;
      }

      final mediaUrls = <String>{
        ...message.imageUrls,
        ...message.videoUrls,
        if (message.imageUrl.isNotEmpty) message.imageUrl,
        if (message.voiceNoteUrl?.isNotEmpty == true) message.voiceNoteUrl!,
      };
      final shareText = [
        message.message,
        ...mediaUrls,
      ].where((part) => part.trim().isNotEmpty).join('\n');
      if (shareText.isNotEmpty) await Share.share(shareText);
    } catch (error) {
      debugPrint('Could not forward complaint message ${message.id}: $error');
      if (mounted) {
        showInfoSnack(
          context: context,
          message: 'Could not share this message.',
        );
      }
    }
  }

  Widget _sheetActionTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final iconColor =
        isDestructive ? const Color(0xFFDC2626) : const Color(0xFF374151);
    final iconBg =
        isDestructive ? const Color(0xFFFEE2E2) : const Color(0xFFF3F4F6);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 19),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.titleRegular.copyWith(
                        color: isDestructive
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF1F2937)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  ComplaintConversation _enrichWithLocalMedia(
      ComplaintConversation c, String myUid) {
    // 1. Check existing verified paths
    final verifiedPaths = c.localMediaPaths.where((p) {
      try {
        return File(p).existsSync();
      } catch (_) {
        return false;
      }
    }).toList();

    if (verifiedPaths.isNotEmpty) {
      final isVoice = c.isVoiceNote;
      return c.copyWith(
        localMediaPaths: verifiedPaths,
        voiceNoteUrl: isVoice ? verifiedPaths.first : c.voiceNoteUrl,
        downloadStatus: 'completed',
      );
    }

    // Reuse persisted local paths when a Firestore snapshot replaces the cached row.
    for (final localMessage in _cachedLocalMessages) {
      if (localMessage.id != c.id) continue;
      final localPaths = localMessage.localMediaPaths.where((p) {
        try {
          return File(p).existsSync();
        } catch (_) {
          return false;
        }
      }).toList();
      if (localPaths.isNotEmpty) {
        return c.copyWith(
          localMediaPaths: localPaths,
          voiceNoteUrl: c.isVoiceNote ? localPaths.first : c.voiceNoteUrl,
          downloadStatus: 'completed',
        );
      }
      break;
    }

    // 2. Check in-memory caches
    if (_sentMediaCache.containsKey(c.id)) {
      final paths = _sentMediaCache[c.id]!;
      final valid = paths.where((p) => File(p).existsSync()).toList();
      if (valid.isNotEmpty) {
        return c.copyWith(
          localMediaPaths: valid,
          voiceNoteUrl: c.isVoiceNote ? valid.first : c.voiceNoteUrl,
          downloadStatus: 'completed',
        );
      }
    }

    if (_downloadedMediaCache.containsKey(c.id)) {
      final paths = _downloadedMediaCache[c.id]!;
      final valid = paths.where((p) => File(p).existsSync()).toList();
      if (valid.isNotEmpty) {
        return c.copyWith(
          localMediaPaths: valid,
          voiceNoteUrl: c.isVoiceNote ? valid.first : c.voiceNoteUrl,
          downloadStatus: 'completed',
        );
      }
    }

    // 3. Check physical storage via ChatMediaStorageService
    final storage = ChatMediaStorageService.instance;
    if (c.isVoiceNote) {
      final localFile = storage.findExistingMediaForMessage(
        messageId: c.id,
        type: ChatMediaType.voiceNote,
      );
      if (localFile != null && localFile.existsSync()) {
        _downloadedMediaCache[c.id] = [localFile.path];
        return c.copyWith(
          localMediaPaths: [localFile.path],
          voiceNoteUrl: localFile.path,
          downloadStatus: 'completed',
        );
      }
    } else if (c.isVideo) {
      final localFile = storage.findExistingMediaForMessage(
        messageId: c.id,
        type: ChatMediaType.video,
      );
      if (localFile != null && localFile.existsSync()) {
        _downloadedMediaCache[c.id] = [localFile.path];
        return c.copyWith(
          localMediaPaths: [localFile.path],
          downloadStatus: 'completed',
        );
      }
    } else if (c.imageUrls.isNotEmpty || c.imageUrl.isNotEmpty) {
      final localFile = storage.findExistingMediaForMessage(
        messageId: c.id,
        type: ChatMediaType.image,
      );
      if (localFile != null && localFile.existsSync()) {
        _downloadedMediaCache[c.id] = [localFile.path];
        return c.copyWith(
          localMediaPaths: [localFile.path],
          downloadStatus: 'completed',
        );
      }
    }

    // 4. Sender protection: if this message was sent by me, mark download completed
    if (c.uid == myUid && c.hasMedia) {
      return c.copyWith(downloadStatus: 'completed');
    }

    // 5. Receiver with remote media not yet downloaded
    if (c.hasMedia) {
      return c.copyWith(downloadStatus: 'not_downloaded');
    }

    return c;
  }

  Widget _buildMessageList(
    BuildContext context,
    dynamic userState,
    List<ComplaintConversation> reverseData,
    Complaint complaint,
    EstateUser estate, {
    bool isClosed = false,
  }) {
    if (reverseData.isEmpty && _activeParticipants.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.forum_outlined,
                    size: 30, color: AppColors.primary.withValues(alpha: 0.5)),
              ),
              const SizedBox(height: 12),
              Text(
                "No messages yet",
                style: AppTextStyles.subtitleRegular
                    .copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: 4),
              Text(
                "Start the conversation below",
                style: AppTextStyles.subtitleRegular
                    .copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    bool isSameDay(DateTime date1, DateTime date2) {
      return date1.year == date2.year &&
          date1.month == date2.month &&
          date1.day == date2.day;
    }

    String formatDateHeader(DateTime date) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final targetDate = DateTime(date.year, date.month, date.day);
      final difference = today.difference(targetDate).inDays;

      if (difference == 0) {
        return "Today";
      } else if (difference == 1) {
        return "Yesterday";
      } else {
        const months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec'
        ];
        return "${date.day} ${months[date.month - 1]} ${date.year}";
      }
    }

    Widget buildDateHeader(DateTime date) {
      return Center(
        child: Container(
          margin: const EdgeInsets.only(top: 16, bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            formatDateHeader(date),
            style: AppTextStyles.subtitleRegular
                .copyWith(color: Colors.grey.shade600),
          ),
        ),
      );
    }

    final currentUser = userState.user.value;
    final isManagerUser = currentUser?.userType == UserType.manager ||
        currentUser?.userType == UserType.financialSecretary ||
        currentUser?.userType == UserType.technician;
    final hasManagerReplied = reverseData
        .any((msg) => msg.isManger && !msg.message.startsWith('system:'));
    final showWelcome = !isManagerUser && !hasManagerReplied;
    final hasTyping = _activeParticipants.isNotEmpty;
    final bool showTopLoader = _isLoadingMore;
    final bool showBeginning =
        !_hasMore && reverseData.isNotEmpty && !showWelcome;
    final bool hasTopStatus = showTopLoader || showBeginning;
    final extraCount =
        (showWelcome ? 1 : 0) + (hasTyping ? 1 : 0) + (hasTopStatus ? 1 : 0);

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      shrinkWrap: false,
      reverse: true,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemCount: reverseData.length + extraCount,
      itemBuilder: (context, index) {
        if (hasTyping && index == 0) {
          return TypingChatPill(participants: _activeParticipants);
        }

        final messageIndex = hasTyping ? index - 1 : index;

        if (messageIndex >= reverseData.length) {
          final topIndex = messageIndex - reverseData.length;
          if (showWelcome && topIndex == 0) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Icon(Icons.handshake_rounded,
                        color: AppColors.primary, size: 28),
                    const SizedBox(height: 8),
                    Text(
                      'Welcome to the chat! Support will respond to your complaint shortly.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.subtitleRegular
                          .copyWith(color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
            );
          }
          if (hasTopStatus) {
            if (showTopLoader) {
              return const SleekChatOlderMessagesLoader();
            } else if (showBeginning) {
              return const SleekChatBeginningHeader();
            }
          }
          return const SizedBox.shrink();
        }

        final msg = reverseData[messageIndex];
        final bool isFirstOfDay;
        if (messageIndex == reverseData.length - 1) {
          isFirstOfDay = true;
        } else {
          final olderMsg = reverseData[messageIndex + 1];
          isFirstOfDay = !isSameDay(msg.createdAt, olderMsg.createdAt);
        }

        bool isSameSender(ComplaintConversation a, ComplaintConversation b) {
          if (a.message.startsWith('system:') ||
              b.message.startsWith('system:')) {
            return false;
          }
          if (a.uid != b.uid) return false;
          final aRole = a.authorRole ?? (a.isManger ? 'manager' : 'resident');
          final bRole = b.authorRole ?? (b.isManger ? 'manager' : 'resident');
          return aRole == bRole;
        }

        final bool isFirstInGroup;
        if (messageIndex == reverseData.length - 1) {
          isFirstInGroup = true;
        } else {
          final olderMsg = reverseData[messageIndex + 1];
          isFirstInGroup = !isSameSender(msg, olderMsg) ||
              !isSameDay(msg.createdAt, olderMsg.createdAt);
        }

        final bool isLastInGroup;
        if (messageIndex == 0) {
          isLastInGroup = true;
        } else {
          final newerMsg = reverseData[messageIndex - 1];
          isLastInGroup = !isSameSender(msg, newerMsg) ||
              !isSameDay(msg.createdAt, newerMsg.createdAt);
        }

        Widget messageWidget;

        if (msg.message.startsWith('system:')) {
          final displayMsg = ComplaintPreviewHelper.formatSystemMessage(
              msg.message,
              isManager: false);
          IconData systemIcon = Icons.info_outline_rounded;
          if (displayMsg.contains('signed off') ||
              displayMsg.contains('completed') ||
              displayMsg.contains('resolved')) {
            systemIcon = Icons.check_circle_outline_rounded;
          } else if (displayMsg.contains('opened')) {
            systemIcon = Icons.visibility_outlined;
          } else if (displayMsg.contains('closed') ||
              displayMsg.contains('cancelled')) {
            systemIcon = Icons.lock_outline_rounded;
          } else if (displayMsg.contains('technician') ||
              displayMsg.contains('assigned') ||
              displayMsg.contains('work')) {
            systemIcon = Icons.engineering_outlined;
          }
          messageWidget = Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFECEFF4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1.5),
                    child: Icon(systemIcon,
                        size: 13, color: const Color(0xFF6B7280)),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      displayMsg,
                      style: AppTextStyles.subtitleRegular.copyWith(
                          color: const Color(0xFF4B5563), letterSpacing: 0.1),
                    ),
                  ),
                ],
              ),
            ),
          );
        } else if (msg.authorRole == 'technician') {
          messageWidget = TechnicianBubble(
            complaint: complaint,
            conversation: msg,
            isFirstInGroup: isFirstInGroup,
            isLastInGroup: isLastInGroup,
            onLongPress: () =>
                _showMessageOptions(context, msg, isClosed: isClosed),
            onReplyTap: _scrollToMessage,
            onDownload: () => _downloadMediaForMessage(msg),
            onCancelDownload: () => _cancelDownload(msg.id),
            isDownloading: _downloadingProgress.containsKey(msg.id),
            downloadProgress: _downloadingProgress[msg.id],
            mediaSizeText: _downloadingSizeText[msg.id] ??
                (msg.fileSizeBytes != null
                    ? ChatMediaStorageService.formatBytes(msg.fileSizeBytes!)
                    : null),
          );
        } else if (!msg.isManger) {
          final residentUser = widget.users.firstWhere(
            (element) => element.uid == complaint.userId,
            orElse: () => userState.user.value!,
          );
          final pendingItem = _pendingUploads[msg.id];
          messageWidget = UserBubble(
            user: residentUser,
            complaint: complaint,
            conversation: msg,
            isFirstInGroup: isFirstInGroup,
            isLastInGroup: isLastInGroup,
            uploadProgress: pendingItem?.progress,
            uploadSizeText: pendingItem?.sizeText,
            onCancelUpload:
                pendingItem != null ? () => _cancelPendingUpload(msg.id) : null,
            onRetrySend:
                msg.isFailed && msg.uid == (userState.user.value?.uid ?? '')
                    ? () => _retryPendingMessage(msg)
                    : null,
            onLongPress: () =>
                _showMessageOptions(context, msg, isClosed: isClosed),
            onReplyTap: _scrollToMessage,
            onDownload: () => _downloadMediaForMessage(msg),
            onCancelDownload: () => _cancelDownload(msg.id),
            isDownloading: _downloadingProgress.containsKey(msg.id),
            downloadProgress: _downloadingProgress[msg.id],
            mediaSizeText: _downloadingSizeText[msg.id] ??
                (msg.fileSizeBytes != null
                    ? ChatMediaStorageService.formatBytes(msg.fileSizeBytes!)
                    : null),
          );
        } else {
          final sender = widget.users.firstWhere(
            (u) => u.uid == msg.uid,
            orElse: () => estate,
          );
          messageWidget = ManagerBubble(
            manager: sender,
            complaint: complaint,
            conversation: msg,
            isFirstInGroup: isFirstInGroup,
            isLastInGroup: isLastInGroup,
            onLongPress: () =>
                _showMessageOptions(context, msg, isClosed: isClosed),
            onReplyTap: _scrollToMessage,
            onDownload: () => _downloadMediaForMessage(msg),
            onCancelDownload: () => _cancelDownload(msg.id),
            isDownloading: _downloadingProgress.containsKey(msg.id),
            downloadProgress: _downloadingProgress[msg.id],
            mediaSizeText: _downloadingSizeText[msg.id] ??
                (msg.fileSizeBytes != null
                    ? ChatMediaStorageService.formatBytes(msg.fileSizeBytes!)
                    : null),
          );
        }

        // System messages are non-interactive — no swipe, no highlight, no selection.
        final isSystemMessage = msg.message.startsWith('system:');

        if (!_messageKeys.containsKey(msg.id)) {
          _messageKeys[msg.id] = GlobalKey();
        }
        final itemKey = _messageKeys[msg.id]!;

        Widget wrappedMessage;
        if (isSystemMessage) {
          wrappedMessage = KeyedSubtree(key: itemKey, child: messageWidget);
        } else {
          final isSelected = _selectedMsgId == msg.id ||
              _replyingTo?.id == msg.id ||
              _editingMsg?.id == msg.id;
          final canSwipeToReply = !isClosed &&
              !msg.isFailed &&
              !msg.isPending &&
              !const {'pending', 'uploading', 'failed'}
                  .contains(msg.uploadStatus);

          wrappedMessage = KeyedSubtree(
              key: itemKey,
              child: Dismissible(
                key: ValueKey(msg.id),
                direction: canSwipeToReply
                    ? DismissDirection.startToEnd
                    : DismissDirection.none,
                confirmDismiss: (direction) async {
                  if (!canSwipeToReply) return false;
                  setState(() {
                    _replyingTo = msg;
                    _editingMsg = null;
                  });
                  return false;
                },
                background: Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.only(left: 16),
                  child: Icon(Icons.reply_rounded, color: AppColors.primary),
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.1)
                      : Colors.transparent,
                  child: messageWidget,
                ),
              ));
        }

        if (isFirstOfDay) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              buildDateHeader(msg.createdAt),
              wrappedMessage,
            ],
          );
        }
        return wrappedMessage;
      },
    );
  }

  Widget _sheetHandle() {
    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 4),
      width: 42,
      height: 5,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }

  Widget _sheetHeader({
    required String title,
    required IconData icon,
    Color? accent,
    VoidCallback? onClose,
  }) {
    final color = accent ?? AppColors.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.titleRegular.copyWith(letterSpacing: -0.2),
            ),
          ),
          if (onClose != null)
            InkWell(
              onTap: onClose,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.close_rounded,
                    size: 18, color: Colors.grey.shade600),
              ),
            ),
        ],
      ),
    );
  }

  Widget _primaryActionButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    Color? color,
    bool outlined = false,
  }) {
    final c = color ?? AppColors.teal;
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: Colors.white, size: 16),
      label: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: c,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildDetailSection(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: AppTextStyles.subtitleRegular
              .copyWith(color: AppColors.textMuted, letterSpacing: 0.6),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  Widget _buildBadgeDetailCard({
    required String title,
    required String value,
    required IconData icon,
    Color? valueColor,
  }) {
    final color = valueColor ?? AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 14, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.titleRegular.copyWith(
                      color: color.withValues(alpha: 0.85), letterSpacing: 0.2),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.titleRegular.copyWith(color: color),
          ),
        ],
      ),
    );
  }

  void _showDetailsBottomSheet(
    BuildContext outerContext,
    Complaint complaint,
    ComplaintController complaintNotifier,
  ) {
    showModalBottomSheet(
      context: outerContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.viewInsetsOf(modalContext).bottom,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(child: _sheetHandle()),
                      _sheetHeader(
                        title: 'Ticket Details',
                        icon: Icons.receipt_long_outlined,
                        accent: AppColors.primary,
                        onClose: () => Navigator.pop(modalContext),
                      ),
                      Divider(
                          height: 1,
                          color: AppColors.border.withValues(alpha: 0.6)),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildDetailSection(
                                  'Subject',
                                  Text(
                                    complaint.subjectOfMatter,
                                    style: AppTextStyles.titleRegular
                                        .copyWith(height: 1.3),
                                  )),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'CURRENT STATUS',
                                          style: AppTextStyles.subtitleRegular
                                              .copyWith(
                                                  color: AppColors.textMuted,
                                                  letterSpacing: 0.6),
                                        ),
                                        const SizedBox(height: 8),
                                        buildStatusWidget(complaint.status),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 22),
                              if (complaint.isFacilityMaintenance) ...[
                                _buildBadgeDetailCard(
                                  title: 'Priority',
                                  value: complaint.priority ?? 'N/A',
                                  icon: Icons.priority_high_outlined,
                                  valueColor:
                                      _getPriorityColor(complaint.priority),
                                ),
                                const SizedBox(height: 22),
                                if (complaint.assignedTechnicianName !=
                                    null) ...[
                                  Text(
                                    'ASSIGNED TECHNICIAN',
                                    style: AppTextStyles.subtitleRegular
                                        .copyWith(
                                            color: AppColors.textMuted,
                                            letterSpacing: 0.6),
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: _softCardDecoration(
                                        color: AppColors.surface, radius: 16),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary
                                                .withValues(alpha: 0.1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.engineering_outlined,
                                            size: 20,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                complaint
                                                    .assignedTechnicianName!,
                                                style:
                                                    AppTextStyles.titleRegular,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Assigned Field Technician',
                                                style: AppTextStyles
                                                    .subtitleRegular
                                                    .copyWith(
                                                        color: AppColors
                                                            .textMuted),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                ],
                              ],
                              if (complaint.category != null &&
                                  complaint.category!.isNotEmpty) ...[
                                _buildDetailSection(
                                    'Category',
                                    Text(
                                      complaint.category!,
                                      style: AppTextStyles.titleRegular,
                                    )),
                                const SizedBox(height: 20),
                              ],
                              _buildDetailSection(
                                'Created At',
                                Text(
                                  DateFormat('MMMM dd, yyyy · hh:mm a')
                                      .format(complaint.createdAt),
                                  style: AppTextStyles.titleRegular,
                                ),
                              ),
                              if (complaint.linkedBillId != null &&
                                  complaint.linkedBillId!.isNotEmpty) ...[
                                const SizedBox(height: 22),
                                StreamBuilder<DocumentSnapshot>(
                                  stream: FirebaseFirestore.instance
                                      .collection('estates')
                                      .doc(complaint.estateId)
                                      .collection('one_time_bills')
                                      .doc(complaint.linkedBillId)
                                      .snapshots(),
                                  builder: (context, billSnapshot) {
                                    if (!billSnapshot.hasData ||
                                        !billSnapshot.data!.exists) {
                                      return const SizedBox.shrink();
                                    }
                                    final billData = billSnapshot.data!.data()
                                        as Map<String, dynamic>?;
                                    if (billData == null) {
                                      return const SizedBox.shrink();
                                    }

                                    final bill = OneTimeBill.fromMap(billData);
                                    final userState = ref.read(userProvider);
                                    final currentUser = userState.user.value!;
                                    final isPaid = bill.isPaidByResident(
                                            currentUser.uid) ||
                                        (currentUser.isMember &&
                                            currentUser.principalResidentId !=
                                                null &&
                                            bill.isPaidByResident(currentUser
                                                .principalResidentId!));

                                    return Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 12),
                                      decoration: BoxDecoration(
                                        color: isPaid
                                            ? AppColors.teal
                                                .withValues(alpha: 0.08)
                                            : Colors.amber.shade50,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isPaid
                                              ? AppColors.teal
                                                  .withValues(alpha: 0.3)
                                              : Colors.amber.shade300,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: (isPaid
                                                      ? AppColors.teal
                                                      : Colors.amber.shade800)
                                                  .withValues(alpha: 0.12),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              isPaid
                                                  ? Icons
                                                      .check_circle_outline_rounded
                                                  : Icons.info_outline_rounded,
                                              color: isPaid
                                                  ? AppColors.teal
                                                  : Colors.amber.shade800,
                                              size: 18,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  isPaid
                                                      ? 'Damage Bill Paid'
                                                      : 'Damage Bill Pending',
                                                  style: AppTextStyles
                                                      .titleRegular
                                                      .copyWith(
                                                          color: isPaid
                                                              ? AppColors
                                                                  .tealDark
                                                              : Colors.amber
                                                                  .shade900),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  'Amount: ₦',
                                                  style: AppTextStyles
                                                      .subtitleRegular,
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (!isPaid && !bill.isExpired)
                                            _primaryActionButton(
                                              label: 'Pay Now',
                                              icon: Icons.payments_outlined,
                                              color: AppColors.primary,
                                              onPressed: () {
                                                Navigator.pop(modalContext);
                                                showModalBottomSheet(
                                                  context: outerContext,
                                                  isScrollControlled: true,
                                                  backgroundColor: Colors.white,
                                                  shape:
                                                      const RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.vertical(
                                                            top:
                                                                Radius.circular(
                                                                    24)),
                                                  ),
                                                  builder: (_) =>
                                                      OptionalBillPaymentSheet(
                                                    bill: bill,
                                                    unitMultiplier: 1,
                                                  ),
                                                );
                                              },
                                            ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Color _getPriorityColor(String? priority) {
    switch (priority?.toLowerCase()) {
      case 'low':
        return AppColors.primary;
      case 'medium':
        return Colors.blue;
      case 'high':
        return Colors.orange;
      case 'emergency':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
