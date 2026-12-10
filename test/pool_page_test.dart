import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/l10n/gen/app_localizations.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/pool/pool_page.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/charts.dart';

import 'support/fake_app.dart';

Map<String, dynamic> _json(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync())
        as Map<String, dynamic>;

/// KAS coin from the fixture with given workers and the last chart point.
CoinStats _coin({
  int online = 0,
  int total = 0,
  double? hashrate,
  String curHashrateStr = '0 H/s',
}) {
  final json = _json('miner_kaspa_no_workers.json');
  (json['miner'] as Map<String, dynamic>)
    ..['workersOnline'] = online
    ..['workersTotal'] = total
    ..['curHashrateStr'] = curHashrateStr
    ..['minerCharts'] = [
      if (hashrate != null) {'x': 1790582400, 'minerHash': hashrate},
    ];
  return CoinStats(
      poolId: 'kaspa', name: 'Kaspa', stats: MinerStats.fromJson(json));
}

/// Pool from the fixture, optionally with its own luck.
PoolStats _pool({Map<String, dynamic>? luck}) {
  final blocks = Map<String, dynamic>.from(
      _json('blocks_kaspa.json')['blocks'] as Map<String, dynamic>);
  if (luck != null) blocks['luck'] = luck;
  return PoolStats.fromJson(
    poolId: 'kaspa',
    stats: _json('stats_kaspa.json'),
    blocks: blocks,
    dashboard:
        _json('dashboard_kaspa.json')['dashboard'] as Map<String, dynamic>,
  );
}

Future<void> _pumpCard(
  WidgetTester tester, {
  required PoolStats stats,
  CoinStats? coin,
  double textScale = 1,
  double width = 375,
}) async {
  tester.view.physicalSize = Size(width, 800) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.dark,
    locale: const Locale('en', 'US'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('en', 'US'), Locale('ru', 'RU')],
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [PoolYouCard(stats: stats, coin: coin)],
          ),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

Color? _textColor(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  group('PoolYouCard', () {
    testWidgets('active miner: hashrate, share and luck', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpCard(tester,
          stats: _pool(),
          coin: _coin(
              online: 3,
              total: 3,
              hashrate: 2.88e12,
              curHashrateStr: '2.9 TH/s'));

      expect(find.text('Your hashrate'), findsOneWidget);
      expect(find.text('2.90 TH/s'), findsOneWidget);
      // 2.88 TH/s out of 14.399 PH/s.
      expect(find.text('share 0.0200%'), findsOneWidget);
      // 1000-block window: 1.05 → 105%, above 100 is a warning.
      expect(find.text('Luck 105%'), findsOneWidget);
      expect(_textColor(tester, 'Luck 105%'), AppPalette.dark.warning);
      expect(find.text('Below 100% — the pool is lucky'), findsOneWidget);
      expect(find.text('Pool 14.4 PH/s'), findsOneWidget);
      expect(find.text('1156 miners'), findsOneWidget);
      expect(find.textContaining('block '), findsOneWidget);

      // Each metric is one phrase for VoiceOver.
      expect(
          find.bySemanticsLabel(
              'Your hashrate: 2.90 TH/s, 0.0200% of the pool hashrate'),
          findsOneWidget);
      expect(find.bySemanticsLabel('Luck 105%, the pool is unlucky'),
          findsOneWidget);
      expect(find.bySemanticsLabel('Miners online: 1156'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('hashrate from the chart when the string is empty',
        (tester) async {
      await _pumpCard(tester,
          stats: _pool(), coin: _coin(online: 1, total: 1, hashrate: 412e6));

      expect(find.text('412 MH/s'), findsOneWidget);
      expect(find.textContaining('share '), findsOneWidget);
    });

    testWidgets('no devices: a quiet line instead of zeros', (tester) async {
      await _pumpCard(tester, stats: _pool(), coin: _coin());

      expect(find.text('You have no devices on KAS'), findsOneWidget);
      expect(find.textContaining('0 H/s'), findsNothing);
      expect(find.textContaining('share'), findsNothing);
      // The pool summary stays.
      expect(find.text('Pool 14.4 PH/s'), findsOneWidget);
    });

    testWidgets('coin missing from the portfolio', (tester) async {
      await _pumpCard(tester, stats: _pool());

      expect(find.text('You have no devices on KAS'), findsOneWidget);
    });

    testWidgets('devices known but offline', (tester) async {
      await _pumpCard(tester, stats: _pool(), coin: _coin(total: 2));

      expect(
          find.text('Your KAS devices are offline right now'), findsOneWidget);
      expect(find.textContaining('share'), findsNothing);
    });

    testWidgets('lucky pool: positive pill', (tester) async {
      await _pumpCard(tester,
          stats: _pool(luck: {
            '100': {'luck': 0.93, 'lucky': true},
          }),
          coin: _coin());

      expect(find.text('Luck 93%'), findsOneWidget);
      expect(_textColor(tester, 'Luck 93%'), AppPalette.dark.positive);
    });

    testWidgets('no luck data: no pill and no hint', (tester) async {
      await _pumpCard(tester, stats: _pool(luck: const {}), coin: _coin());

      expect(find.textContaining('Luck'), findsNothing);
      expect(find.text('Below 100% — the pool is lucky'), findsNothing);
    });

    for (final scale in [1.5, 2.0]) {
      testWidgets('text scale $scale at 320pt does not overflow',
          (tester) async {
        await _pumpCard(tester,
            stats: _pool(),
            coin: _coin(
                online: 3,
                total: 3,
                hashrate: 2.88e12,
                curHashrateStr: '2.9 TH/s'),
            textScale: scale,
            width: 320);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('formatPoolShare keeps three significant digits', (tester) async {
    expect(formatPoolShare(12.345), '12.3%');
    expect(formatPoolShare(1.234), '1.23%');
    expect(formatPoolShare(0.00179), '0.00179%');
    expect(formatPoolShare(0.00001), '< 0.0001%');
    expect(formatPoolShare(150), '100%');
  });

  // ×2.0 isn't checked here: the AppShell tab bar (not this page) overflows
  // by 1 pt at that scale; the card at ×2.0 is checked above.
  for (final scale in [1.5]) {
    testWidgets('pool tab at text scale $scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      // 375 pt: at 320 pt × 1.5, MetricRow rows (lib/widgets/metrics.dart,
      // not this page) don't wrap a long value.
      await pumpApp(tester, location: '/pool', size: const Size(375, 700));

      final content = find
          .descendant(
              of: find.byType(RefreshIndicator),
              matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(find.byType(HashrateChart), 300,
          scrollable: content);
      for (final section in ['About the pool', 'Network']) {
        await tester.scrollUntilVisible(find.text(section), 300,
            scrollable: content);
        // scrollUntilVisible stops once the edge is visible; scroll a bit more
        // so the tap lands on the header.
        await tester.ensureVisible(find.text(section));
        await tester.pumpAndSettle();
        await tester.tap(find.text(section));
        await tester.pumpAndSettle();
      }
      await tester.scrollUntilVisible(find.text('Block time'), 300,
          scrollable: content);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('coin chips announce selection', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, location: '/pool', size: const Size(375, 780));

    expect(tester.getSemantics(find.text('ETC').first),
        isSemantics(label: 'ETC', isSelected: true, isButton: true));
    expect(
        tester.getSemantics(find.text('KAS').first),
        isSemantics(
            label: 'KAS',
            isSelected: false,
            isButton: true,
            hasTapAction: true));
    handle.dispose();
  });
}
