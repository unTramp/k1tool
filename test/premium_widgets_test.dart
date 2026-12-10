import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/charts.dart';
import 'package:wallet/widgets/widgets.dart';

Widget _host(Widget child) => MaterialApp(
    theme: AppTheme.dark, home: Scaffold(body: Center(child: child)));

void main() {
  group('smoothed', () {
    List<ChartPoint> points(List<double> values) => [
          for (var i = 0; i < values.length; i++)
            (time: DateTime(2026, 9, i + 1), value: values[i]),
        ];

    test('keeps the number of points and days, averages neighbours', () {
      final result = smoothed(points([0, 3, 0, 3, 0]));
      expect(result, hasLength(5));
      expect(result.map((p) => p.time.day), [1, 2, 3, 4, 5]);
      expect(result.map((p) => p.value), [1.5, 1, 2, 1, 1.5]);
    });

    test('short series are left as is', () {
      final two = points([1, 5]);
      expect(smoothed(two), same(two));
    });
  });

  group('MoneyText', () {
    test('splits the fraction only for plain amounts', () {
      expect(MoneyText.split(r'$1 782.78'), (r'$1 782', '.78'));
      expect(MoneyText.split('₽4.0560'), ('₽4', '.0560'));
      expect(MoneyText.split(r'< $0.01'), isNull);
      expect(MoneyText.split(r'$125 000'), isNull);
    });

    testWidgets('shows exactly the same string', (tester) async {
      await tester.pumpWidget(_host(
          const MoneyText(r'$1 782.78', style: TextStyle(fontSize: 20))));
      expect(find.text(r'$1 782.78', findRichText: true), findsOneWidget);
    });
  });

  testWidgets('AnimatedMoney counts to the new value and ends exactly on it',
      (tester) async {
    String format(double v) => '\$${v.toStringAsFixed(2)}';
    Widget money(double v) => _host(AnimatedMoney(
        value: v, format: format, style: const TextStyle(fontSize: 20)));

    await tester.pumpWidget(money(10));
    expect(find.text(r'$10.00', findRichText: true), findsOneWidget);

    await tester.pumpWidget(money(20));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(r'$20.00', findRichText: true), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text(r'$20.00', findRichText: true), findsOneWidget);
  });

  test('workers badge: dot colour by state', () {
    const p = AppPalette.dark;
    expect(WorkersBadge.dotColor(p, 11, 11), p.positive);
    expect(WorkersBadge.dotColor(p, 10, 11), p.warning);
    expect(WorkersBadge.dotColor(p, 0, 11), p.negative);
    expect(WorkersBadge.dotColor(p, 0, 0), p.textTertiary);
  });

  testWidgets('workers badge text', (tester) async {
    await tester.pumpWidget(
        _host(const WorkersBadge(label: 'Workers', online: 10, total: 11)));
    expect(find.text('Workers 10/11'), findsOneWidget);
    await tester.pumpWidget(
        _host(const WorkersBadge(label: 'Workers', online: 0, total: 0)));
    expect(find.text('Workers 0'), findsOneWidget);
    // Empty state with its own text, not "Workers 0".
    await tester.pumpWidget(_host(const WorkersBadge(
        label: 'Workers', online: 0, total: 0, emptyLabel: 'No devices')));
    expect(find.text('No devices'), findsOneWidget);
    await tester.pumpWidget(_host(const WorkersBadge(
        label: 'Workers', online: 10, total: 11, compact: true)));
    expect(find.text('10/11'), findsOneWidget);
    expect(find.bySemanticsLabel('Workers 10/11'), findsOneWidget);
    await tester.pumpWidget(_host(const WorkersBadge(
        label: 'Workers',
        online: 10,
        total: 11,
        semanticLabel: '10 of 11 devices online')));
    expect(find.bySemanticsLabel('10 of 11 devices online'), findsOneWidget);
  });

  testWidgets('section header: a long caption is cut, never overflows',
      (tester) async {
    tester.view.physicalSize = const Size(320, 200) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(const SizedBox(
      width: 280,
      child: SectionHeader(
          title: 'Coins', trailing: Text('Updated at 28.09 12:00 yesterday')),
    )));
    expect(tester.takeException(), isNull);
    expect(find.text('Coins'), findsOneWidget);
  });
}
