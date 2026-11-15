import 'package:filter_housing_management_app/src/modules/onboarding/view/onboarding_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sizer/sizer.dart';

void main() {
  late GoRouter router;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    router = GoRouter(
      initialLocation: '/onboarding',
      routes: [
        GoRoute(
          path: '/onboarding',
          builder: (_, __) => const OnboardingScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (_, __) => const Scaffold(body: Text('Login screen')),
        ),
      ],
    );
  });

  tearDown(() {
    router.dispose();
  });

  Future<void> pumpOnboarding(WidgetTester tester) async {
    await tester.pumpWidget(
      Sizer(
        builder: (context, orientation, deviceType) =>
            MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('onboarding chevron advances then navigates to login',
      (tester) async {
    await pumpOnboarding(tester);

    expect(find.text('Introducing Filter\nYour Best Buddy'), findsOneWidget);
    await tester.tap(find.byTooltip('Next onboarding page'));
    await tester.pumpAndSettle();

    expect(find.text('Keeping Your Environment Safe'), findsOneWidget);
    await tester.tap(find.byTooltip('Continue to login'));
    await tester.pumpAndSettle();

    expect(find.text('Login screen'), findsOneWidget);
  });

  testWidgets('Skip is visible and navigates directly to login',
      (tester) async {
    await pumpOnboarding(tester);

    final skip = find.text('Skip');
    expect(skip, findsOneWidget);
    expect(tester.getTopLeft(skip).dx, greaterThan(200));

    await tester.tap(skip);
    await tester.pumpAndSettle();

    expect(find.text('Login screen'), findsOneWidget);
  });
}
