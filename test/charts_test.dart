import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/l10n/gen/app_localizations.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/charts.dart';

/// 30 days of income, the last one is 09.11.
final _daily = [
  for (var d = 29; d >= 0; d--)
    (time: DateTime.utc(2026, 11, 9 - d), value: 1.0 + (d % 5)),
];

/// 5 days of hashrate with one deep dip, 20.0 … 22.0 TH (nominal).
final _hashrate = [
  for (var h = 0; h <= 120; h += 2)
    (
      time: DateTime.utc(2026, 11, 5).add(Duration(hours: h)),
      value: h == 60 ? 20.0 : 22.0 - (h % 10) / 10,
    ),
];

String _units(double v) => '${v.toStringAsFixed(1)} TH/s';

Future<void> _pump(WidgetTester tester, Widget child,
    {ThemeData? theme, double width = 360}) async {
  tester.view.physicalSize = Size(width + 40, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: theme ?? AppTheme.dark,
    locale: const Locale('ru'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(20), child: child),
    ),
  ));
  await tester.pumpAndSettle();
}

/// Haptics interceptor: counts HapticFeedback calls.
List<String> _recordHaptics(WidgetTester tester) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') {
      calls.add(call.arguments as String);
    }
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, null));
  return calls;
}

void main() {
  test('completedDays drops the current (partial) UTC day', () {
    final now = DateTime.utc(2026, 9, 28, 14);
    final points = [
      for (var d = 3; d >= 0; d--)
        (time: DateTime.utc(2026, 9, 28 - d), value: 10.0 + d),
    ];

    final result = completedDays(points, now: now);

    expect(result.map((p) => p.time.day), [25, 26, 27]);
    expect(result.map((p) => p.value), [13.0, 12.0, 11.0]);
  });

  test('daily labels: last day and every 7th back, never adjacent', () {
    for (final count in [2, 8, 14, 29, 30, 31]) {
      final labels = [
        for (var i = 0; i < count; i++)
          if (isDailyLabel(i, count)) i,
      ];
      expect(labels.last, count - 1, reason: 'count $count');
      for (var k = 1; k < labels.length; k++) {
        expect(labels[k] - labels[k - 1], 7, reason: 'count $count');
      }
    }
    expect([
      for (var i = 0; i < 30; i++)
        if (isDailyLabel(i, 30)) i
    ], [
      1,
      8,
      15,
      22,
      29
    ]);
  });

  test('chart colour token: at least 3:1 against the light card', () {
    double contrast(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
      return (hi + 0.05) / (lo + 0.05);
    }

    expect(contrast(AppPalette.light.chartLine, AppPalette.light.surface),
        greaterThanOrEqualTo(3));
    expect(contrast(AppPalette.light.chartLine, AppPalette.light.background),
        greaterThanOrEqualTo(3));
    expect(AppPalette.dark.chartLine, AppPalette.dark.accent);
  });

  test('hashrate scale: labelled min/mid/max, a single dip keeps the range',
      () {
    final scale = hashrateScale(_hashrate);
    expect(scale.levels, [20.0, 21.0, 22.0]);
    // 15% range margin: the line takes ~77% of the height, not ~45%.
    expect(scale.lower, closeTo(19.7, 1e-9));
    expect(scale.upper, closeTo(22.3, 1e-9));
  });

  test('summary: period, min, max and change', () {
    final loc = lookupAppLocalizations(const Locale('en'));
    final points = [
      (time: DateTime.utc(2026, 11, 1), value: 10.0),
      (time: DateTime.utc(2026, 11, 5), value: 8.0),
      (time: DateTime.utc(2026, 11, 9), value: 11.0),
    ];
    expect(chartSummary(loc, points, formatValue: _units),
        '01.11–09.11: low 8.0 TH/s, high 11.0 TH/s, change +10.00%');
    expect(chartSummary(loc, points, period: '30d'), '30d: change +10.00%');
  });

  testWidgets('hashrate chart: Y labels, X dates, semantics', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, HashrateChart(points: _hashrate, formatValue: _units));

    for (final label in ['20.0 TH/s', '21.0 TH/s', '22.0 TH/s']) {
      expect(find.text(label), findsOneWidget);
    }
    for (final date in ['05.11', '07.11', '10.11']) {
      expect(find.text(date), findsOneWidget);
    }
    final chart = tester.getRect(find.byType(HashrateChart));
    expect(tester.getRect(find.text('10.11')).right,
        lessThanOrEqualTo(chart.right));
    expect(
        find.bySemanticsLabel(
            RegExp(r'минимум 20\.0 TH/s, максимум 22\.0 TH/s')),
        findsOneWidget);
    semantics.dispose();
  });

  testWidgets('hashrate chart: scrub shows date and value with haptics',
      (tester) async {
    final haptics = _recordHaptics(tester);
    await _pump(tester, HashrateChart(points: _hashrate, formatValue: _units));

    final line = find.byType(LineChart);
    final rect = tester.getRect(line);
    final gesture =
        await tester.startGesture(rect.centerLeft + const Offset(1, 0));
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    await gesture.moveTo(rect.center);
    await tester.pump();
    // The middle of 61 points is the 30th: 06.11 + 60 h = 07.11 12:00, the dip.
    expect(find.text('07.11 12:00 · 20.0 TH/s'), findsOneWidget);
    expect(haptics, isNotEmpty);
    expect(
        haptics.every((h) => h == 'HapticFeedbackType.selectionClick'), isTrue);

    await gesture.up();
    await tester.pump();
    expect(find.textContaining(' · '), findsNothing);
  });

  testWidgets('daily bars: average legend, last label inside the card',
      (tester) async {
    await _pump(
      tester,
      DailyBarChart(points: _daily, formatValue: (v) => '$v ETC\n\$$v'),
    );
    expect(find.text('сред. 3.0 ETC'), findsOneWidget);
    final chart = tester.getRect(find.byType(BarChart));
    final last = tester.getRect(find.text('09.11'));
    expect(last.right, lessThanOrEqualTo(chart.right + 0.5));
    // No switcher until periods are set.
    expect(find.text('7Д'), findsNothing);
  });

  testWidgets('daily bars: scrub and 7D/30D switch', (tester) async {
    final haptics = _recordHaptics(tester);
    await _pump(
      tester,
      DailyBarChart(
        points: _daily,
        periods: const [7, 30],
        formatValue: (v) => '$v ETC\n\$$v',
      ),
    );
    BarChart bars() => tester.widget<BarChart>(find.byType(BarChart));
    expect(bars().data.barGroups, hasLength(30));

    await tester.tap(find.text('7Д'));
    await tester.pumpAndSettle();
    expect(bars().data.barGroups, hasLength(7));
    expect(haptics, hasLength(1));

    final rect = tester.getRect(find.byType(BarChart));
    final gesture = await tester.startGesture(rect.center);
    await gesture.moveTo(rect.centerRight - const Offset(2, 0));
    await tester.pump();
    // Last of 7 days (1 + 0 % 5 = 1.0); the two-line value is on one line.
    expect(find.text('09.11 · 1.0 ETC · \$1.0'), findsOneWidget);
    expect(haptics.length, greaterThan(1));
    await gesture.up();
    await tester.pump();
    expect(find.text('09.11 · 1.0 ETC · \$1.0'), findsNothing);
  });

  testWidgets('sparkline: old constructor, caption, fill and summary',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      Column(children: [
        SizedBox(width: 100, child: Sparkline(points: _daily, height: 40)),
        SizedBox(
          width: 100,
          child: Sparkline(
              points: _daily, height: 56, fill: true, caption: '30 дн.'),
        ),
      ]),
      theme: AppTheme.light,
    );
    expect(find.text('30 дн.'), findsOneWidget);
    final charts =
        tester.widgetList<LineChart>(find.byType(LineChart)).toList();
    expect(charts.first.data.lineBarsData.single.belowBarData.show, isFalse);
    expect(charts.last.data.lineBarsData.single.belowBarData.show, isTrue);
    expect(
        charts.last.data.lineBarsData.single.color, AppPalette.light.chartLine);
    expect(
        find.bySemanticsLabel(RegExp(r'^30 дн\.: изменение ')), findsOneWidget);
    semantics.dispose();
  });
}
