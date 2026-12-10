// All screens with extreme values (test/support/extreme_values.dart):
// narrow and wide iPhones, dollars and rubles, light and dark theme.
// No overflows, no clipped text, no numbers that lost digits.
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/widgets/charts.dart';
import 'package:wallet/widgets/controls.dart';

import 'support/extreme_values.dart';
import 'support/fake_app.dart';
import 'support/layout_checks.dart';

const _widths = [320.0, 375.0, 430.0];
const _currencies = ['usd', 'rub'];

Future<void> _pump(WidgetTester tester, String location,
        {required double width,
        required String currency,
        required bool dark,
        bool balanceHeadline = false}) =>
    pumpApp(
      tester,
      location: location,
      size: Size(width, 780),
      repository: ExtremeRepository(balanceHeadline: balanceHeadline),
      preferences: {
        'currency': currency,
        'themeModeName': dark ? 'dark' : 'light',
      },
    );

/// Drags a finger across the chart and checks the value tooltip.
Future<void> _scrub(WidgetTester tester, Finder chart, String where) async {
  await tester.ensureVisible(chart);
  await tester.pumpAndSettle();
  final rect = tester.getRect(chart);
  // The horizontal gesture starts after an 18 pt move, so drag 24.
  for (final (from, to) in [
    (
      rect.centerLeft + const Offset(2, 0),
      rect.centerLeft + const Offset(26, 0)
    ),
    (rect.center - const Offset(12, 0), rect.center + const Offset(12, 0)),
    (
      rect.centerRight - const Offset(26, 0),
      rect.centerRight - const Offset(2, 0)
    ),
  ]) {
    final gesture = await tester.startGesture(from);
    await gesture.moveTo(to);
    await tester.pump();
    expect(find.textContaining(' · '), findsWidgets,
        reason: '$where: no tooltip');
    expectCleanLayout(tester, '$where, tooltip at $to');
    await gesture.up();
    await tester.pumpAndSettle();
  }
}

Finder _coinTab(String prefix) => find.descendant(
    of: find.byType(SegmentedTabs),
    matching: find.byWidgetPredicate(
        (w) => w is Text && (w.data ?? '').startsWith(prefix)));

void main() {
  for (final width in _widths) {
    for (final currency in _currencies) {
      for (final dark in [false, true]) {
        final name = '${width.toInt()}pt $currency ${dark ? 'dark' : 'light'}';

        group(name, () {
          testWidgets('portfolio: status line, alert, coins', (tester) async {
            await _pump(tester, '/',
                width: width, currency: currency, dark: dark);
            // 2 of 10 000 devices offline: a warning on screen.
            expect(find.textContaining('offline'), findsWidgets);
            await scrollThrough(tester, mainScrollable(tester),
                where: 'portfolio $name');
          });

          testWidgets('portfolio: balance as the headline', (tester) async {
            await _pump(tester, '/',
                width: width,
                currency: currency,
                dark: dark,
                balanceHeadline: true);
            expect(find.text('Total balance'), findsOneWidget);
            await scrollThrough(tester, mainScrollable(tester),
                where: 'portfolio balance $name');
          });

          testWidgets('coin: every tab', (tester) async {
            await _pump(tester, '/coin/${Extreme.bigPoolId}',
                width: width, currency: currency, dark: dark);
            await scrollThrough(tester, mainScrollable(tester),
                where: 'coin earnings $name');

            for (final tab in ['Workers', 'Rewards']) {
              final scrollable = mainScrollable(tester);
              tester.state<ScrollableState>(scrollable).position.jumpTo(0);
              await tester.pumpAndSettle();
              await tester.tap(_coinTab(tab));
              await tester.pumpAndSettle();
              await scrollThrough(tester, mainScrollable(tester),
                  where: 'coin $tab $name', maxPages: 6);
            }
          });

          testWidgets('coin: zeros and amounts below a cent', (tester) async {
            await _pump(tester, '/coin/${Extreme.tinyPoolId}',
                width: width, currency: currency, dark: dark);
            await scrollThrough(tester, mainScrollable(tester),
                where: 'tiny coin $name');
          });

          testWidgets('pool: huge hashrate, difficulty, blocks',
              (tester) async {
            await _pump(tester, '/pool',
                width: width, currency: currency, dark: dark);
            final content = mainScrollable(tester);
            for (final section in ['About the pool', 'Network']) {
              await tester.scrollUntilVisible(find.text(section), 300,
                  scrollable: content);
              await tester.ensureVisible(find.text(section));
              await tester.pumpAndSettle();
              await tester.tap(find.text(section));
              await tester.pumpAndSettle();
            }
            tester.state<ScrollableState>(content).position.jumpTo(0);
            await tester.pumpAndSettle();
            await scrollThrough(tester, content, where: 'pool $name');
          });

          testWidgets('devices: 10 000 rigs and long names', (tester) async {
            await _pump(tester, '/workers',
                width: width, currency: currency, dark: dark);
            await scrollThrough(tester, mainScrollable(tester),
                where: 'devices $name', maxPages: 6);
          });

          testWidgets('settings and its sheets', (tester) async {
            await _pump(tester, '/settings',
                width: width, currency: currency, dark: dark);
            await scrollThrough(tester, mainScrollable(tester),
                where: 'settings $name');
            // After scrolling to the end, the «Тема» row left the lazy
            // list (now «О разработчике» is below), so scroll back to the top.
            tester
                .state<ScrollableState>(mainScrollable(tester))
                .position
                .jumpTo(0);
            await tester.pumpAndSettle();

            await tester.tap(find.text('Theme'));
            await tester.pumpAndSettle();
            expectCleanLayout(tester, 'theme sheet $name');
            await tester.tap(find.text('System'));
            await tester.pumpAndSettle();

            await tester.tap(find.text('Currency'));
            await tester.pumpAndSettle();
            await scrollThrough(tester, mainScrollable(tester),
                where: 'currency sheet $name', maxPages: 20);
          });

          testWidgets('charts: touch tooltips', (tester) async {
            await _pump(tester, '/coin/${Extreme.bigPoolId}',
                width: width, currency: currency, dark: dark);
            await _scrub(
                tester,
                find
                    .descendant(
                        of: find.byType(DailyBarChart),
                        matching: find.byType(BarChart))
                    .first,
                'daily bars $name');
            // Coin hashrate is on the workers tab.
            tester
                .state<ScrollableState>(mainScrollable(tester))
                .position
                .jumpTo(0);
            await tester.pumpAndSettle();
            await tester.tap(_coinTab('Workers'));
            await tester.pumpAndSettle();
            await _scrub(
                tester,
                find
                    .descendant(
                        of: find.byType(HashrateChart),
                        matching: find.byType(LineChart))
                    .first,
                'coin hashrate $name');

            await _pump(tester, '/pool',
                width: width, currency: currency, dark: dark);
            await _scrub(
                tester,
                find
                    .descendant(
                        of: find.byType(HashrateChart),
                        matching: find.byType(LineChart))
                    .first,
                'pool hashrate $name');
          });
        });
      }
    }
  }
}
