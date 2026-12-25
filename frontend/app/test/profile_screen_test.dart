import 'package:app/screens/app_shell.dart';
import 'package:app/models/investment.dart';
import 'package:app/services/api_service.dart';
import 'package:app/widgets/animated_app_navigation.dart';
import 'package:app/screens/home_screen.dart';
import 'package:app/screens/portfolio_screen.dart';
import 'package:app/screens/login_screen.dart';
import 'package:app/screens/profile_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'dart:convert';

void main() {
  testWidgets('Profile navigation, account details and logout work', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: AppShell()));
    Future<void> tab(String label) async {
      await tester.tap(
        find.descendant(
          of: find.byType(AnimatedAppNavigation),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
    }

    await tab('Profile');
    expect(find.text('Alex Sharma'), findsOneWidget);
    expect(find.text('alex.sharma@terminal.com'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Personal Information'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Account editing is not connected yet.'),
      findsOneWidget,
    );
    Navigator.of(
      tester.element(
        find.textContaining('Account editing is not connected yet.'),
      ),
    ).pop();
    await tester.pumpAndSettle();
    await tab('Portfolio');
    await tab('Profile');
    expect(find.byType(ProfileScreen), findsOneWidget);
    await tab('Market');
    await tester.tap(find.text('Select Low Risk'));
    await tester.pumpAndSettle();
    await tab('Profile');
    expect(find.byType(ProfileScreen), findsOneWidget);
    await tab('Home');
    expect(find.byType(HomeScreen), findsOneWidget);
    await tab('Profile');
    await tester.tap(find.text('Logout Account'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(
      Navigator.of(tester.element(find.byType(LoginScreen))).canPop(),
      isFalse,
    );
    expect(find.byType(HomeScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile fits a narrow screen with enlarged text', (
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
        home: const ProfileScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Logout Account'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Invested plans show in Profile until logout', (tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = ApiService(
      client: MockClient((request) async {
        final amount = jsonDecode(request.body)['investment_amount'] as num;
        return http.Response(
          jsonEncode({
            'risk_analysis': {
              'strategy': 'Conservative',
              'risk_summary': 'Matched to your tenure.',
            },
            'research_results': null,
            'portfolio_allocation': [
              {
                'instrument': 'Liquid Fund',
                'category': 'Debt fund',
                'allocation_percentage': 100,
                'allocation_amount': amount,
              },
            ],
            'expected_return': '5-7%',
            'final_recommendation': 'Portfolio generated.',
          }),
          200,
        );
      }),
    );
    await tester.pumpWidget(MaterialApp(home: AppShell(apiService: api)));
    Future<void> tapText(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    Future<void> tab(String label) async {
      await tester.tap(
        find.descendant(
          of: find.byType(AnimatedAppNavigation),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
    }

    await tab('Profile');
    expect(find.textContaining('No investments yet'), findsOneWidget);

    await tab('Market');
    await tapText('Select Low Risk');
    await tapText('Generate Plan');
    await tab('Profile');
    expect(find.textContaining('No investments yet'), findsOneWidget);

    // Tapping again on the same plan must not add it twice.
    await tab('Market');
    await tapText('Invest Now');
    await tapText('Done');
    await tapText('Invest Now');
    await tapText('View Profile');
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Conservative plan'), findsOneWidget);
    expect(find.textContaining('Total ₹50,000'), findsOneWidget);

    // A newly generated plan is a separate investment.
    await tab('Market');
    await tester.ensureVisible(find.byTooltip('Back'));
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '100000');
    await tapText('Generate Plan');
    await tapText('Invest Now');
    await tapText('View Profile');
    expect(find.text('Conservative plan'), findsNWidgets(2));
    expect(find.textContaining('Total ₹1,50,000'), findsOneWidget);

    await tester.tap(find.text('₹1,00,000'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Liquid Fund: 100% (₹1,00,000)'),
      findsOneWidget,
    );
    Navigator.of(tester.element(find.textContaining('Liquid Fund: 100%'))).pop();
    await tester.pumpAndSettle();

    // Home, Portfolio and the assistant use the same investments.
    await tab('Home');
    expect(find.text('₹1,50,000'), findsOneWidget);
    await tab('Portfolio');
    expect(find.byType(PortfolioScreen), findsOneWidget);
    expect(find.text('Liquid Fund'), findsOneWidget);
    expect(find.text('₹1,50,000'), findsNWidgets(2));
    await tab('AI');
    await tapText('Ask Investment Assistant');
    await tapText('Show my investments');
    expect(
      find.textContaining('₹1,50,000 across 2 plans: Debt fund ₹1,50,000'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Close chat'));
    await tester.pumpAndSettle();
    await tab('Profile');

    await tapText('Logout Account');
    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'admin');
    await tester.enterText(find.byType(TextFormField).last, 'admin');
    await tapText('Login Securely');
    expect(find.text('₹0'), findsOneWidget);
    await tab('Profile');
    expect(find.textContaining('No investments yet'), findsOneWidget);
    expect(find.text('Conservative plan'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Investments fit a narrow screen with enlarged text', (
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
        home: ProfileScreen(
          investments: [
            Investment(
              amount: 999999999999,
              risk: 'Medium / High Risk',
              tenure: '10 Years',
              strategy: 'Growth',
              expectedReturn: '12-18%',
              holdings: [
                for (var i = 0; i < 11; i++)
                  (name: 'Holding $i', category: 'Stock', percentage: 9, amount: 90000000000),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.ensureVisible(find.text('Growth plan'));
    await tester.tap(find.text('Growth plan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Holding 10'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
