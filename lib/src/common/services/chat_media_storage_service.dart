import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

enum ChatMediaType { image, video, voiceNote }

class MediaSelectionCandidate {
  final String path;
  final String? mimeType;
  final int sizeBytes;

  const MediaSelectionCandidate({
    required this.path,
    required this.sizeBytes,
    this.mimeType,
  });
}

class AcceptedMediaCandidate {
  final MediaSelectionCandidate candidate;
  final ChatMediaType type;

  const AcceptedMediaCandidate({
    required this.candidate,
    required this.type,
  });
}

class MediaSelectionValidationResult {
  final List<AcceptedMediaCandidate> accepted;
  final int unsupportedTypeCount;
  final int oversizedCount;
  final int skippedOverLimitCount;
  final int? firstOversizedBytes;

  const MediaSelectionValidationResult({
    required this.accepted,
    this.unsupportedTypeCount = 0,
    this.oversizedCount = 0,
    this.skippedOverLimitCount = 0,
    this.firstOversizedBytes,
  });

  bool get hasErrors => unsupportedTypeCount > 0 || oversizedCount > 0;
  bool get hasLimitOverflow => skippedOverLimitCount > 0;
}

class ChatMediaStorageService {
  ChatMediaStorageService._();
  static final ChatMediaStorageService instance = ChatMediaStorageService._();

  static const String appFolderName = 'Filter Housing';
  static const int maxAttachmentCount = 5;
  static const int maxAttachmentTotalMb = 150;
  static const int maxAttachmentTotalBytes = maxAttachmentTotalMb * 1024 * 1024;

  static const Set<String> _imageExtensions = {
    '.bmp',
    '.gif',
    '.heic',
    '.heif',
    '.jpeg',
    '.jpg',
    '.png',
    '.tif',
    '.tiff',
    '.webp',
  };

  static const Set<String> _videoExtensions = {
    '.3g2',
    '.3gp',
    '.avi',
    '.m4v',
    '.mkv',
    '.mov',
    '.mp4',
    '.mpeg',
    '.mpg',
    '.ogv',
    '.webm',
  };

  Directory? _cachedBaseDir;

  /// Returns the base directory for media storage.
  /// Uses app-specific external storage on Android (no permissions needed)
  /// and app documents on iOS, ensuring zero runtime permission requirements.
  Future<Directory> getBaseDirectory() async {
    if (_cachedBaseDir != null && _cachedBaseDir!.existsSync()) {
      return _cachedBaseDir!;
    }

    Directory? baseDir;
    if (Platform.isAndroid) {
      try {
        final extDir = await getExternalStorageDirectory();
        if (extDir != null) {
          final targetDir = Directory(p.join(extDir.path, appFolderName));
          if (!targetDir.existsSync()) {
            targetDir.createSync(recursive: true);
          }
          baseDir = targetDir;
        }
      } catch (e) {
        debugPrint('External storage fallback to docs: $e');
      }
    }

    if (baseDir == null) {
      final appDocDir = await getApplicationDocumentsDirectory();
      baseDir = Directory(p.join(appDocDir.path, appFolderName));
      if (!baseDir.existsSync()) {
        baseDir.createSync(recursive: true);
      }
    }

    _cachedBaseDir = baseDir;
    return baseDir;
  }

  /// Returns the directory for the specific media type.
  /// If [isSent] is true, returns the 'Sent' subdirectory for outgoing media.
  Future<Directory> getFolder(ChatMediaType type, {bool isSent = false}) async {
    final base = await getBaseDirectory();
    final String subFolder;
    switch (type) {
      case ChatMediaType.image:
        subFolder = '$appFolderName Images';
        break;
      case ChatMediaType.video:
        subFolder = '$appFolderName Videos';
        break;
      case ChatMediaType.voiceNote:
        subFolder = '$appFolderName Voice Notes';
        break;
    }

    final targetPath = isSent
        ? p.join(base.path, subFolder, 'Sent')
        : p.join(base.path, subFolder);
    final dir = Directory(targetPath);
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir;
  }

  /// Copies a local file (e.g. from camera/gallery/recorder cache) to the structured app folder.
  /// If [isSent] is true, stores it inside the 'Sent' folder (WhatsApp style).
  Future<File> saveMedia(
    File sourceFile,
    ChatMediaType type, {
    String? customFileName,
    bool isSent = false,
  }) async {
    final folder = await getFolder(type, isSent: isSent);
    final srcExt = p.extension(sourceFile.path);
    final ext = srcExt.isNotEmpty
        ? srcExt
        : (type == ChatMediaType.video
            ? '.mp4'
            : (type == ChatMediaType.voiceNote ? '.m4a' : '.jpg'));
    final String filename;
    if (customFileName != null && customFileName.isNotEmpty) {
      filename =
          customFileName.endsWith(ext) ? customFileName : '$customFileName$ext';
    } else {
      final prefix = type == ChatMediaType.image
          ? 'IMG'
          : (type == ChatMediaType.video ? 'VID' : 'PTT');
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      filename = '${prefix}_$timestamp$ext';
    }

    final targetPath = p.join(folder.path, filename);
    if (p.normalize(sourceFile.absolute.path) == p.normalize(targetPath)) {
      return sourceFile;
    }
    final existingFile = File(targetPath);
    if (existingFile.existsSync() && existingFile.lengthSync() > 0) {
      return existingFile;
    }
    return sourceFile.copy(targetPath);
  }

  /// Verifies if a file exists locally at [localPath].
  bool isLocalFileAvailable(String? localPath) {
    if (localPath == null || localPath.trim().isEmpty) return false;
    try {
      final file = File(localPath);
      return file.existsSync() && file.lengthSync() > 0;
    } catch (_) {
      return false;
    }
  }

  static List<String> orderedMediaUrls({
    Iterable<String> imageUrls = const [],
    String? imageUrl,
    Iterable<String> videoUrls = const [],
  }) {
    return <String>{
      ...imageUrls.where((url) => url.isNotEmpty),
      if (imageUrl?.isNotEmpty == true) imageUrl!,
      ...videoUrls.where((url) => url.isNotEmpty),
    }.toList();
  }

  /// Synchronously checks if a media file exists for [type] and [filename]
  /// inspecting both the Sent and Received directories if baseDir is resolved.
  File? getLocalMediaFileSync(ChatMediaType type, String filename) {
    if (_cachedBaseDir == null || !_cachedBaseDir!.existsSync()) return null;
    try {
      final String subFolder;
      switch (type) {
        case ChatMediaType.image:
          subFolder = '$appFolderName Images';
          break;
        case ChatMediaType.video:
          subFolder = '$appFolderName Videos';
          break;
        case ChatMediaType.voiceNote:
          subFolder = '$appFolderName Voice Notes';
          break;
      }
      // Check Sent first
      final sentFile =
          File(p.join(_cachedBaseDir!.path, subFolder, 'Sent', filename));
      if (sentFile.existsSync() && sentFile.lengthSync() > 0) {
        return sentFile;
      }
      // Check regular Received folder
      final file = File(p.join(_cachedBaseDir!.path, subFolder, filename));
      if (file.existsSync() && file.lengthSync() > 0) {
        return file;
      }
    } catch (_) {}
    return null;
  }

  /// Asynchronously checks if a media file exists for [type] and [filename]
  /// in either the Sent or Received directories.
  Future<File?> getLocalMediaFile(ChatMediaType type, String filename) async {
    try {
      final sentFolder = await getFolder(type, isSent: true);
      final sentFile = File(p.join(sentFolder.path, filename));
      if (sentFile.existsSync() && sentFile.lengthSync() > 0) {
        return sentFile;
      }
      final folder = await getFolder(type, isSent: false);
      final file = File(p.join(folder.path, filename));
      if (file.existsSync() && file.lengthSync() > 0) {
        return file;
      }
    } catch (_) {}
    return null;
  }

  Future<File?> findExistingAttachment({
    required String url,
    required ChatMediaType type,
    String? localPath,
    String messageId = '',
    int index = 0,
  }) async {
    await getBaseDirectory();
    if (isLocalFileAvailable(localPath)) return File(localPath!);
    if (!url.startsWith('http') && isLocalFileAvailable(url)) {
      return File(url);
    }

    if (messageId.isNotEmpty) {
      final file = findExistingMediaForMessage(
        messageId: messageId,
        type: type,
        index: index,
        extension: getExtension(url),
      );
      if (file != null) return file;
    }

    final uri = Uri.tryParse(url);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      return getLocalMediaFile(
        type,
        Uri.decodeComponent(uri.pathSegments.last),
      );
    }
    return null;
  }

  Future<File?> ensureAttachmentDownloaded({
    required String url,
    required ChatMediaType type,
    String? localPath,
    String messageId = '',
    int index = 0,
    void Function(double progress, int downloadedBytes, int totalBytes)?
        onProgress,
    bool Function()? shouldCancel,
  }) async {
    final existing = await findExistingAttachment(
      url: url,
      type: type,
      localPath: localPath,
      messageId: messageId,
      index: index,
    );
    if (existing != null || url.isEmpty) return existing;
    if (!url.startsWith('http://') && !url.startsWith('https://')) return null;

    final uri = Uri.tryParse(url);
    final filename = messageId.isNotEmpty
        ? '${type == ChatMediaType.video ? 'VID' : 'IMG'}_${messageId}_'
            '$index${getExtension(url)}'
        : (uri != null && uri.pathSegments.isNotEmpty
            ? Uri.decodeComponent(uri.pathSegments.last)
            : 'attachment${getExtension(url)}');
    return downloadMedia(
      remoteUrl: url,
      type: type,
      filename: filename,
      onProgress: onProgress,
      shouldCancel: shouldCancel,
    );
  }

  /// Checks if a media file exists on disk for a given message, inspecting
  /// both Sent/ and main (received) directories.
  File? findExistingMediaForMessage({
    required String messageId,
    required ChatMediaType type,
    int index = 0,
    String? extension,
  }) {
    if (_cachedBaseDir == null || !_cachedBaseDir!.existsSync()) return null;
    try {
      final String subFolder;
      final String prefix;
      final String defExt;
      switch (type) {
        case ChatMediaType.image:
          subFolder = '$appFolderName Images';
          prefix = 'IMG';
          defExt = '.jpg';
          break;
        case ChatMediaType.video:
          subFolder = '$appFolderName Videos';
          prefix = 'VID';
          defExt = '.mp4';
          break;
        case ChatMediaType.voiceNote:
          subFolder = '$appFolderName Voice Notes';
          prefix = 'PTT';
          defExt = '.m4a';
          break;
      }
      final ext = extension ?? defExt;
      final candidates = [
        '${prefix}_${messageId}_$index$ext',
        '${prefix}_$messageId$ext',
        if (type == ChatMediaType.voiceNote) '${prefix}_$messageId.aac',
      ];

      for (final fn in candidates) {
        // 1. Check Sent
        final sentFile =
            File(p.join(_cachedBaseDir!.path, subFolder, 'Sent', fn));
        if (sentFile.existsSync() && sentFile.lengthSync() > 0) return sentFile;

        // 2. Check Received
        final recFile = File(p.join(_cachedBaseDir!.path, subFolder, fn));
        if (recFile.existsSync() && recFile.lengthSync() > 0) return recFile;
      }
    } catch (_) {}
    return null;
  }

  Future<List<String>> findExistingLocalMediaPathsForMessage({
    required String messageId,
    Iterable<String> imageUrls = const [],
    Iterable<String> videoUrls = const [],
    String? voiceNoteUrl,
  }) async {
    await getBaseDirectory();
    final paths = <String>{};
    void addExisting({
      required String url,
      required ChatMediaType type,
      required int index,
    }) {
      final file = findExistingMediaForMessage(
        messageId: messageId,
        type: type,
        index: index,
        extension: getExtension(url),
      );
      if (file != null) paths.add(file.path);
    }

    var index = 0;
    for (final url in imageUrls) {
      addExisting(url: url, type: ChatMediaType.image, index: index++);
    }
    index = 0;
    for (final url in videoUrls) {
      addExisting(url: url, type: ChatMediaType.video, index: index++);
    }
    if (voiceNoteUrl?.isNotEmpty == true) {
      addExisting(
        url: voiceNoteUrl!,
        type: ChatMediaType.voiceNote,
        index: 0,
      );
    }
    return paths.toList();
  }

  /// Downloads a remote media file with chunked progress reporting.
  Future<File?> downloadMedia({
    required String remoteUrl,
    required ChatMediaType type,
    required String filename,
    void Function(double progress, int downloadedBytes, int totalBytes)?
        onProgress,
    bool Function()? shouldCancel,
  }) async {
    http.Client? client;
    IOSink? sink;
    try {
      final folder = await getFolder(type);
      final targetFile = File(p.join(folder.path, filename));
      final tempFile = File(p.join(folder.path, '$filename.tmp'));

      if (targetFile.existsSync() && targetFile.lengthSync() > 0) {
        return targetFile;
      }

      var downloadedBytes = tempFile.existsSync() ? await tempFile.length() : 0;
      client = http.Client();
      final request = http.Request('GET', Uri.parse(remoteUrl));
      if (downloadedBytes > 0) {
        request.headers[HttpHeaders.rangeHeader] = 'bytes=$downloadedBytes-';
      }
      final response =
          await client.send(request).timeout(const Duration(seconds: 30));

      if (response.statusCode == HttpStatus.requestedRangeNotSatisfiable &&
          downloadedBytes > 0) {
        await response.stream.drain<void>();
        await tempFile.delete();
        client.close();
        client = null;
        return downloadMedia(
          remoteUrl: remoteUrl,
          type: type,
          filename: filename,
          onProgress: onProgress,
          shouldCancel: shouldCancel,
        );
      }

      if (response.statusCode != HttpStatus.ok &&
          response.statusCode != HttpStatus.partialContent) {
        throw HttpException(
          'Media download returned HTTP ${response.statusCode}',
          uri: Uri.parse(remoteUrl),
        );
      }

      final append = downloadedBytes > 0 &&
          response.statusCode == HttpStatus.partialContent;
      if (!append) downloadedBytes = 0;
      final rangeTotal = RegExp(r'/(\d+)$')
          .firstMatch(response.headers[HttpHeaders.contentRangeHeader] ?? '')
          ?.group(1);
      final totalBytes = int.tryParse(rangeTotal ?? '') ??
          (response.contentLength ?? 0) + downloadedBytes;
      sink = tempFile.openWrite(
        mode: append ? FileMode.append : FileMode.write,
      );

      await for (final chunk
          in response.stream.timeout(const Duration(seconds: 30))) {
        if (shouldCancel?.call() == true) break;
        sink.add(chunk);
        downloadedBytes += chunk.length;
        if (totalBytes > 0 && onProgress != null) {
          onProgress(
            (downloadedBytes / totalBytes).clamp(0.0, 1.0),
            downloadedBytes,
            totalBytes,
          );
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;

      if (shouldCancel?.call() == true ||
          !tempFile.existsSync() ||
          (totalBytes > 0 && await tempFile.length() != totalBytes)) {
        return null;
      }

      if (targetFile.existsSync()) await targetFile.delete();
      await tempFile.rename(targetFile.path);
      return targetFile;
    } catch (e) {
      debugPrint('Error downloading media: $e');
      return null;
    } finally {
      if (sink != null) await sink.close();
      client?.close();
    }
  }

  /// Deletes a local media file.
  Future<void> deleteMedia(String? localPath) async {
    if (localPath == null || localPath.isEmpty) return;
    try {
      final file = File(localPath);
      if (file.existsSync()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Error deleting local media: $e');
    }
  }

  static List<String> complaintMessageStoragePaths({
    required String complaintId,
    required String messageId,
    required Iterable<String> localPaths,
    required bool isVoiceNote,
  }) {
    final storagePaths = <String>{};
    var index = 0;
    for (final localPath in localPaths) {
      if (localPath.startsWith('http') || localPath.startsWith('gs://')) {
        continue;
      }
      if (isVoiceNote) {
        storagePaths.add('complaints/$complaintId/voice_$messageId.m4a');
      } else {
        final isVideo = isVideoPath(localPath);
        storagePaths.add(
          'complaints/$complaintId/${isVideo ? 'video' : 'image'}_'
          '${messageId}_$index${getExtension(localPath)}',
        );
        index++;
      }
    }
    return storagePaths.toList();
  }

  /// Formats byte sizes into human-readable strings (e.g. 1.4 MB).
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB'];
    var i = 0;
    double size = bytes.toDouble();
    while (size >= 1024 && i < suffixes.length - 1) {
      size /= 1024;
      i++;
    }
    return '${size.toStringAsFixed(1)} ${suffixes[i]}';
  }

  /// Extracts file extension from URL or path.
  static String getExtension(String pathOrUrl) {
    try {
      final uri = Uri.parse(pathOrUrl);
      return p.extension(uri.path);
    } catch (_) {
      return p.extension(pathOrUrl);
    }
  }

  /// Determines if a file extension or mime represents an image.
  static bool isImagePath(String pathOrUrl) {
    if (pathOrUrl.isEmpty) return false;
    final ext = getExtension(pathOrUrl).toLowerCase();
    return _imageExtensions.contains(ext) ||
        pathOrUrl.toLowerCase().contains('image/');
  }

  /// Determines if a file extension or mime represents a video.
  static bool isVideoPath(String pathOrUrl) {
    if (pathOrUrl.isEmpty) return false;
    final ext = getExtension(pathOrUrl).toLowerCase();
    return _videoExtensions.contains(ext) ||
        pathOrUrl.toLowerCase().contains('video/');
  }

  /// Resolves [path] (and optional [mimeType]) to an allowed gallery media type
  /// (photo or video), returning null for audio, PDFs, or unknown file types.
  static ChatMediaType? resolveAllowedGalleryMediaType(
    String path, {
    String? mimeType,
  }) {
    final normalizedMime = mimeType?.trim().toLowerCase() ?? '';
    if (normalizedMime.isNotEmpty &&
        !normalizedMime.startsWith('image/') &&
        !normalizedMime.startsWith('video/')) {
      return null;
    }

    final ext = getExtension(path).toLowerCase();
    if (ext.isNotEmpty) {
      if (_videoExtensions.contains(ext)) return ChatMediaType.video;
      if (_imageExtensions.contains(ext)) return ChatMediaType.image;
      return null;
    }

    if (normalizedMime.startsWith('video/')) return ChatMediaType.video;
    if (normalizedMime.startsWith('image/')) return ChatMediaType.image;
    return null;
  }

  /// Computes total byte size across existing attachment files safely.
  static int totalFileBytes(Iterable<File> files) {
    var total = 0;
    for (final file in files) {
      try {
        if (file.existsSync()) {
          total += file.lengthSync();
        }
      } catch (_) {}
    }
    return total;
  }

  /// Validates picked media against allowed types (photo/video), the 150 MB
  /// total message cap, and the 5-item selection limit.
  static MediaSelectionValidationResult validateMediaCandidates({
    required List<MediaSelectionCandidate> candidates,
    required int existingCount,
    required int existingTotalBytes,
    int maxCount = maxAttachmentCount,
    int maxTotalBytes = maxAttachmentTotalBytes,
  }) {
    final accepted = <AcceptedMediaCandidate>[];
    var runningTotalBytes = existingTotalBytes;
    var unsupportedTypeCount = 0;
    var oversizedCount = 0;
    var skippedOverLimitCount = 0;
    int? firstOversizedBytes;

    for (final candidate in candidates) {
      final mediaType = resolveAllowedGalleryMediaType(
        candidate.path,
        mimeType: candidate.mimeType,
      );
      if (mediaType == null) {
        unsupportedTypeCount++;
        continue;
      }

      final safeBytes = candidate.sizeBytes < 0 ? 0 : candidate.sizeBytes;
      if (runningTotalBytes + safeBytes > maxTotalBytes) {
        oversizedCount++;
        firstOversizedBytes ??= safeBytes;
        continue;
      }

      if (existingCount + accepted.length >= maxCount) {
        skippedOverLimitCount++;
        continue;
      }

      accepted.add(AcceptedMediaCandidate(candidate: candidate, type: mediaType));
      runningTotalBytes += safeBytes;
    }

    return MediaSelectionValidationResult(
      accepted: accepted,
      unsupportedTypeCount: unsupportedTypeCount,
      oversizedCount: oversizedCount,
      skippedOverLimitCount: skippedOverLimitCount,
      firstOversizedBytes: firstOversizedBytes,
    );
  }

  /// Builds a clear user-facing error message for rejected media selections.
  static String? buildValidationErrorMessage(
    MediaSelectionValidationResult result,
  ) {
    if (!result.hasErrors) return null;

    if (result.unsupportedTypeCount > 0 && result.oversizedCount > 0) {
      return 'Some files couldn\'t be attached: '
          '${result.unsupportedTypeCount} unsupported file type(s) '
          '(only photos and videos are allowed) and '
          '${result.oversizedCount} file(s) over the $maxAttachmentTotalMb MB limit.';
    }

    if (result.unsupportedTypeCount > 0) {
      if (result.unsupportedTypeCount == 1 && result.accepted.isEmpty) {
        return 'This file type isn\'t allowed. Only photos and videos can be sent.';
      }
      if (result.unsupportedTypeCount == 1) {
        return '1 file wasn\'t added because only photos and videos are allowed.';
      }
      return '${result.unsupportedTypeCount} files weren\'t added because '
          'only photos and videos are allowed.';
    }

    final firstBytes = result.firstOversizedBytes;
    if (result.oversizedCount == 1 &&
        firstBytes != null &&
        firstBytes > maxAttachmentTotalBytes) {
      return 'File is too large (${formatBytes(firstBytes)}). '
          'Attachments must be $maxAttachmentTotalMb MB or less.';
    }
    if (result.oversizedCount == 1) {
      return '1 file wasn\'t added because total attachments cannot exceed '
          '$maxAttachmentTotalMb MB.';
    }
    return '${result.oversizedCount} files weren\'t added because total '
        'attachments must be $maxAttachmentTotalMb MB or less.';
  }

  /// Generates a JPEG thumbnail from a local video file.
  ///
  /// Returns a [File] pointing to the generated thumbnail, or null on failure.
  /// Call this on the sender's side before uploading the video, then upload
  /// the thumbnail first and store its URL as [thumbUrl] in the message.
  static Future<File?> generateVideoThumbnail(
    String localVideoPath, {
    int maxWidth = 400,
    int quality = 70,
    int timeMs = 500,
  }) async {
    try {
      final dir = await getTemporaryDirectory();
      final thumbPath = await VideoThumbnail.thumbnailFile(
        video: localVideoPath,
        thumbnailPath: dir.path,
        imageFormat: ImageFormat.JPEG,
        maxWidth: maxWidth,
        quality: quality,
        timeMs: timeMs,
      );
      if (thumbPath == null) return null;
      final file = File(thumbPath);
      return file.existsSync() ? file : null;
    } catch (e) {
      debugPrint('generateVideoThumbnail error: $e');
      return null;
    }
  }
}
