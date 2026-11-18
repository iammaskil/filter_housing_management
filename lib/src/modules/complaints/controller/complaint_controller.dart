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
import 'package:filter_housing_management_app/src/modules/complaints/repository/complaint_repository.dart';
import 'package:filter_housing_management_app/src/modules/complaints/state/complaint_state.dart';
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

  Stream<QuerySnapshot> get getComplaints => _repository.getComplaints;
  Stream<List<Complaint>> get cachedComplaints => _repository.cachedComplaints;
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
    state = ComplaintState(
      complaint: const AsyncLoading(),
      file: state.file,
      loadingState: ComplaintLoadingState.loading,
    );

    final result = await _repository.createComplaint(complaint);

    final conversationResult =
        await _repository.createComplaintConversation(convesation);

    // Send push notification when complaint is created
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

    state = ComplaintState(
      complaint: result.fold(
        (_) {
          conversationResult.fold((success) {
            if (state.file != null) {
              uploadImage(
                file: state.file!,
                isChatPage: false,
                conversation: convesation,
                context: context,
              );
            } else {
              context.pop();
            }
          }, (failure) => null);

          return AsyncData(complaint);
        },
        (failure) => AsyncError(failure.message, StackTrace.current),
      ),
      file: state.file,
      loadingState: ComplaintLoadingState.idle,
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
    await _repository.softDeleteComplaint(complaintId, uid);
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
      } else if (conversationConversation.isVideo ||
          conversationConversation.videoUrls.isNotEmpty) {
        final videosCount = conversationConversation.videoUrls.length;
        notifBody = videosCount > 1 ? '$videosCount Videos' : 'Video';
        if (conversationConversation.imageUrls.isNotEmpty) {
          final photosCount = conversationConversation.imageUrls.length;
          notifBody += ', ${photosCount > 1 ? '$photosCount Photos' : 'Photo'}';
        }
      } else if (conversationConversation.imageUrls.isNotEmpty ||
          conversationConversation.imageUrl.isNotEmpty) {
        final photosCount = conversationConversation.imageUrls.isNotEmpty
            ? conversationConversation.imageUrls.length
            : 1;
        notifBody = photosCount > 1 ? '$photosCount Photos' : 'Photo';
      } else {
        notifBody = 'New message';
      }
    }

    final notificationModel = NotificationModel(
        usersViewed: [],
        estateId: complaint.estateId,
        targetUid: [complaint.estateId],
        id: const Uuid().v4(),
        title: 'New Message',
        details: notifBody,
        notificationType: NotificationType.complaint.name,
        createdDate: DateTime.now());

    final wasCreated = result.fold((created) => created, (_) => false);
    if (wasCreated && notifyOnSuccess) {
      unawaited(() async {
        try {
          await sendNotification(model: notificationModel);
          await sendPushNotification(notificationModel);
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
      try {
        await _repository.createComplaintConversation(ComplaintConversation(
          id: const Uuid().v4(),
          complaintId: complaintId,
          createdAt: DateTime.now(),
          message:
              'system: Resident successfully signed off this complaint as completed.',
          imageUrl: '',
          isManger: false,
          uid: userId,
        ));
      } catch (_) {}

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
      final slaDoc = await FirebaseFirestore.instance
          .collection('estates')
          .doc(estateId)
          .collection('settings')
          .doc('sla')
          .get();

      if (!slaDoc.exists) return;
      final data = slaDoc.data();
      if (data == null) return;

      final autoCloseEnabled = data['autoCloseEnabled'] ?? false;
      final autoCloseHours = data['autoCloseHours'] ?? 72;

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
            'message': 'system:closed_inactivity',
            'image_url': '',
            'is_manger': true,
            'uid': FirebaseAuth.instance.currentUser?.uid ?? '',
          });
        }
      }
    } catch (e) {
      debugPrint('Error auto-closing idle complaints: $e');
    }
  }
}
