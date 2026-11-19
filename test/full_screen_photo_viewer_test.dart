import 'package:cached_network_image/cached_network_image.dart';
import 'package:filter_housing_management_app/src/common/widgets/full_screen_photo_viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sizer/sizer.dart';

void main() {
  testWidgets('remote gallery items download only after explicit action',
      (tester) async {
    final resolvedIndices = <int>[];
    final loadedIndices = <int>[];

    await tester.pumpWidget(
      Sizer(
        builder: (context, orientation, deviceType) => MaterialApp(
          home: FullScreenPhotoViewer(
            imageUrls: const [
              'https://example.test/first.jpg',
              'https://example.test/second.jpg',
            ],
            localFilesOnly: true,
            description: '',
            timestamp: DateTime(2025),
            resolveLocalFile: (index) async {
              resolvedIndices.add(index);
              return null;
            },
            loadLocalFile: (index, onProgress, onWaiting) async {
              loadedIndices.add(index);
              return null;
            },
          ),
        ),
      ),
    );
    await tester.pump();

    expect(resolvedIndices, [0]);
    expect(loadedIndices, isEmpty);
    expect(find.byType(CachedNetworkImage), findsNothing);
    expect(find.text('This file is not downloaded'), findsOneWidget);

    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    expect(loadedIndices, [0]);

    await tester.drag(find.byType(PageView), const Offset(-1000, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(resolvedIndices, [0, 1]);
    expect(loadedIndices, [0]);

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  });
}
