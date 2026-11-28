import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/config/pricing_config.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/features/pricing/pricing_screen.dart';

void main() {
  group('bookingFee', () {
    test('clamps to the ₱100 minimum and ₱500 maximum', () {
      expect(bookingFee(0), 100);
      expect(bookingFee(6000), 180);
      expect(bookingFee(15000), 450);
      expect(bookingFee(50000), 500);
    });
  });

  Future<void> pumpPricing(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 3200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: musikaTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(child: PricingScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('pricing page shows the Year-1 prices and academic notice', (
    tester,
  ) async {
    await pumpPricing(tester);

    expect(
      find.text('Free for musicians. Venues pay only when they hire.'),
      findsOneWidget,
    );
    expect(find.text('₱299'), findsWidgets);
    expect(find.text('₱199'), findsWidgets);
    expect(find.text('₱499'), findsWidgets);
    expect(find.text('₱99'), findsWidgets);
    expect(find.text('₱999'), findsWidgets);
    expect(find.text('₱799'), findsWidgets);
    expect(find.text('FAIR FOR BOTH SIDES'), findsOneWidget);
    expect(find.text('₱6,180'), findsWidgets);
    expect(
      find.text('Academic prototype. No payments are processed; prices are proposed.'),
      findsWidgets,
    );
  });

  testWidgets('calculator updates fee, venue total and musician amount', (
    tester,
  ) async {
    await pumpPricing(tester);

    final field = find.byKey(const Key('pricingBudget'));
    await tester.enterText(field, '6000');
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingFee'))).data,
      '₱180',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingVenueTotal'))).data,
      '₱6,180',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingMusicianReceives'))).data,
      '₱6,000',
    );

    await tester.enterText(field, '15000');
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingFee'))).data,
      '₱450',
    );

    await tester.enterText(field, '50000');
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingFee'))).data,
      '₱500',
    );

    await tester.enterText(field, '0');
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingFee'))).data,
      '₱100',
    );
  });

  testWidgets('calculator rejects an unreasonable budget', (tester) async {
    await pumpPricing(tester);

    await tester.enterText(
      find.byKey(const Key('pricingBudget')),
      '2000000',
    );
    await tester.pump();

    expect(find.text('Enter a number from ₱0 to ₱1,000,000.'), findsOneWidget);
  });

  testWidgets('pricing page fits a phone width', (tester) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: musikaTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(child: PricingScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('₱199'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
