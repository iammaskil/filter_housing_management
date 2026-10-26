// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/circle_button.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/manager_action_confirm_dialog.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:filter_housing_management_app/src/modules/complaints/state/complaint_state.dart';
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
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/modules/complaints/controller/complaint_controller.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:filter_housing_management_app/src/common/model/one_time_bill.dart';
import 'dart:async';
import 'package:filter_housing_management_app/src/common/services/typing_indicator_service.dart';
import 'package:filter_housing_management_app/src/common/widgets/typing_status_widget.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/optional_bill_payment_sheet.dart';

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
  final ComplaintConversation conversation;
  final List<UploadTask> uploadTasks;
  double progress;

  _PendingUploadItem({
    required this.conversation,
    required this.uploadTasks,
    this.progress = 0.0,
  });
}

class _ComplaintChatScreenState extends ConsumerState<ComplaintChatScreen> {
  final messageController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool _isSigningOff = false;
  ComplaintConversation? _replyingTo;
  ComplaintConversation? _editingMsg;
  String? _selectedMsgId;
  final Map<String, GlobalKey> _messageKeys = {};
  final ScrollController _scrollController = ScrollController();
  int _messageLimit = 30;
  bool _showScrollToBottom = false;
  int _lastMessageCount = 0;
  List<ComplaintConversation> _latestConversations = [];
  final focusNode = FocusNode();
  final List<File> _selectedImages = [];
  bool _isRecordingVoice = false;
  final Map<String, _PendingUploadItem> _pendingUploads = {};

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
      setState(() {
        _pendingUploads.remove(messageId);
      });
    }
  }

  Future<void> _pickImages() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickMultiImage(imageQuality: 70);
      if (!mounted) return;
      if (picked.isNotEmpty) {
        setState(() {
          final availableSlots = 5 - _selectedImages.length;
          if (availableSlots <= 0) {
            showInfoSnack(context: context, message: 'Maximum 5 images allowed');
            return;
          }
          final toAdd = picked.take(availableSlots).map((x) => File(x.path)).toList();
          _selectedImages.addAll(toAdd);
          if (picked.length > availableSlots) {
            showInfoSnack(context: context, message: 'Only 5 images can be attached');
          }
        });
      }
    } catch (e) {
      debugPrint('Error picking images: $e');
    }
  }

  // Typing indicator
  final TypingIndicatorService _typingService = TypingIndicatorService();
  List<TypingParticipant> _activeParticipants = [];
  StreamSubscription<List<TypingParticipant>>? _participantsSub;
  Timer? _typingDebounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        setState(() {
          _messageLimit += 30;
        });
      }
      if (_scrollController.offset > 200 && !_showScrollToBottom) {
        setState(() => _showScrollToBottom = true);
      } else if (_scrollController.offset <= 200 && _showScrollToBottom) {
        setState(() => _showScrollToBottom = false);
      }
      if (_scrollController.hasClients && _scrollController.offset <= 60) {
        _markMessagesAsRead(_latestConversations, isManager: false);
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

    final optimisticConversation = ComplaintConversation(
      id: messageId,
      complaintId: complaint.complaintId,
      createdAt: DateTime.now(),
      message: '',
      imageUrl: '',
      voiceNoteUrl: audioFile.path,
      voiceNoteDurationSeconds: durationSeconds,
      isManger: false,
      uid: FirebaseAuth.instance.currentUser?.uid ?? '',
      authorRole: 'resident',
      authorName: residentUser.name,
      isPending: true,
      repliedToMsgId: replyMsg?.id,
      repliedToText: replyMsg != null
          ? (replyMsg.message.isNotEmpty
              ? replyMsg.message
              : (replyMsg.voiceNoteUrl != null
                  ? 'Voice note'
                  : 'Photo'))
          : null,
      repliedToSenderName: replyMsg != null
          ? (replyMsg.authorRole == 'technician'
              ? 'Technician'
              : (replyMsg.isManger ? 'Manager' : 'Resident'))
          : null,
      repliedToImageUrl: replyMsg?.imageUrls.isNotEmpty == true ? replyMsg!.imageUrls.first : replyMsg?.imageUrl,
                                                          repliedToImageUrls: replyMsg?.imageUrls.isNotEmpty == true ? replyMsg!.imageUrls : (replyMsg?.imageUrl.isNotEmpty == true ? [replyMsg!.imageUrl] : const []),
    );

    final storageRef = FirebaseStorage.instance
        .ref()
        .child('complaints/${complaint.complaintId}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a');
    final uploadTask = storageRef.putFile(audioFile);

    final pendingItem = _PendingUploadItem(
      conversation: optimisticConversation,
      uploadTasks: [uploadTask],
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
      final taskSnapshot = await uploadTask;
      final voiceUrl = await taskSnapshot.ref.getDownloadURL();

      if (!_pendingUploads.containsKey(messageId)) return;

      final finalConversation = optimisticConversation.copyWith(
        voiceNoteUrl: voiceUrl,
        isPending: false,
      );

      if (!mounted) return;

      await complaintNotifier.createComplaintConversation(
        finalConversation,
        complaint,
        context,
      );

      if (mounted) {
        setState(() {
          _pendingUploads.remove(messageId);
        });
      }
    } catch (e) {
      debugPrint('Voice note upload failed or cancelled: $e');
      if (mounted) {
        setState(() {
          _pendingUploads.remove(messageId);
        });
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
    final List<UploadTask> tasks = [];
    final List<int> bytesTransferred = List.filled(images.length, 0);
    final List<int> totalBytes = List.filled(images.length, 0);

    for (int i = 0; i < images.length; i++) {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('complaints/${complaint.complaintId}/image_${DateTime.now().millisecondsSinceEpoch}_$i.jpg');
      final task = storageRef.putFile(images[i]);
      tasks.add(task);

      final index = i;
      task.snapshotEvents.listen((snapshot) {
        if (!mounted || !_pendingUploads.containsKey(messageId)) return;
        bytesTransferred[index] = snapshot.bytesTransferred;
        totalBytes[index] = snapshot.totalBytes;
        final totalUploaded = bytesTransferred.fold<int>(0, (a, b) => a + b);
        final totalSize = totalBytes.fold<int>(0, (a, b) => a + b);
        if (totalSize > 0) {
          final prog = (totalUploaded / totalSize).clamp(0.0, 1.0);
          setState(() {
            _pendingUploads[messageId]?.progress = prog;
          });
        }
      });
    }

    _pendingUploads[messageId]?.uploadTasks.addAll(tasks);

    try {
      final List<String> uploadedUrls = [];
      for (final task in tasks) {
        final snap = await task;
        final url = await snap.ref.getDownloadURL();
        uploadedUrls.add(url);
      }

      if (!_pendingUploads.containsKey(messageId)) return;

      final finalConversation = optimisticConversation.copyWith(
        imageUrl: uploadedUrls.isNotEmpty ? uploadedUrls.first : '',
        imageUrls: uploadedUrls,
        isPending: false,
      );

      if (!mounted) return;

      await complaintNotifier.createComplaintConversation(
        finalConversation,
        complaint,
        context,
      );

      if (mounted) {
        setState(() {
          _pendingUploads.remove(messageId);
        });
      }
    } catch (e) {
      debugPrint('Error uploading images or cancelled: $e');
      if (mounted) {
        setState(() {
          _pendingUploads.remove(messageId);
        });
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



  void _markMessagesAsRead(List<ComplaintConversation> conversations,
      {required bool isManager}) {
    final estateId = widget.complaint.estateId;
    final complaintId = widget.complaint.complaintId;
    final myUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    bool hasUnread = false;
    for (final convo in conversations) {
      if (isManager) {
        if (!convo.isManger && !convo.isRead) {
          hasUnread = true;
          break;
        }
      } else {
        final isIncoming = convo.isManger ||
            convo.authorRole == 'manager' ||
            convo.authorRole == 'technician' ||
            (convo.uid.isNotEmpty && convo.uid != myUid);
        if (isIncoming && !convo.isRead) {
          hasUnread = true;
          break;
        }
      }
    }

    if (!hasUnread) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Reset parent unread count
      FirebaseFirestore.instance
          .collection('estates')
          .doc(estateId)
          .collection('complaints')
          .doc(complaintId)
          .update({'unread_count': 0}).catchError((e) {
        debugPrint('Failed to reset parent unread count: $e');
      });

      // Update individual messages
      for (final convo in conversations) {
        if (isManager) {
          if (!convo.isManger && !convo.isRead) {
            FirebaseFirestore.instance
                .collection('estates')
                .doc(estateId)
                .collection('complaints')
                .doc(complaintId)
                .collection('conversations')
                .doc(convo.id)
                .update({'is_read': true}).catchError((e) {
              debugPrint('Failed to mark message as read: $e');
            });
          }
        } else {
          final isIncoming = convo.isManger ||
              convo.authorRole == 'manager' ||
              convo.authorRole == 'technician' ||
              (convo.uid.isNotEmpty && convo.uid != myUid);
          if (isIncoming && !convo.isRead) {
            FirebaseFirestore.instance
                .collection('estates')
                .doc(estateId)
                .collection('complaints')
                .doc(complaintId)
                .collection('conversations')
                .doc(convo.id)
                .update({'is_read': true}).catchError((e) {
              debugPrint('Failed to mark message as read: $e');
            });
          }
        }
      }
    });
  }

  Future<void> _manuallyCloseTicket(String estateId, String complaintId) async {
    if (widget.complaint.status == StatusType.pendingApproval ||
        widget.complaint.status == StatusType.pendingSignoff) {
      showInfoSnack(
        context: context,
        message:
            'Cannot close ticket while pending approval or sign-off. Please review and resolve the pending items first.',
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => ManagerActionConfirmDialog(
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
      if (mounted) {
        setState(() {
          widget.complaint.status = 'Closed';
        });
      }

      await FirebaseFirestore.instance
          .collection('estates')
          .doc(estateId)
          .collection('complaints')
          .doc(complaintId)
          .update({'status': 'Closed'});

      final msgId = const Uuid().v4();
      await FirebaseFirestore.instance
          .collection('estates')
          .doc(estateId)
          .collection('complaints')
          .doc(complaintId)
          .collection('conversations')
          .doc(msgId)
          .set({
        'id': msgId,
        'complaint_id': complaintId,
        'created_at': Timestamp.now(),
        'message': 'system:closed_by_resident',
        'image_url': '',
        'is_manger': false,
        'uid': FirebaseAuth.instance.currentUser?.uid ?? '',
      });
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
              style: TextStyle(
                fontSize: 15.5.rf,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.2,
              ),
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
    if (outlined) {
      return AppButton.outline(
        text: label,
        icon: Icon(icon, color: c, size: 18),
        borderColor: c.withValues(alpha: 0.4),
        textColor: c,
        onPressed: onPressed,
      );
    }
    return AppButton.solid(
      text: label,
      icon: Icon(icon, color: Colors.white, size: 18),
      backgroundColor: c,
      onPressed: onPressed,
    );
  }

  Widget _buildDetailSection(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 9.5.rf,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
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
                  style: TextStyle(
                    fontSize: 9.5.rf,
                    color: color.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 13.rf,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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

        final isClosed = complaint.status.toLowerCase() ==
                StatusType.close.toLowerCase() ||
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
                title: Row(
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
                            estateState.estate.valueOrNull?.name ?? estate.name,
                            style: TextStyle(
                              fontSize: 12.5.rf,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.2,
                            ),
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
                                      style: TextStyle(
                                        fontSize: 10.rf,
                                        color: AppColors.textMuted,
                                        fontWeight: FontWeight.w500,
                                      ),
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
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 11.5.rf,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (!isClosed)
                        PopupMenuItem<String>(
                          value: 'close',
                          child: Text(
                            'Close Ticket',
                            style: TextStyle(
                              color: AppColors.statusError,
                              fontSize: 11.5.rf,
                              fontWeight: FontWeight.w500,
                            ),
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
                                color: AppColors.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(Icons.topic_outlined,
                                  size: 16, color: AppColors.primary),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                complaint.subjectOfMatter,
                                style: TextStyle(
                                  fontSize: 12.rf,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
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
                                  style: TextStyle(
                                    fontSize: 8.rf,
                                    fontWeight: FontWeight.w800,
                                    color:
                                        _getPriorityColor(complaint.priority),
                                    letterSpacing: 0.3,
                                  ),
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
                                      color: AppColors.teal.withValues(alpha: 0.15),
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
                                      style: TextStyle(
                                        fontSize: 13.rf,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.teal,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'The technician has completed the tasks. Please verify and sign off to close this complaint.',
                                style: TextStyle(
                                  fontSize: 11.rf,
                                  color: Colors.grey.shade700,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _primaryActionButton(
                                label: "Sign-off (Job Completed)",
                                icon: Icons.verified_outlined,
                                color: AppColors.teal,
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => const ManagerActionConfirmDialog(
                                      title: 'Sign-off & Close Ticket',
                                      subtitle: 'Are you sure you want to sign off on this job?',
                                      description:
                                          'Signing off confirms that the work has been satisfactorily completed and will close this complaint ticket. You will not be able to send further messages.',
                                      confirmText: 'Sign-off & Close',
                                      cancelText: 'Cancel',
                                      isDelete: false,
                                    ),
                                  );

                                  if (confirm != true) return;

                                  setState(() {
                                    _isSigningOff = true;
                                  });
                                  try {
                                    await complaintNotifier.signOffComplaint(
                                      complaint.complaintId,
                                      userState.user.value!.uid,
                                    );
                                    if (mounted) {
                                      setState(() => _isSigningOff = false);
                                    }
                                    if (context.mounted) {
                                      Navigator.of(context).pop();
                                    }
                                  } catch (_) {
                                    if (mounted) {
                                      setState(() => _isSigningOff = false);
                                    }
                                  }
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
                            stream:
                                complaintNotifier.getComplaintConversationById(
                                    complaint.complaintId,
                                    limit: _messageLimit),
                            builder: (context, snapshot) {
                              if (snapshot.hasData) {
                                final myUid = userState.user.value?.uid ?? '';
                                List<ComplaintConversation> conversations =
                                    snapshot.data!.docs.map((e) {
                                  final data = e.data();
                                  data.isPending = e.metadata.hasPendingWrites;
                                  return data;
                                }).where((c) => !c.deletedForUids.contains(myUid) && !c.isInternal).toList();

                                final serverIds = conversations.map((c) => c.id).toSet();
                                _pendingUploads.removeWhere((id, _) => serverIds.contains(id));

                                final allConversations = [
                                  ...conversations,
                                  ..._pendingUploads.values.map((item) => item.conversation),
                                ];

                                allConversations.sort(
                                  (a, b) => b.createdAt.compareTo(a.createdAt),
                                );
                                _latestConversations = allConversations;

                                if (_lastMessageCount > 0 &&
                                    allConversations.length > _lastMessageCount) {
                                  WidgetsBinding.instance.addPostFrameCallback((_) {
                                    if (_scrollController.hasClients &&
                                        _scrollController.offset <= 60) {
                                      _scrollController.animateTo(
                                        0.0,
                                        duration: const Duration(milliseconds: 250),
                                        curve: Curves.easeOutCubic,
                                      );
                                    }
                                  });
                                }
                                _lastMessageCount = allConversations.length;

                                final isAtBottom = !_scrollController.hasClients ||
                                    _scrollController.offset <= 60;
                                if (isAtBottom) {
                                  _markMessagesAsRead(allConversations,
                                      isManager: false);
                                }

                                return _buildMessageList(context, userState,
                                    allConversations, complaint, estate,
                                    isClosed: isClosed);
                              } else {
                                final myUid = userState.user.value?.uid ?? '';
                                final reverseData =
                                    List<ComplaintConversation>.from(
                                        widget.complaintConversation)
                                    .where((c) => !c.deletedForUids.contains(myUid) && !c.isInternal)
                                    .toList();

                                final serverIds = reverseData.map((c) => c.id).toSet();
                                _pendingUploads.removeWhere((id, _) => serverIds.contains(id));

                                final allConversations = [
                                  ...reverseData,
                                  ..._pendingUploads.values.map((item) => item.conversation),
                                ];

                                allConversations.sort(
                                  (a, b) => b.createdAt.compareTo(a.createdAt),
                                );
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
                            final myUid = userState.user.value?.uid ?? '';
                            final unreadBelowCount =
                                _latestConversations.where((msg) {
                              final isIncoming = msg.isManger ||
                                  msg.authorRole == 'manager' ||
                                  msg.authorRole == 'technician' ||
                                  (msg.uid.isNotEmpty && msg.uid != myUid);
                              return isIncoming && !msg.isRead;
                            }).length;

                            return Positioned(
                              right: 16,
                              bottom: 16,
                              child: Badge(
                                label: Text(
                                  '$unreadBelowCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 10,
                                  ),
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
                                        _latestConversations,
                                        isManager: false);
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
                                  style: TextStyle(
                                    fontSize: 11.rf,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textMuted,
                                  ),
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
                                if (_selectedImages.isNotEmpty) ...[
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                '${_selectedImages.length}/5 photos attached',
                                                style: TextStyle(
                                                  fontSize: 10.rf,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                              GestureDetector(
                                                onTap: () => setState(() => _selectedImages.clear()),
                                                child: Text(
                                                  'Remove all',
                                                  style: TextStyle(
                                                    fontSize: 10.rf,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.red.shade600,
                                                  ),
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
                                            padding: const EdgeInsets.symmetric(horizontal: 4),
                                            itemCount: _selectedImages.length + (_selectedImages.length < 5 ? 1 : 0),
                                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                                            itemBuilder: (context, index) {
                                              if (index == _selectedImages.length) {
                                                return GestureDetector(
                                                  onTap: _pickImages,
                                                  child: Container(
                                                    width: 70,
                                                    height: 70,
                                                    decoration: BoxDecoration(
                                                      color: Colors.grey.shade50,
                                                      borderRadius: BorderRadius.circular(10),
                                                      border: Border.all(
                                                        color: AppColors.border,
                                                      ),
                                                    ),
                                                    child: Column(
                                                      mainAxisAlignment: MainAxisAlignment.center,
                                                      children: [
                                                        Icon(Icons.add_photo_alternate_outlined,
                                                            color: AppColors.primary, size: 22),
                                                        const SizedBox(height: 2),
                                                        Text(
                                                          'Add',
                                                          style: TextStyle(
                                                            fontSize: 9.rf,
                                                            fontWeight: FontWeight.w600,
                                                            color: AppColors.primary,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              }
                                              final file = _selectedImages[index];
                                              return Stack(
                                                children: [
                                                  ClipRRect(
                                                    borderRadius: BorderRadius.circular(10),
                                                    child: Image.file(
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
                                                          _selectedImages.removeAt(index);
                                                        });
                                                      },
                                                      child: Container(
                                                        padding: const EdgeInsets.all(3),
                                                        decoration: BoxDecoration(
                                                          color: Colors.black.withValues(alpha: 0.65),
                                                          shape: BoxShape.circle,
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
                                    onTap: () => _scrollToMessage(_replyingTo!.id),
                                    behavior: HitTestBehavior.opaque,
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 6),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(alpha: 0.04),
                                        border:  Border(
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
                                                      :  'You',
                                                  style: TextStyle(
                                                    color: AppColors.primary,
                                                    fontSize: 10.rf,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Row(
                                                  children: [
                                                    if (_replyingTo!.voiceNoteUrl != null &&
                                                        _replyingTo!.voiceNoteUrl!.isNotEmpty) ...[
                                                      Icon(
                                                        Icons.mic,
                                                        size: 16,
                                                        color: AppColors.textSecondary,
                                                      ),
                                                      const SizedBox(width: 4),
                                                    ],
                                                    if (_replyingTo!.imageUrls.isNotEmpty ||
                                                        _replyingTo!.imageUrl.isNotEmpty) ...[
                                                      Icon(
                                                        Icons.photo,
                                                        size: 16,
                                                        color: AppColors.textSecondary,
                                                      ),
                                                      const SizedBox(width: 4),
                                                    ],
                                                    Expanded(
                                                      child: Text(
                                                        ComplaintPreviewHelper.formatLastMessage(_replyingTo),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 9.rf,
                                                          color: AppColors.textSecondary,
                                                        ),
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
                                              final rImgs = _replyingTo!.imageUrls.isNotEmpty
                                                  ? _replyingTo!.imageUrls
                                                  : (_replyingTo!.imageUrl.isNotEmpty ? [_replyingTo!.imageUrl] : <String>[]);
                                              if (rImgs.isEmpty) return const SizedBox();
                                              return Container(
                                                margin: const EdgeInsets.only(right: 12),
                                                child: Stack(
                                                  children: [
                                                    ClipRRect(
                                                      borderRadius: BorderRadius.circular(4),
                                                      child: CachedNetworkImage(
                                                        imageUrl: rImgs.first,
                                                        width: 36,
                                                        height: 36,
                                                        fit: BoxFit.cover,
                                                      ),
                                                    ),
                                                    if (rImgs.length > 1)
                                                      Positioned(
                                                        right: 0,
                                                        bottom: 0,
                                                        child: Container(
                                                          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                                                          decoration: BoxDecoration(
                                                            color: Colors.black.withValues(alpha: 0.7),
                                                            borderRadius: const BorderRadius.only(
                                                              topLeft: Radius.circular(4),
                                                              bottomRight: Radius.circular(4),
                                                            ),
                                                          ),
                                                          child: Text(
                                                            '+${rImgs.length}',
                                                            style: const TextStyle(
                                                              color: Colors.white,
                                                              fontSize: 8,
                                                              fontWeight: FontWeight.bold,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              );
                                            },
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.close_rounded,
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
                                                style: TextStyle(
                                                  fontSize: 10.rf,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                _editingMsg!.message,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 10.rf,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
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
                                        uid: FirebaseAuth.instance.currentUser?.uid ?? '',
                                        isRecording: false,
                                      );
                                    },
                                    onCancel: () {
                                      setState(() => _isRecordingVoice = false);
                                      _typingService.setRecording(
                                        complaintId: complaint.complaintId,
                                        uid: FirebaseAuth.instance.currentUser?.uid ?? '',
                                        isRecording: false,
                                      );
                                    },
                                    onSend: (file, duration) async {
                                      _typingService.setRecording(
                                        complaintId: complaint.complaintId,
                                        uid: FirebaseAuth.instance.currentUser?.uid ?? '',
                                        isRecording: false,
                                      );
                                      await _sendVoiceNote(file, duration, complaint, complaintNotifier);
                                      if (mounted) setState(() => _isRecordingVoice = false);
                                    },
                                  )
                                else
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Container(
                                        margin: const EdgeInsets.only(right: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: AppColors.border.withValues(alpha: 0.5),
                                          ),
                                        ),
                                        child: IconButton(
                                          onPressed: _pickImages,
                                          icon: Icon(
                                            Icons.image_outlined,
                                            color: AppColors.primary,
                                            size: 22,
                                          ),
                                          tooltip: 'Attach photos (up to 5)',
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
                                              style: TextStyle(
                                                color: AppColors.textPrimary,
                                                fontSize: 11.rf,
                                                fontWeight: FontWeight.w500,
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
                                                hintStyle: TextStyle(
                                                  fontSize: 11.rf,
                                                  color: AppColors.textMuted,
                                                  fontWeight: FontWeight.w400,
                                                ),
                                                hintText: 'Type a message...',
                                              ),
                                              validator: (value) {
                                                if ((value == null || value.trim().isEmpty) &&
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
                                      if (messageController.text.trim().isNotEmpty ||
                                          _selectedImages.isNotEmpty ||
                                          _editingMsg != null)
                                        Container(
                                          height: 48,
                                          width: 48,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                AppColors.primary,
                                                AppColors.primary.withValues(alpha: 0.8)
                                              ],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: AppColors.primary.withValues(alpha: 0.3),
                                                blurRadius: 8,
                                                offset: const Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: IconButton(
                                            onPressed: () async {
                                              closeKeyboard(context);
                                              if (formKey.currentState!.validate() ||
                                                  _selectedImages.isNotEmpty) {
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
                                                          true, updated, context);
                                                } else {
                                                  final imagesToUpload =
                                                      List<File>.from(_selectedImages);
                                                  final replyMsg = _replyingTo;
                                                  setState(() {
                                                    _selectedImages.clear();
                                                    _replyingTo = null;
                                                  });

                                                  final residentUser = widget.users.firstWhere(
                                                    (element) => element.uid == complaint.userId,
                                                    orElse: () => userState.user.value!,
                                                  );

                                                  final messageId = const Uuid().v4();

                                                  if (imagesToUpload.isEmpty) {
                                                    await complaintNotifier
                                                        .createComplaintConversation(
                                                      ComplaintConversation(
                                                        id: messageId,
                                                        complaintId:
                                                            complaint.complaintId,
                                                        createdAt: DateTime.now(),
                                                        message: messageText,
                                                        imageUrl: '',
                                                        imageUrls: const [],
                                                        isManger: false,
                                                        uid:
                                                            userState.user.value!.uid,
                                                        authorRole: 'resident',
                                                        authorName: residentUser.name,
                                                        repliedToMsgId: replyMsg?.id,
                                                        repliedToText:
                                                            replyMsg != null
                                                                ? (replyMsg.message
                                                                        .isNotEmpty
                                                                    ? replyMsg.message
                                                                    : (replyMsg.voiceNoteUrl != null
                                                                        ? 'Voice note'
                                                                        : 'Photo'))
                                                                : null,
                                                        repliedToSenderName:
                                                            replyMsg != null
                                                                ? (replyMsg.authorRole == 'technician'
                                                                    ? 'Technician'
                                                                    : (replyMsg.isManger
                                                                        ? 'Manager'
                                                                        : 'Resident'))
                                                                : null,
                                                        repliedToImageUrl:
                                                            replyMsg?.imageUrl,
                                                      ),
                                                      complaint,
                                                      context,
                                                    );
                                                  } else {
                                                    final localPaths = imagesToUpload.map((f) => f.path).toList();
                                                    final optimisticConversation = ComplaintConversation(
                                                      id: messageId,
                                                      complaintId: complaint.complaintId,
                                                      createdAt: DateTime.now(),
                                                      message: messageText,
                                                      imageUrl: localPaths.first,
                                                      imageUrls: localPaths,
                                                      isManger: false,
                                                      uid: userState.user.value!.uid,
                                                      authorRole: 'resident',
                                                      authorName: residentUser.name,
                                                      isPending: true,
                                                      repliedToMsgId: replyMsg?.id,
                                                      repliedToText: replyMsg != null
                                                          ? (replyMsg.message.isNotEmpty
                                                              ? replyMsg.message
                                                              : (replyMsg.voiceNoteUrl != null
                                                                  ? 'Voice note'
                                                                  : 'Photo'))
                                                          : null,
                                                      repliedToSenderName: replyMsg != null
                                                          ? (replyMsg.authorRole == 'technician'
                                                              ? 'Technician'
                                                              : (replyMsg.isManger
                                                                  ? 'Manager'
                                                                  : 'Resident'))
                                                          : null,
                                                      repliedToImageUrl: replyMsg?.imageUrl,
                                                    );

                                                    final pendingItem = _PendingUploadItem(
                                                      conversation: optimisticConversation,
                                                      uploadTasks: [],
                                                      progress: 0.0,
                                                    );

                                                    setState(() {
                                                      _pendingUploads[messageId] = pendingItem;
                                                    });

                                                    _uploadImagesAndSend(
                                                      messageId: messageId,
                                                      images: imagesToUpload,
                                                      optimisticConversation: optimisticConversation,
                                                      complaint: complaint,
                                                      complaintNotifier: complaintNotifier,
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
                                            color: AppColors.primary.withValues(alpha: 0.12),
                                            shape: BoxShape.circle,
                                          ),
                                          child: IconButton(
                                            onPressed: () {
                                              closeKeyboard(context);
                                              setState(() {
                                                _isRecordingVoice = true;
                                              });
                                              final myName = ref.read(userProvider).user.value?.name ?? 'Resident';
                                              _typingService.setRecording(
                                                complaintId: complaint.complaintId,
                                                uid: FirebaseAuth.instance.currentUser?.uid ?? '',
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
            Visibility(
              visible: complaintState.loadingState ==
                      ComplaintLoadingState.loading &&
                  _isSigningOff,
              child: const LoadingWidget(
                message: 'Processing sign-off...',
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
    final isOwnMessage =
        !msg.isManger && (msg.uid == myUid || myUid.isNotEmpty);
    final isWithinTimeLimit =
        DateTime.now().difference(msg.createdAt).inMinutes < 5;
    final hasText = msg.message.trim().isNotEmpty;
    final isEditable =
        isOwnMessage && isWithinTimeLimit && hasText && !isClosed;
    final isUnsendable = isOwnMessage && isWithinTimeLimit && !isClosed;
    final canReply = !isClosed;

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
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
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
                    subtitle: 'Quote this message in your reply',
                    onTap: () {
                      Navigator.pop(context);
                      setState(() {
                        _replyingTo = msg;
                        _editingMsg = null;
                      });
                      focusNode.requestFocus();
                    },
                  ),
                if (hasText)
                  _sheetActionTile(
                    icon: Icons.copy_rounded,
                    label: 'Copy Text',
                    subtitle: 'Copy message content to clipboard',
                    onTap: () {
                      Navigator.pop(context);
                      Clipboard.setData(ClipboardData(text: msg.message));
                      showSuccessSnack(
                        context: context,
                        message: 'Copied to clipboard',
                      );
                    },
                  ),
                if (isEditable)
                  _sheetActionTile(
                    icon: Icons.edit_outlined,
                    label: 'Edit Message',
                    subtitle:
                        'Available for ${5 - DateTime.now().difference(msg.createdAt).inMinutes}m',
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
                if (isUnsendable)
                  _sheetActionTile(
                    icon: Icons.delete_outline_rounded,
                    label: 'Unsend Message',
                    subtitle: 'Remove this message for everyone',
                    isDestructive: true,
                    onTap: () {
                      Navigator.pop(context);
                      ref
                          .read(complainrControllerProvider.notifier)
                          .deleteComplaintConversation(
                            widget.complaint.complaintId,
                            msg.id,
                          );
                    },
                  ),
                _sheetActionTile(
                  icon: Icons.delete_sweep_outlined,
                  label: 'Delete for me',
                  subtitle: 'Hide this message from your device only',
                  isDestructive: true,
                  onTap: () {
                    Navigator.pop(context);
                    final myUid = ref.read(userProvider).user.value?.uid;
                    if (myUid != null && myUid.isNotEmpty) {
                      ref
                          .read(complainrControllerProvider.notifier)
                          .softDeleteComplaintConversation(
                            widget.complaint.complaintId,
                            msg.id,
                            myUid,
                          );
                    }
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

  Widget _sheetActionTile({
    required IconData icon,
    required String label,
    String? subtitle,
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
                    style: TextStyle(
                      fontSize: 11.5.rf,
                      fontWeight: FontWeight.w600,
                      color: isDestructive
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF1F2937),
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 9.5.rf,
                        color: isDestructive
                            ? const Color(0xFFDC2626).withValues(alpha: 0.7)
                            : const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
                style: TextStyle(
                  fontSize: 12.5.rf,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Start the conversation below",
                style: TextStyle(fontSize: 10.5.rf, color: AppColors.textMuted),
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
            style: TextStyle(
              fontSize: 9.5.rf,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade600,
            ),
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
    final extraCount = (showWelcome ? 1 : 0) + (hasTyping ? 1 : 0);

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      shrinkWrap: true,
      reverse: true,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemCount: reverseData.length + extraCount,
      itemBuilder: (context, index) {
        if (hasTyping && index == 0) {
          return TypingChatPill(participants: _activeParticipants);
        }

        final messageIndex = hasTyping ? index - 1 : index;

        if (showWelcome && messageIndex == reverseData.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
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
                    style: TextStyle(
                      fontSize: 12.rf,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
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
          if (a.message.startsWith('system:') || b.message.startsWith('system:')) {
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
          final displayMsg = ComplaintPreviewHelper.formatSystemMessage(msg.message, isManager: false);
          IconData systemIcon = Icons.info_outline_rounded;
          if (displayMsg.contains('signed off') || displayMsg.contains('completed') || displayMsg.contains('resolved')) {
            systemIcon = Icons.check_circle_outline_rounded;
          } else if (displayMsg.contains('opened')) {
            systemIcon = Icons.visibility_outlined;
          } else if (displayMsg.contains('closed') || displayMsg.contains('cancelled')) {
            systemIcon = Icons.lock_outline_rounded;
          } else if (displayMsg.contains('technician') || displayMsg.contains('assigned') || displayMsg.contains('work')) {
            systemIcon = Icons.engineering_outlined;
          }
          messageWidget = Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFECEFF4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(systemIcon, size: 13,
                      color: const Color(0xFF6B7280)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      displayMsg,
                      style: TextStyle(
                        fontSize: 10.rf,
                        color: const Color(0xFF4B5563),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.1,
                      ),
                      textAlign: TextAlign.center,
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
            onCancelUpload: pendingItem != null
                ? () => _cancelPendingUpload(msg.id)
                : null,
            onLongPress: () =>
                _showMessageOptions(context, msg, isClosed: isClosed),
            onReplyTap: _scrollToMessage,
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

          wrappedMessage = KeyedSubtree(
              key: itemKey,
              child: Dismissible(
                key: ValueKey(msg.id),
                direction: isClosed
                    ? DismissDirection.none
                    : DismissDirection.startToEnd,
                confirmDismiss: (direction) async {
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
                        title: "Ticket Details",
                        icon: Icons.receipt_long_outlined,
                        accent: AppColors.primary,
                        onClose: () => Navigator.pop(modalContext),
                      ),
                      Divider(height: 1, color: AppColors.border.withValues(alpha: 0.6)),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Subject of matter
                              _buildDetailSection(
                                  "Subject",
                                  Text(
                                    complaint.subjectOfMatter,
                                    style: TextStyle(
                                      fontSize: 14.5.rf,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                      height: 1.3,
                                    ),
                                  )),
                              const SizedBox(height: 20),

                              // Status Details
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "CURRENT STATUS",
                                          style: TextStyle(
                                            fontSize: 9.5.rf,
                                            color: AppColors.textMuted,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        buildStatusWidget(complaint.status),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 22),

                              // Priority
                              if (complaint.isFacilityMaintenance) ...[
                                _buildBadgeDetailCard(
                                  title: "Priority",
                                  value: complaint.priority ?? "N/A",
                                  icon: Icons.priority_high_outlined,
                                  valueColor:
                                      _getPriorityColor(complaint.priority),
                                ),
                                const SizedBox(height: 22),

                                // Assigned Technician
                                if (complaint.assignedTechnicianName != null) ...[
                                  Text(
                                    "ASSIGNED TECHNICIAN",
                                    style: TextStyle(
                                      fontSize: 9.5.rf,
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: _softCardDecoration(
                                        color: AppColors.surface, radius: 16),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 20,
                                          backgroundColor:
                                              AppColors.teal.withValues(alpha: 0.1),
                                          child: Icon(Icons.engineering_outlined,
                                              color: AppColors.teal),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                complaint.assignedTechnicianName!,
                                                style: TextStyle(
                                                  fontSize: 12.5.rf,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                "Technician",
                                                style: TextStyle(
                                                  fontSize: 10.rf,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                ],

                                // Linked Bill / Cost
                                if (complaint.linkedBillId != null &&
                                    complaint.linkedBillId!.isNotEmpty) ...[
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
                                      final isPaid = bill
                                              .isPaidByResident(currentUser.uid) ||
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
                                              ? AppColors.teal.withValues(alpha: 0.08)
                                              : Colors.amber.shade50,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: isPaid
                                                ? AppColors.teal.withValues(alpha: 0.3)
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
                                                    style: TextStyle(
                                                      fontSize: 12.5.rf,
                                                      fontWeight: FontWeight.bold,
                                                      color: isPaid
                                                          ? AppColors.tealDark
                                                          : Colors.amber.shade900,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    'Amount: ₦${bill.amount}',
                                                    style: TextStyle(
                                                      fontSize: 10.5.rf,
                                                      color: isPaid
                                                          ? AppColors.textSecondary
                                                          : Colors.amber.shade900
                                                              .withValues(alpha: 0.8),
                                                    ),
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
                                                  Navigator.pop(
                                                      modalContext); // Close details sheet first
                                                  showModalBottomSheet(
                                                    context: outerContext,
                                                    isScrollControlled: true,
                                                    backgroundColor: Colors.white,
                                                    shape:
                                                        const RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.vertical(
                                                              top: Radius.circular(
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
