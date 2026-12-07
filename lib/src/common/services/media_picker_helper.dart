import 'dart:io';

import 'package:filter_housing_management_app/src/common/services/chat_media_storage_service.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Shared camera/gallery picker with photo+video allow-list, 150 MB total cap,
/// and 5-item selection validation for complaint chat.
class MediaPickerHelper {
  MediaPickerHelper._();

  static Future<int> _readXFileSize(XFile item) async {
    try {
      final length = await item.length();
      if (length > 0) return length;
    } catch (_) {}
    try {
      final file = File(item.path);
      if (file.existsSync()) return file.lengthSync();
    } catch (_) {}
    return 0;
  }

  /// Captures a photo or video from the camera and validates slot and 150 MB
  /// total size limits before saving locally.
  static Future<File?> captureCameraMedia({
    required BuildContext context,
    required bool isVideo,
    required List<File> existingFiles,
    int imageQuality = 85,
  }) async {
    if (existingFiles.length >= ChatMediaStorageService.maxAttachmentCount) {
      showErrorSnack(
        context: context,
        errorMessage:
            'You can attach up to ${ChatMediaStorageService.maxAttachmentCount} media items at a time.',
      );
      return null;
    }

    final picker = ImagePicker();
    final XFile? picked;
    if (isVideo) {
      picked = await picker.pickVideo(
        source: ImageSource.camera,
        maxDuration: const Duration(minutes: 3),
      );
    } else {
      picked = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: imageQuality,
      );
    }
    if (picked == null || !context.mounted) return null;

    final sizeBytes = await _readXFileSize(picked);
    final existingBytes = ChatMediaStorageService.totalFileBytes(existingFiles);
    final validation = ChatMediaStorageService.validateMediaCandidates(
      candidates: [
        MediaSelectionCandidate(
          path: picked.path,
          mimeType: picked.mimeType,
          sizeBytes: sizeBytes,
        ),
      ],
      existingCount: existingFiles.length,
      existingTotalBytes: existingBytes,
    );

    if (validation.hasErrors) {
      if (context.mounted) {
        showErrorSnack(
          context: context,
          errorMessage:
              ChatMediaStorageService.buildValidationErrorMessage(validation)!,
        );
      }
      return null;
    }

    if (validation.accepted.isEmpty) {
      if (context.mounted) {
        showErrorSnack(
          context: context,
          errorMessage:
              'You can attach up to ${ChatMediaStorageService.maxAttachmentCount} media items at a time.',
        );
      }
      return null;
    }

    final accepted = validation.accepted.first;
    return ChatMediaStorageService.instance.saveMedia(
      File(accepted.candidate.path),
      accepted.type,
      isSent: true,
    );
  }

  /// Picks photos/videos from the gallery, rejecting non-media files (audio,
  /// PDFs, etc.) and oversized selections (>150 MB total) before copying.
  static Future<List<File>> pickGalleryMedia({
    required BuildContext context,
    required List<File> existingFiles,
  }) async {
    final availableSlots =
        ChatMediaStorageService.maxAttachmentCount - existingFiles.length;
    if (availableSlots <= 0) {
      showErrorSnack(
        context: context,
        errorMessage:
            'You can attach up to ${ChatMediaStorageService.maxAttachmentCount} media items at a time.',
      );
      return const [];
    }

    final picker = ImagePicker();
    final List<XFile> picked;
    if (availableSlots == 1) {
      final single = await picker.pickMedia();
      picked = single != null ? [single] : const [];
    } else {
      picked = await picker.pickMultipleMedia(limit: availableSlots);
    }
    if (!context.mounted || picked.isEmpty) return const [];

    final candidates = <MediaSelectionCandidate>[];
    for (final item in picked) {
      final sizeBytes = await _readXFileSize(item);
      candidates.add(
        MediaSelectionCandidate(
          path: item.path,
          mimeType: item.mimeType,
          sizeBytes: sizeBytes,
        ),
      );
    }
    if (!context.mounted) return const [];

    final existingBytes = ChatMediaStorageService.totalFileBytes(existingFiles);
    final validation = ChatMediaStorageService.validateMediaCandidates(
      candidates: candidates,
      existingCount: existingFiles.length,
      existingTotalBytes: existingBytes,
    );

    final savedFiles = <File>[];
    for (final item in validation.accepted) {
      final saved = await ChatMediaStorageService.instance.saveMedia(
        File(item.candidate.path),
        item.type,
        isSent: true,
      );
      savedFiles.add(saved);
    }

    if (context.mounted) {
      final errorMessage =
          ChatMediaStorageService.buildValidationErrorMessage(validation);
      if (errorMessage != null) {
        showErrorSnack(context: context, errorMessage: errorMessage);
      } else if (validation.hasLimitOverflow) {
        showInfoSnack(
          context: context,
          message:
              'Only ${ChatMediaStorageService.maxAttachmentCount} media items can be attached.',
        );
      }
    }

    return savedFiles;
  }

  /// Final send-time guard ensuring attached media does not exceed 150 MB.
  static bool validateTotalSizeBeforeSend({
    required BuildContext context,
    required Iterable<File> files,
  }) {
    final totalBytes = ChatMediaStorageService.totalFileBytes(files);
    if (totalBytes > ChatMediaStorageService.maxAttachmentTotalBytes) {
      showErrorSnack(
        context: context,
        errorMessage:
            'Media attachments must total ${ChatMediaStorageService.maxAttachmentTotalMb} MB or less.',
      );
      return false;
    }
    return true;
  }
}
