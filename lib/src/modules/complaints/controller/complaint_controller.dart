// ignore_for_file: avoid_print
import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/complaint_conversation.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/failure.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/model/token_model.dart';
import 'package:filter_housing_management_app/src/common/services/chat_drift_local_db_service.dart';
import 'package:filter_housing_management_app/src/common/services/chat_media_storage_service.dart';
import 'package:filter_housing_management_app/src/modules/complaints/repository/complaint_repository.dart';
import 'package:filter_housing_management_app/src/modules/complaints/state/complaint_state.dart';
import 'package:filter_housing_management_app/src/utils/safe_firestore.dart';
import 'package:filter_housing_management_app/src/utils/complaint_preview_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

final complainrControllerProvider =
    StateNotifierProvider<ComplaintController, ComplaintState>(
  (ref) {
    final repository = ref.read(complaintRepositoryProvider);
    return ComplaintController(repository);
  },
);

class ComplaintController extends StateNotifier<ComplaintState> {
  final ComplaintRepository _repository;
  ComplaintController(this._repository)
      : super(
          ComplaintState(
            complaint: const AsyncLoading(),
            loadingState: ComplaintLoadingState.idle,
          ),
        );

  Stream<QuerySnapshot<Complaint>> get getComplaints =>
      _repository.getComplaints;
  Stream<QuerySnapshot<ComplaintConversation>> getComplaintConversationById(
          String id,
          {int limit = 30}) =>
      _repository.getComplaintConversationById(id, limit: limit);
  Stream<QuerySnapshot> get getComplaintConversation =>
      _repository.getComplaintConversation;

  Future<void> createComplaint({
    required Complaint complaint,
    required BuildContext context,
    required ComplaintConversation convesation,
  }) async {
    final selectedFile = state.file;
    state = ComplaintState(
      complaint: const AsyncLoading(),
      file: selectedFile,
      loadingState: selectedFile == null
          ? ComplaintLoadingState.creating
          : ComplaintLoadingState.uploadingMedia,
      loadingMessage:
          selectedFile == null ? 'Creating complaint...' : 'Uploading photo...',
    );

    File? sentFile;
    String? uploadedUrl;
    try {
      var initialConversation = convesation;
      if (selectedFile != null) {
        sentFile = await ChatMediaStorageService.instance.saveMedia(
          selectedFile,
          ChatMediaType.image,
          customFileName: 'IMG_${convesation.id}_0',
          isSent: true,
        );
        final uploadResult =
            await _repository.uploadImage(sentFile, convesation);
        uploadedUrl = uploadResult.fold<String?>(
          (url) => url,
          (_) => null,
        );
        if (uploadedUrl == null) {
          final failure = uploadResult.fold<Failure?>(
            (_) => null,
            (error) => error,
          );
          throw StateError(failure?.message ?? 'Could not upload the photo');
        }

        initialConversation = convesation.copyWith(
          imageUrl: uploadedUrl,
          imageUrls: [uploadedUrl],
          mediaType: 'photo',
          localMediaPaths: [sentFile.path],
          downloadStatus: 'completed',
          uploadStatus: 'completed',
          transferProgress: 1,
          fileSizeBytes: await sentFile.length(),
        );
      }

      state = ComplaintState(
        complaint: const AsyncLoading(),
        file: selectedFile,
        loadingState: ComplaintLoadingState.creating,
        loadingMessage: 'Creating complaint...',
      );

      final result = await _repository.createComplaintWithConversation(
        complaint: complaint,
        conversation: initialConversation,
      );
      final failure = result.fold<Failure?>((_) => null, (error) => error);
      if (failure != null) {
        if (uploadedUrl != null) {
          await _repository.deleteUploadedImage(uploadedUrl);
        }
        if (!context.mounted) return;
        _showComplaintCreationError(context, failure.message);
        return;
      }

      final notificationModel = NotificationModel(
          usersViewed: [],
          estateId: complaint.estateId,
          targetUid: [complaint.estateId],
          id: const Uuid().v4(),
          title: 'New Complaint',
          details: complaint.subjectOfMatter,
          notificationType: NotificationType.complaint.name,
          createdDate: DateTime.now());

      await sendNotification(model: notificationModel);
      await sendPushNotification(notificationModel);

      if (sentFile != null) {
        try {
          await ChatLocalDbService.instance.insertOrUpdateChatMessage(
            initialConversation,
          );
        } catch (error, stackTrace) {
          debugPrint('Failed to cache the initial complaint photo: $error');
          debugPrintStack(stackTrace: stackTrace);
        }
      }

      if (!mounted || !context.mounted) return;
      state = ComplaintState(
        complaint: AsyncData(complaint),
        file: null,
        loadingState: ComplaintLoadingState.success,
        loadingMessage: 'Complaint created',
      );
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!context.mounted) return;
      state = ComplaintState(
        complaint: AsyncData(complaint),
        loadingState: ComplaintLoadingState.idle,
      );
      await WidgetsBinding.instance.endOfFrame;
      if (context.mounted) context.pop();
    } catch (error, stackTrace) {
      debugPrint('Failed to create complaint with media: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (uploadedUrl != null) {
        await _repository.deleteUploadedImage(uploadedUrl);
      }
      if (mounted && context.mounted) {
        _showComplaintCreationError(context, error.toString());
      }
    }
  }

  void _showComplaintCreationError(BuildContext context, String message) {
    state = ComplaintState(
      complaint: AsyncError(message, StackTrace.current),
      file: state.file,
      loadingState: ComplaintLoadingState.idle,
    );
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text('Failed to create complaint: $message')),
    );
  }

  Future<void> deleteComplaintConversation(
      String complaintId, String messageId) async {
    await _repository.deleteComplaintConversation(complaintId, messageId);
  }

  Future<void> unsendComplaintConversation({
    required String complaintId,
    required String messageId,
    required String deletedBy,
    required Iterable<String> mediaUrls,
    required Iterable<String> storagePaths,
  }) =>
      _repository.unsendComplaintConversation(
        complaintId: complaintId,
        messageId: messageId,
        deletedBy: deletedBy,
        mediaUrls: mediaUrls,
        storagePaths: storagePaths,
      );

  Future<void> markConversationMessagesRead({
    required String complaintId,
    required List<String> messageIds,
    required String readerUid,
  }) =>
      _repository.markConversationMessagesRead(
        complaintId: complaintId,
        messageIds: messageIds,
        readerUid: readerUid,
      );

  Future<void> softDeleteComplaintConversation(
      String complaintId, String messageId, String uid) async {
    await _repository.softDeleteComplaintConversation(
        complaintId, messageId, uid);
  }

  Future<void> softDeleteComplaint(String complaintId, String uid) async {
    final estateId = _repository.eid;
    final complaintSnapshot = await FirebaseFirestore.instance
        .collection(FP.complaints(estateId))
        .doc(complaintId)
        .get();
    if (!complaintSnapshot.exists) {
      throw StateError('The complaint no longer exists.');
    }
    final complaint = Complaint.fromMap({
      ...complaintSnapshot.data()!,
      'estate_id': estateId,
    });
    final closedNow = await _repository.softDeleteComplaint(complaintId, uid);
    if (closedNow) {
      await notifyComplaintClosed(complaint: complaint, closedByUid: uid);
    }
  }

  Future<void> updateComplaintConversation(
    bool isChatPage,
    ComplaintConversation conversationConversation,
    BuildContext context,
  ) async {
    final result =
        await _repository.updateComplaintConversation(conversationConversation);
    result.fold(
      (l) {
        if (!isChatPage) {
          context.pop();
        }
        state = ComplaintState(
          complaint: state.complaint,
          file: state.file,
          loadingState: ComplaintLoadingState.idle,
        );
      },
      (failure) {
        state = ComplaintState(
          complaint: state.complaint,
          file: state.file,
          loadingState: ComplaintLoadingState.idle,
        );
      },
    );
  }

  Future<Either<bool, Failure>> createComplaintConversation(
    ComplaintConversation conversationConversation,
    Complaint complaint,
    BuildContext context, {
    List<DocumentReference<Map<String, dynamic>>> activityLogRefs = const [],
    Map<String, dynamic>? activityEntry,
    bool notifyOnSuccess = true,
  }) async {
    final fileToUpload = state.file;
    if (fileToUpload != null) {
      state = ComplaintState(
        file: null,
        complaint: state.complaint,
        loadingState: state.loadingState,
      );
    }

    final result = await _repository.createComplaintConversation(
      conversationConversation,
      activityLogRefs: activityLogRefs,
      activityEntry: activityEntry,
    );

    String notifBody = conversationConversation.message;
    if (notifBody.isEmpty) {
      if (conversationConversation.voiceNoteUrl != null &&
          conversationConversation.voiceNoteUrl!.isNotEmpty) {
        final duration = conversationConversation.voiceNoteDurationSeconds;
        if (duration != null && duration > 0) {
          final m = duration ~/ 60;
          final s = (duration % 60).toString().padLeft(2, '0');
          notifBody = 'Voice note ($m:$s)';
        } else {
          notifBody = 'Voice note';
        }
      } else {
        notifBody =
            ComplaintPreviewHelper.mediaSummary(conversationConversation);
        if (notifBody.isEmpty) notifBody = 'New message';
      }
    }

    final wasCreated = result.fold((created) => created, (_) => false);
    if (wasCreated && notifyOnSuccess) {
      unawaited(() async {
        try {
          final recipients = await _getComplaintMessageRecipients(complaint);
          await _dispatchComplaintNotification(
            estateId: complaint.estateId,
            targetUids: recipients,
            title: 'New Message',
            details: notifBody,
          );
        } catch (e) {
          debugPrint('Complaint message notification failed: $e');
        }
      }());
    }

    result.fold(
      (_) {
        if (fileToUpload != null) {
          uploadImage(
            file: fileToUpload,
            conversation: conversationConversation,
            isChatPage: true,
            context: context,
          );
        }
      },
      (_) {
        state = ComplaintState(
          complaint: state.complaint,
          file: fileToUpload,
          loadingState: ComplaintLoadingState.idle,
        );
      },
    );
    return result;
  }

  Future<File?> pickImage() async {
    try {
      final imageTemp = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 25,
      );

      final image = File(imageTemp!.path);

      state = ComplaintState(
        file: image,
        complaint: const AsyncLoading(),
        loadingState: ComplaintLoadingState.idle,
      );

      return image;
    } catch (e) {
      state = ComplaintState(
        complaint: const AsyncLoading(),
        loadingState: ComplaintLoadingState.idle,
      );
    }
    return null;
  }

  Future<void> removeImage() async {
    try {
      state = ComplaintState(
        file: null,
        complaint: const AsyncLoading(),
        loadingState: ComplaintLoadingState.idle,
      );
    } catch (e) {
      state = ComplaintState(
        complaint: const AsyncLoading(),
        loadingState: ComplaintLoadingState.idle,
      );
    }
  }

  Future<void> updateComplaint(Complaint complaint) async {
    state = ComplaintState(
      complaint: const AsyncLoading(),
      file: state.file,
      loadingState: ComplaintLoadingState.loading,
    );
    try {
      await _repository.updateComplaint(complaint);
      state = ComplaintState(
        complaint: AsyncData(complaint),
        file: state.file,
        loadingState: ComplaintLoadingState.idle,
      );
    } catch (e) {
      state = ComplaintState(
        complaint: AsyncError(e.toString(), StackTrace.current),
        file: state.file,
        loadingState: ComplaintLoadingState.idle,
      );
    }
  }

  Future<void> signOffComplaint(String complaintId, String userId) async {
    state = ComplaintState(
      complaint: const AsyncLoading(),
      file: state.file,
      loadingState: ComplaintLoadingState.loading,
    );
    try {
      await _repository.signOffComplaint(complaintId, userId);

      // Notify Managers and assigned Technician about Resident Sign-off
      try {
        final estateId = _repository.eid;
        final complaintDoc = await FirebaseFirestore.instance
            .collection('estates')
            .doc(estateId)
            .collection('complaints')
            .doc(complaintId)
            .get();

        if (complaintDoc.exists && complaintDoc.data() != null) {
          final data = complaintDoc.data()!;
          final subject = data['subject_of_matter'] as String? ?? 'Complaint';
          final techId = data['assigned_technician_id'] as String?;

          // A. Notify Managers
          final managersQuery = await FirebaseFirestore.instance
              .collection('users')
              .where('user_type', isEqualTo: 'manager')
              .where('estate_id', isEqualTo: estateId)
              .get();

          for (final managerDoc in managersQuery.docs) {
            final managerId = managerDoc.id;
            final managerNotif = NotificationModel(
              id: const Uuid().v4(),
              targetUid: [managerId],
              usersViewed: [],
              title: 'Resident Complaint Signed Off',
              details:
                  'The resident has signed off and verified work on complaint "$subject" as completed.',
              notificationType: NotificationType.complaint.name,
              createdDate: DateTime.now(),
              estateId: estateId,
            );
            await sendNotification(model: managerNotif);
            await _repository.sendPushNotification(managerId, managerNotif);
          }

          // B. Notify Technician
          if (techId != null && techId.isNotEmpty) {
            final techNotif = NotificationModel(
              id: const Uuid().v4(),
              targetUid: [techId],
              usersViewed: [],
              title: 'Complaint Signed Off by Resident',
              details:
                  'The resident has signed off and verified work on complaint "$subject" as completed.',
              notificationType: NotificationType.complaint.name,
              createdDate: DateTime.now(),
              estateId: estateId,
            );
            await sendNotification(model: techNotif);
            await _repository.sendPushNotification(techId, techNotif);
          }
        }
      } catch (_) {}

      state = ComplaintState(
        complaint: state.complaint,
        file: state.file,
        loadingState: ComplaintLoadingState.idle,
      );
    } catch (e) {
      state = ComplaintState(
        complaint: AsyncError(e.toString(), StackTrace.current),
        file: state.file,
        loadingState: ComplaintLoadingState.idle,
      );
    }
  }

  Future<void> uploadImage({
    required File file,
    required ComplaintConversation conversation,
    required bool isChatPage,
    required BuildContext context,
  }) async {
    final result = await _repository.uploadImage(file, conversation);

    result.fold(
      (downloadUrl) {
        updateComplaintConversation(
          isChatPage,
          conversation.copyWith(imageUrl: downloadUrl),
          context,
        );
      },
      (failure) {
        state = ComplaintState(
          complaint: state.complaint,
          file: state.file,
          loadingState: ComplaintLoadingState.idle,
        );
      },
    );
  }

  Future<void> sendNotification({
    required NotificationModel model,
  }) async {
    try {
      await _repository.createNotification(model);
    } catch (e) {
      print(e);
    }
  }

  Future<void> sendPushNotification(NotificationModel model) async {
    try {
      // Get the manager's UID (not FCM token) — OneSignal.login(uid) means
      // external_id == UID, so we must target the UID, not the FCM token.
      String? uid = await _getManagerUidForEstate(model.targetUid.first);
      if (uid != null) {
        await _repository.sendPushNotification(uid, model);
      }
    } catch (e, stackTrace) {
      debugPrint('Failed to dispatch complaint push notification: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> notifyComplaintClosed({
    required Complaint complaint,
    required String closedByUid,
  }) async {
    final recipients = <String>{};
    try {
      recipients.addAll(await _managerUids(complaint.estateId));
    } catch (e, stackTrace) {
      debugPrint('Failed to find ticket closure recipients: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
    try {
      final technicianUid = complaint.assignedTechnicianId;
      if (technicianUid != null && technicianUid.isNotEmpty) {
        recipients.add(technicianUid);
      }
      recipients.remove(closedByUid);
      if (recipients.isEmpty) return;

      await _dispatchComplaintNotification(
        estateId: complaint.estateId,
        targetUids: recipients,
        title: 'Ticket Closed',
        details: 'The resident closed ticket "${complaint.subjectOfMatter}".',
      );
    } catch (e, stackTrace) {
      debugPrint('Ticket closure notification failed: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<Set<String>> _getComplaintMessageRecipients(
    Complaint complaint,
  ) async {
    final recipients = <String>{};
    try {
      recipients.addAll(await _managerUids(complaint.estateId));
    } catch (e, stackTrace) {
      debugPrint('Failed to find complaint message managers: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
    final technicianUid = complaint.assignedTechnicianId;
    if (technicianUid != null && technicianUid.isNotEmpty) {
      recipients.add(technicianUid);
    }
    recipients.remove(complaint.userId);
    return recipients;
  }

  Future<Set<String>> _managerUids(String estateId) async {
    final snapshots = await Future.wait([
      FirebaseFirestore.instance
          .collection(FP.usersGlobal)
          .where('user_type', isEqualTo: 'manager')
          .where('estate_id', isEqualTo: estateId)
          .get(),
      FirebaseFirestore.instance
          .collection(FP.users(estateId))
          .where('user_type', isEqualTo: 'manager')
          .get(),
    ]);
    return snapshots
        .expand((snapshot) => snapshot.docs.map((document) => document.id))
        .toSet();
  }

  Future<void> _dispatchComplaintNotification({
    required String estateId,
    required Iterable<String> targetUids,
    required String title,
    required String details,
  }) async {
    final recipients =
        targetUids.where((uid) => uid.isNotEmpty).toSet().toList();
    if (recipients.isEmpty) return;

    final model = NotificationModel(
      id: const Uuid().v4(),
      title: title,
      details: details,
      notificationType: NotificationType.complaint.name,
      createdDate: DateTime.now(),
      estateId: estateId,
      targetUid: recipients,
      usersViewed: [],
      source: 'estate',
    );
    await _repository.createNotification(model);
    for (final uid in recipients) {
      try {
        final registeredUid = await _getRegisteredUid(uid, estateId);
        if (registeredUid != null) {
          await _repository.sendPushNotification(registeredUid, model);
        }
      } catch (e, stackTrace) {
        debugPrint('Failed to push complaint notification to $uid: $e');
        debugPrintStack(stackTrace: stackTrace);
      }
    }
  }

  Future<String?> _getRegisteredUid(String uid, String estateId) async {
    final tokenDocuments = await FirebaseFirestore.instance
        .collection(FP.tokens(estateId))
        .where('uid', isEqualTo: uid)
        .limit(1)
        .get();
    if (tokenDocuments.docs.isEmpty) return null;
    return TokenModel.fromMap(tokenDocuments.docs.first.data()).uid;
  }

  /// Returns the UID of the manager for the given estateId.
  /// This UID is the OneSignal external_id (set via OneSignal.login(uid)).
  Future<String?> _getManagerUidForEstate(String estateId) async {
    try {
      final userDocs = await FirebaseFirestore.instance
          .collection(FP.usersGlobal)
          .where('user_type', isEqualTo: 'manager')
          .where('estate_id', isEqualTo: estateId)
          .get();

      final user =
          userDocs.docs.map((e) => EstateUser.fromMap(e.data())).toList().first;

      // Verify this manager has a registered device (appears in tokens collection)
      final tokenDocs = await FirebaseFirestore.instance
          .collection(FP.tokens(estateId))
          .get();
      final tokenList =
          tokenDocs.docs.map((e) => TokenModel.fromMap(e.data())).toList();

      final hasDevice = tokenList.any((element) => element.uid == user.uid);
      if (!hasDevice) return null;

      // Return the UID — this is what OneSignal.login(uid) registered as external_id
      return user.uid;
    } catch (e) {
      return null;
    }
  }

  Future<void> autoCloseIdleComplaints(String estateId) async {
    try {
      final slaDoc =
          await FirebaseFirestore.instance.doc(FP.slaGeneral(estateId)).get();

      final data = slaDoc.data();
      final autoCloseEnabled = data?['auto_close_enabled'] as bool? ?? false;
      final autoCloseHours = (data?['auto_close_hours'] as num?)?.toInt() ?? 72;

      if (!autoCloseEnabled) return;

      final openComplaintsQuery = await FirebaseFirestore.instance
          .collection('estates')
          .doc(estateId)
          .collection('complaints')
          .where('status', isEqualTo: 'Open')
          .get();

      final now = DateTime.now();

      for (final doc in openComplaintsQuery.docs) {
        final complaintData = doc.data();
        if (complaintData['updated_at'] == null) continue;

        final updatedAt = (complaintData['updated_at'] as Timestamp).toDate();
        final diff = now.difference(updatedAt).inHours;

        if (diff >= autoCloseHours) {
          final complaintId = doc.id;
          final db = FirebaseFirestore.instance;
          final complaintRef = db
              .collection('estates')
              .doc(estateId)
              .collection('complaints')
              .doc(complaintId);
          final msgId = const Uuid().v4();
          final convoRef = complaintRef.collection('conversations').doc(msgId);

          final didClose = await SafeFirestore.write(db, (tx) async {
            final latestComplaint = await tx.get(complaintRef);
            if (!latestComplaint.exists ||
                latestComplaint.data()?['status']?.toString().toLowerCase() !=
                    'open') {
              return false;
            }
            tx.update(complaintRef, {'status': 'Closed'});
            tx.set(convoRef, {
              'id': msgId,
              'complaint_id': complaintId,
              'created_at': Timestamp.now(),
              'message': 'system:closed_inactivity',
              'image_url': '',
              'is_manger': true,
              'uid': FirebaseAuth.instance.currentUser?.uid ?? '',
            });
            return true;
          });
          if (didClose) {
            final residentUid = complaintData['user_id']?.toString() ?? '';
            final technicianUid =
                complaintData['assigned_technician_id']?.toString();
            final recipients = <String>{
              if (residentUid.isNotEmpty) residentUid,
            };
            if (technicianUid != null && technicianUid.isNotEmpty) {
              recipients.add(technicianUid);
            }
            try {
              recipients.addAll(await _managerUids(estateId));
            } catch (e, stackTrace) {
              debugPrint('Failed to find automatic closure managers: $e');
              debugPrintStack(stackTrace: stackTrace);
            }
            await _dispatchComplaintNotification(
              estateId: estateId,
              targetUids: recipients,
              title: 'Ticket Closed',
              details:
                  'The system closed ticket "${complaintData['subject_of_matter']?.toString() ?? 'Complaint'}" due to inactivity.',
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error auto-closing idle complaints: $e');
    }
  }
}
