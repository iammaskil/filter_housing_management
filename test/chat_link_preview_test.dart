import 'package:flutter_test/flutter_test.dart';
import 'package:filter_housing_management_app/src/common/widgets/chat_link_preview.dart';

void main() {
  test('extracts and normalizes a first link from message text', () {
    expect(
      extractFirstChatLink('View www.example.com/help.'),
      'https://www.example.com/help',
    );
  });

  test('parses Open Graph metadata and resolves relative images', () {
    final preview = ChatLinkPreviewData.parseHtml(
      '<meta content="A &amp; B" property="og:title">'
      '<meta name="description" content="Details">'
      '<meta property="og:image" content="/cover.jpg">',
      Uri.parse('https://example.com/path/page'),
    );

    expect(preview?.title, 'A & B');
    expect(preview?.description, 'Details');
    expect(preview?.imageUrl, 'https://example.com/cover.jpg');
  });
}
