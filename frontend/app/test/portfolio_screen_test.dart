import 'package:app/models/investment.dart';
import 'package:app/screens/app_shell.dart';
import 'package:app/widgets/animated_app_navigation.dart';
import 'package:app/screens/home_screen.dart';
import 'package:app/screens/portfolio_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Portfolio opens from Home and supports switching tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: AppShell()));
    await tester.tap(find.byTooltip('Portfolio'));
    await tester.pumpAndSettle();
    expect(find.byType(PortfolioScreen), findsOneWidget);
    expect(find.text('No investments yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Create a Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Choose Your Risk Level'), findsOneWidget);
    await tester.tap(find.text('Select Low Risk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Portfolio'));
    await tester.pumpAndSettle();
    expect(find.byType(PortfolioScreen), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AnimatedAppNavigation),
        matching: find.text('Portfolio'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PortfolioScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Portfolio fits narrow screens with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: PortfolioScreen(
          investments: [
            for (final (risk, amount) in [
              ('Low Risk', 100000),
              ('Medium / High Risk', 300000),
            ])
              Investment(
                amount: amount,
                risk: risk,
                tenure: '5 Years',
                strategy: 'Growth',
                expectedReturn: '8-10%',
                holdings: [
                  (
                    name: 'Nifty 50 ETF',
                    category: 'ETF',
                    percentage: 25,
                    amount: amount / 4,
                  ),
                  (
                    name: 'Short Duration Debt Fund',
                    category: 'Debt fund',
                    percentage: 75,
                    amount: amount * 3 / 4,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('₹4,00,000'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
    // The same fund in two plans is shown once with a combined amount.
    await tester.ensureVisible(find.text('Nifty 50 ETF'));
    expect(find.text('Nifty 50 ETF'), findsOneWidget);
    expect(find.text('₹1,00,000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
