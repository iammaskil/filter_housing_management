import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sizer/sizer.dart';

void main() {
  Widget appWith(Widget child) => Sizer(
        builder: (context, orientation, deviceType) => MaterialApp(
          home: Center(child: child),
        ),
      );

  testWidgets('text variant retains TextButton styling and fills bounded width',
      (tester) async {
    var pressed = false;
    await tester.pumpWidget(
      appWith(
        SizedBox(
          width: 320,
          child: AppButton.text(
            text: 'Cancel',
            onPressed: () => pressed = true,
          ),
        ),
      ),
    );

    expect(find.byType(TextButton), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
    final appButtons = find.byWidgetPredicate((widget) => widget is AppButton);
    expect(tester.getSize(appButtons).width, 320);

    await tester.tap(find.text('Cancel'));
    expect(pressed, isTrue);
  });

  testWidgets('text variant shrink-wraps and respects right alignment',
      (tester) async {
    const alignKey = Key('right-aligned-text-button');
    await tester.pumpWidget(
      appWith(
        SizedBox(
          width: 320,
          child: Align(
            key: alignKey,
            alignment: Alignment.centerRight,
            child: AppButton.text(
              text: 'Skip',
              onPressed: () {},
            ),
          ),
        ),
      ),
    );

    final button = find.byWidgetPredicate((widget) => widget is AppButton);
    final buttonRect = tester.getRect(button);
    final alignRect = tester.getRect(find.byKey(alignKey));
    expect(buttonRect.width, lessThan(320));
    expect(buttonRect.right, closeTo(alignRect.right, 0.1));
  });

  testWidgets(
      'row buttons fill their flex allocation and explicit width is bounded',
      (tester) async {
    await tester.pumpWidget(
      appWith(
        SizedBox(
          width: 320,
          child: Row(
            children: [
              Expanded(
                child: AppButton.solid(text: 'First', onPressed: () {}),
              ),
              Expanded(
                child: AppButton.outline(text: 'Second', onPressed: () {}),
              ),
            ],
          ),
        ),
      ),
    );

    expect(tester.getSize(find.text('First')).width, lessThan(160));
    final appButtons = find.byWidgetPredicate((widget) => widget is AppButton);
    expect(tester.getSize(appButtons.first).width, 160);
    expect(tester.getSize(appButtons.last).width, 160);

    await tester.pumpWidget(
      appWith(
        AppButton.solid(
          text: 'Finite',
          width: 120,
          onPressed: () {},
        ),
      ),
    );

    final finiteButton =
        find.byWidgetPredicate((widget) => widget is AppButton);
    expect(tester.getSize(finiteButton).width, 120);
  });
}
