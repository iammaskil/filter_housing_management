import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class RichChatText extends StatelessWidget {
  final String text;
  final TextStyle defaultStyle;
  final Color linkColor;
  final bool isDeleted;
  final TextHeightBehavior? textHeightBehavior;

  const RichChatText({
    super.key,
    required this.text,
    required this.defaultStyle,
    this.linkColor = const Color(0xFF38BDF8), // Distinct light cyan/blue
    this.isDeleted = false,
    this.textHeightBehavior,
  });

  static final RegExp _urlRegex = RegExp(
    r'((?:https?:\/\/|www\.)[^\s]+)',
    caseSensitive: false,
  );

  @override
  Widget build(BuildContext context) {
    final matches = _urlRegex.allMatches(text);
    if (matches.isEmpty) {
      return Text(
        text,
        style: defaultStyle,
        textHeightBehavior: textHeightBehavior,
      );
    }

    final List<InlineSpan> spans = [];
    int lastMatchEnd = 0;

    for (final match in matches) {
      if (match.start > lastMatchEnd) {
        spans.add(TextSpan(
          text: text.substring(lastMatchEnd, match.start),
          style: defaultStyle,
        ));
      }

      final rawUrl = match.group(0)!;
      var url = rawUrl;
      while (url.isNotEmpty && '.,!?;:)]}'.contains(url[url.length - 1])) {
        url = url.substring(0, url.length - 1);
      }
      final trailingText = rawUrl.substring(url.length);
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: GestureDetector(
            onTap: () async {
              try {
                final launchUrlText =
                    url.toLowerCase().startsWith('www.') ? 'https://$url' : url;
                final uri = Uri.parse(launchUrlText);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              } catch (e) {
                debugPrint('Could not launch URL $url: $e');
              }
            },
            child: Text(
              url,
              style: defaultStyle.copyWith(
                color: linkColor,
                decoration: TextDecoration.underline,
                decorationColor: linkColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
      if (trailingText.isNotEmpty) {
        spans.add(TextSpan(text: trailingText, style: defaultStyle));
      }

      lastMatchEnd = match.end;
    }

    if (lastMatchEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastMatchEnd),
        style: defaultStyle,
      ));
    }

    return RichText(
      text: TextSpan(children: spans),
      textHeightBehavior: textHeightBehavior,
    );
  }
}
