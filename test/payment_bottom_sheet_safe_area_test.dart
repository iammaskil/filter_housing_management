import 'package:filter_housing_management_app/src/common/model/resident_billing_doc.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/dues_payment_card.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/payment_sheet.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/rent_payment_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sizer/sizer.dart';

void main() {
  const screenSize = Size(400, 700);
  const bottomInset = 24.0;
  const cardBottomPadding = 28.0;

  Future<void> expectPaymentActionAboveSystemInset(
    WidgetTester tester,
    Widget paymentCard,
  ) async {
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: Sizer(
          builder: (context, orientation, deviceType) => MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: screenSize,
                padding: EdgeInsets.only(bottom: bottomInset),
                viewPadding: EdgeInsets.only(bottom: bottomInset),
              ),
              child: Material(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: paymentCard,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PaymentSheetButton), findsOneWidget);
    expect(
      tester.getRect(find.byType(PaymentSheetButton)).bottom,
      lessThanOrEqualTo(
        screenSize.height - bottomInset - cardBottomPadding,
      ),
    );
  }

  testWidgets('dues payment action stays above the system navigation inset',
      (tester) async {
    await expectPaymentActionAboveSystemInset(
      tester,
      const DuesPaymentCard(status: null, computedStatus: null),
    );
  });

  testWidgets('rent payment action stays above the system navigation inset',
      (tester) async {
    await expectPaymentActionAboveSystemInset(
      tester,
      RentPaymentCard(
        config: ResidentBillingDoc(
          billingType: 'rent',
          residentId: 'resident',
          estateId: 'estate',
          gracePeriodDays: 0,
          rentAmount: 50000,
          nextRentDueDate: DateTime.utc(2026, 12, 1),
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      ),
    );
  });
}
