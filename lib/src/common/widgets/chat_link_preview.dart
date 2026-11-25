import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

String? extractFirstChatLink(String text) {
  final match =
      RegExp(r'''(?:https?://|www\.)[^\s<>"']+''', caseSensitive: false)
          .firstMatch(text);
  if (match == null) return null;

  var value = match.group(0)!;
  while (value.isNotEmpty && '.,!?;:)]}'.contains(value[value.length - 1])) {
    value = value.substring(0, value.length - 1);
  }
  if (value.toLowerCase().startsWith('www.')) value = 'https://$value';

  final uri = Uri.tryParse(value);
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty) {
    return null;
  }
  return uri.toString();
}

class ChatLinkPreviewData {
  final String title;
  final String? description;
  final String? imageUrl;

  const ChatLinkPreviewData({
    required this.title,
    this.description,
    this.imageUrl,
  });

  ChatLinkPreviewData copyWith({String? imageUrl}) => ChatLinkPreviewData(
        title: title,
        description: description,
        imageUrl: imageUrl,
      );

  static ChatLinkPreviewData? parseHtml(String html, Uri pageUri) {
    final metadata = <String, String>{};
    for (final tag
        in RegExp(r'<meta\b[^>]*>', caseSensitive: false).allMatches(html)) {
      final attributes = _parseAttributes(tag.group(0)!);
      final key =
          (attributes['property'] ?? attributes['name'] ?? '').toLowerCase();
      final content = _decodeHtml(attributes['content'] ?? '').trim();
      if (content.isNotEmpty) metadata[key] = content;
    }

    final titleTag = RegExp(
      r'<title\b[^>]*>(.*?)</title>',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(html);
    final title = metadata['og:title'] ??
        metadata['twitter:title'] ??
        (titleTag == null ? '' : _decodeHtml(titleTag.group(1)!).trim());
    final description =
        metadata['og:description'] ?? metadata['description'] ?? '';
    final rawImage = metadata['og:image'] ?? metadata['twitter:image'];

    if (title.isEmpty && description.isEmpty && rawImage == null) return null;

    String? imageUrl;
    if (rawImage != null) {
      try {
        imageUrl = pageUri.resolve(rawImage).toString();
      } on FormatException {
        imageUrl = null;
      }
    }

    return ChatLinkPreviewData(
      title: title.isEmpty ? pageUri.host : title,
      description: description.isEmpty ? null : description,
      imageUrl: imageUrl,
    );
  }

  static Map<String, String> _parseAttributes(String tag) {
    final attributes = <String, String>{};
    final pattern = RegExp(
      r'''([a-zA-Z_:][\w:.-]*)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))''',
    );
    for (final match in pattern.allMatches(tag)) {
      attributes[match.group(1)!.toLowerCase()] = _decodeHtml(
        match.group(2) ?? match.group(3) ?? match.group(4) ?? '',
      );
    }
    return attributes;
  }

  static String _decodeHtml(String value) {
    return value
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ');
  }
}

class ChatLinkPreview extends StatefulWidget {
  final String text;
  final Duration debounce;
  final EdgeInsetsGeometry padding;

  const ChatLinkPreview({
    super.key,
    required this.text,
    this.debounce = Duration.zero,
    this.padding = EdgeInsets.zero,
  });

  @override
  State<ChatLinkPreview> createState() => _ChatLinkPreviewState();
}

class _ChatLinkPreviewState extends State<ChatLinkPreview> {
  static final Map<String, Future<ChatLinkPreviewData?>> _previewCache = {};

  Timer? _timer;
  String? _pendingUrl;
  String? _url;
  Future<ChatLinkPreviewData?>? _preview;

  @override
  void initState() {
    super.initState();
    _schedulePreview(widget.text);
  }

  @override
  void didUpdateWidget(covariant ChatLinkPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _schedulePreview(widget.text);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _schedulePreview(String text) {
    final link = extractFirstChatLink(text);
    if (link == _pendingUrl) return;
    _timer?.cancel();
    _pendingUrl = link;
    if (link == null) {
      setState(() {
        _url = null;
        _preview = null;
      });
      return;
    }

    setState(() {
      _url = null;
      _preview = null;
    });
    _timer = Timer(widget.debounce, () {
      if (!mounted || _pendingUrl != link) return;
      setState(() {
        _url = link;
        _preview = _cachedPreview(link);
      });
    });
  }

  Future<ChatLinkPreviewData?> _cachedPreview(String link) {
    final cached = _previewCache[link];
    if (cached != null) return cached;
    if (_previewCache.length >= 100) {
      _previewCache.remove(_previewCache.keys.first);
    }
    final future = _fetchPreview(link);
    _previewCache[link] = future;
    future.then((preview) {
      if (preview == null) _previewCache.remove(link);
    });
    return future;
  }

  Future<ChatLinkPreviewData?> _fetchPreview(String link) async {
    final startUri = Uri.parse(link);
    final client = http.Client();
    try {
      var uri = startUri;
      for (var redirects = 0; redirects <= 3; redirects++) {
        if (!await _isPublicWebUri(uri)) return null;

        final request = http.Request('GET', uri)
          ..followRedirects = false
          ..headers.addAll(const {
            'Accept': 'text/html,application/xhtml+xml',
            'User-Agent': 'FilterChatLinkPreview/1.0',
          });
        final response =
            await client.send(request).timeout(const Duration(seconds: 6));

        if (response.statusCode >= 300 && response.statusCode < 400) {
          final location = response.headers['location'];
          await response.stream.listen(null).cancel();
          if (location == null || redirects == 3) return null;
          uri = uri.resolve(location);
          continue;
        }

        final contentType =
            response.headers['content-type']?.toLowerCase() ?? '';
        if (response.statusCode != HttpStatus.ok ||
            (!contentType.contains('text/html') &&
                !contentType.contains('application/xhtml+xml'))) {
          await response.stream.listen(null).cancel();
          return null;
        }

        const maxHtmlBytes = 512 * 1024;
        final bytes = <int>[];
        await for (final chunk
            in response.stream.timeout(const Duration(seconds: 6))) {
          final remaining = maxHtmlBytes - bytes.length;
          if (remaining <= 0) break;
          bytes.addAll(chunk.take(remaining));
          if (chunk.length >= remaining) break;
        }

        final html = utf8.decode(bytes, allowMalformed: true);
        final preview = ChatLinkPreviewData.parseHtml(html, uri);
        if (preview?.imageUrl == null) return preview;

        final imageUri = Uri.tryParse(preview!.imageUrl!);
        if (imageUri == null || !await _isPublicWebUri(imageUri)) {
          return preview.copyWith(imageUrl: null);
        }
        return preview;
      }
    } catch (error) {
      debugPrint('Could not load chat link preview for $link: $error');
    } finally {
      client.close();
    }
    return null;
  }

  Future<bool> _isPublicWebUri(Uri uri) async {
    if ((uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return false;
    }

    final host = uri.host.toLowerCase();
    if (host == 'localhost' ||
        host.endsWith('.localhost') ||
        host.endsWith('.local') ||
        host.endsWith('.internal')) {
      return false;
    }

    try {
      final addresses = await InternetAddress.lookup(host)
          .timeout(const Duration(seconds: 3));
      return addresses.isNotEmpty && addresses.every(_isPublicAddress);
    } catch (error) {
      debugPrint('Could not validate chat preview host $host: $error');
      return false;
    }
  }

  bool _isPublicAddress(InternetAddress address) {
    final bytes = address.rawAddress;
    if (address.type == InternetAddressType.IPv4) {
      final a = bytes[0];
      final b = bytes[1];
      return a != 0 &&
          a != 10 &&
          a != 127 &&
          a < 224 &&
          !(a == 169 && b == 254) &&
          !(a == 172 && b >= 16 && b <= 31) &&
          !(a == 192 && b == 168) &&
          !(a == 100 && b >= 64 && b <= 127) &&
          !(a == 198 && (b == 18 || b == 19));
    }

    final normalized = address.address.toLowerCase();
    if (normalized == '::' ||
        normalized == '::1' ||
        normalized.startsWith('fe80:') ||
        normalized.startsWith('fc') ||
        normalized.startsWith('fd') ||
        normalized.startsWith('ff')) {
      return false;
    }
    if (normalized.startsWith('::ffff:')) {
      final ipv4 = InternetAddress.tryParse(normalized.substring(7));
      return ipv4 != null && _isPublicAddress(ipv4);
    }
    return true;
  }

  Future<void> _openLink() async {
    final link = _url;
    if (link == null) return;
    try {
      final uri = Uri.parse(link);
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        debugPrint('Could not open chat link $link');
      }
    } catch (error) {
      debugPrint('Could not open chat link $link: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final link = _url;
    if (link == null) return const SizedBox.shrink();
    final uri = Uri.parse(link);

    return Padding(
      padding: widget.padding,
      child: FutureBuilder<ChatLinkPreviewData?>(
      future: _preview,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final title = data?.title.isNotEmpty == true ? data!.title : uri.host;
        final description = data?.description;

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _openLink,
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (data?.imageUrl != null)
                    SizedBox(
                      height: 112,
                      width: double.infinity,
                      child: CachedNetworkImage(
                        imageUrl: data!.imageUrl!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) =>
                            Container(color: const Color(0xFFE9EDF2)),
                        errorWidget: (context, url, error) =>
                            Container(color: const Color(0xFFE9EDF2)),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleRegular.copyWith(
                            color: const Color(0xFF1F2937),
                            fontSize: 13,
                          ),
                        ),
                        if (description != null &&
                            description.trim().isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.subtitleRegular.copyWith(
                              color: const Color(0xFF6B7280),
                              fontSize: 11,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          uri.host,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.subtitleRegular.copyWith(
                            color: AppColors.primary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
    );
  }
}
