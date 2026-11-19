import 'package:filter_housing_management_app/src/common/widgets/status_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sizer/sizer.dart';

void main() {
  testWidgets('renders as a label and supports an optional tap', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      Sizer(
        builder: (context, orientation, deviceType) => MaterialApp(
          home: Scaffold(
            body: StatusChip(
              label: 'Overdue',
              color: Colors.red,
              onTap: () => tapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Overdue'), findsOneWidget);
    await tester.tap(find.text('Overdue'));
    expect(tapped, isTrue);
  });
}
