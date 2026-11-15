import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sizer/sizer.dart';

void main() {
  testWidgets('text label supports color, truncation, and a trailing icon',
      (tester) async {
    await tester.pumpWidget(
      Sizer(
        builder: (context, orientation, deviceType) => MaterialApp(
          home: Center(
            child: AppButton.text(
              text: 'Next',
              textColor: Colors.teal,
              icon: const Icon(Icons.chevron_right),
              iconAtEnd: true,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              width: 200,
              onPressed: () {},
            ),
          ),
        ),
      ),
    );

    final label = tester.widget<Text>(find.text('Next'));
    expect(label.style?.color, Colors.teal);
    expect(label.maxLines, 1);
    expect(label.overflow, TextOverflow.ellipsis);

    final row = tester.widget<Row>(
      find.byType(Row),
    );
    expect(row.children.first, isA<Text>());
    expect(row.children.last, isA<Icon>());
  });
}
