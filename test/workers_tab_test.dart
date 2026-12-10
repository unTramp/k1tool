import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/config/app_router.dart';
import 'package:wallet/data/mining_repository.dart';
import 'package:wallet/main.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/pool/cubit/pool_cubit.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/settings/cubit/settings_cubit.dart';
import 'package:wallet/widgets/widgets.dart';
import 'package:wallet/workers/device_row.dart';
import 'package:wallet/workers/devices.dart';
import 'package:wallet/workers/workers_page.dart';

import 'support/fake_app.dart' show poolFixture, pumpApp, remoteConfigCubit;

/// Worker for the fixture: current and 24h hashrate, offline, minutes since last share.
typedef _W = ({String name, double hr, double hr24, bool offline, int beatMin});

CoinStats _coin(String poolId, String fixture, List<_W> workers) {
  final json = jsonDecode(File('test/fixtures/$fixture').readAsStringSync())
      as Map<String, dynamic>;
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final miner = json['miner'] as Map<String, dynamic>;
  miner['workers'] = {
    for (final w in workers)
      w.name: {
        'hr': w.hr,
        'hr24': w.hr24,
        'offline': w.offline,
        'lastBeat': now - w.beatMin * 60,
      },
  };
  miner['workersTotal'] = workers.length;
  miner['workersOnline'] = workers.where((w) => !w.offline).length;
  return CoinStats(
      poolId: poolId, name: poolId, stats: MinerStats.fromJson(json));
}

/// Farm from mockup E: ETC — two healthy; KAS — one offline, one degraded
/// (−35 %), plus one offline on ETC that went silent earlier.
Portfolio _farm() => Portfolio(
      walletId: 'KrTest',
      coins: [
        _coin('etc', 'miner_etc_rewards.json', [
          (
            name: 'a-rig-01',
            hr: 214e6,
            hr24: 210e6,
            offline: false,
            beatMin: 0
          ),
          (
            name: 'b-rig-02',
            hr: 198e6,
            hr24: 200e6,
            offline: false,
            beatMin: 0
          ),
          (name: 'z-rig-09', hr: 0, hr24: 200e6, offline: true, beatMin: 90),
        ]),
        _coin('kaspa', 'miner_kaspa_no_workers.json', [
          (name: 'rig-04', hr: 1.3e12, hr24: 2e12, offline: false, beatMin: 0),
          (name: 'rig-07', hr: 0, hr24: 1e12, offline: true, beatMin: 23),
        ]),
      ],
      rates: const {'usd': 1},
      loadedAt: DateTime.now(),
    );

class _Repository implements MiningRepository {
  _Repository(this.portfolio);

  final Portfolio portfolio;

  @override
  Future<Portfolio> loadPortfolio(String walletId,
          {Set<String>? onlyPools}) async =>
      portfolio;

  @override
  Future<PoolStats> loadPool(String poolId) async => poolFixture(poolId);
}

/// App on the mockup E farm; `dark` is for screenshots.
Future<void> pumpDeviceFarm(WidgetTester tester,
    {String location = '/workers',
    bool dark = false,
    Size size = const Size(393, 852),
    double textScale = 1}) async {
  CoinAvatar.loadNetworkImages = false;
  SharedPreferences.setMockInitialValues(
      {'id': 'KrTest', 'themeModeName': dark ? 'dark' : 'light'});
  final prefs = await SharedPreferences.getInstance();
  final repository = _Repository(_farm());
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(MultiBlocProvider(
    providers: [
      BlocProvider(
          create: (_) =>
              PortfolioBloc(repository: repository, preferences: prefs)
                ..add(const PortfolioRefreshRequested())),
      BlocProvider(create: (_) => SettingsCubit(prefs)),
      BlocProvider(create: (_) => PoolCubit(repository)),
      BlocProvider(create: (_) => remoteConfigCubit(prefs)),
    ],
    child: MyApp(router: createRouter(location)),
  ));
  await tester.pumpAndSettle();
}

void main() {
  group('DeviceSummary', () {
    test('sorts offline, then degraded, then healthy', () {
      final summary = DeviceSummary.of(_farm());
      expect(summary.devices.map((d) => d.worker.name), [
        'z-rig-09', // offline the longest
        'rig-07',
        'rig-04', // degraded
        'a-rig-01',
        'b-rig-02',
      ]);
      expect(summary.total, 5);
      expect(summary.online, 3);
      expect(summary.offline, 2);
      expect(summary.degraded, 1);
    });

    test('degraded below 70% of the 24 h average', () {
      final kas = _farm().coins[1];
      final degraded = Device(
          coin: kas,
          worker: kas.stats.workers.firstWhere((w) => w.name == 'rig-04'));
      expect(degraded.health, DeviceHealth.degraded);
      expect(degraded.changePercent, -35);
      final etc = _farm().coins[0];
      final fine = Device(
          coin: etc,
          worker: etc.stats.workers.firstWhere((w) => w.name == 'a-rig-01'));
      expect(fine.health, DeviceHealth.healthy);
    });

    test('hashrate stays per coin, never summed across algorithms', () {
      final hashrates = DeviceSummary.of(_farm()).hashrates;
      expect(hashrates.map((h) => h.label), ['ETC', 'KAS']);
      expect(hashrates[0].hashrate, 412e6); // offline isn't counted
      expect(hashrates[1].hashrate, 1.3e12);
    });
  });

  testWidgets('list shows offline, then degraded, then healthy',
      (tester) async {
    await pumpDeviceFarm(tester);

    expect(find.text('3 of 5 online'), findsOneWidget);
    expect(find.text('2 offline'), findsOneWidget);
    expect(find.text('ETC 412 MH/s'), findsOneWidget);
    expect(find.text('KAS 1.30 TH/s'), findsOneWidget);
    expect(find.text('KAS · last share 23 min ago'), findsOneWidget);
    expect(find.text('KAS · hashrate −35% vs 24 h average'), findsOneWidget);
    expect(find.textContaining('Updated'), findsOneWidget);

    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(top('z-rig-09'), lessThan(top('rig-07')));
    expect(top('rig-07'), lessThan(top('rig-04')));
    expect(top('rig-04'), lessThan(top('a-rig-01')));
    expect(top('a-rig-01'), lessThan(top('b-rig-02')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('each row is one VoiceOver phrase with its status',
      (tester) async {
    final handle = tester.ensureSemantics();
    await pumpDeviceFarm(tester);

    expect(find.bySemanticsLabel('rig-07, KAS, offline, last share 23 min ago'),
        findsOneWidget);
    expect(
        find.bySemanticsLabel('rig-04, KAS, hashrate dropped, 1.30 TH/s, '
            'hashrate −35% vs 24 h average'),
        findsOneWidget);
    expect(find.bySemanticsLabel('a-rig-01, ETC, online, 214 MH/s'),
        findsOneWidget);
    // The online/offline bar is visible (not collapsed to 0 height).
    expect(
        tester.getSize(find.bySemanticsLabel('3 online, 2 offline')).height, 8);
    handle.dispose();
  });

  testWidgets('tab badge counts offline devices and is announced',
      (tester) async {
    final handle = tester.ensureSemantics();
    await pumpDeviceFarm(tester, location: '/');

    expect(find.descendant(of: find.byType(Badge), matching: find.text('2')),
        findsOneWidget);
    expect(tester.getSemantics(find.bySemanticsLabel('Workers, 2 offline')),
        isSemantics(isButton: true));
    handle.dispose();
  });

  testWidgets('the shell has four tabs and opens Workers', (tester) async {
    await pumpDeviceFarm(tester, location: '/');
    expect(find.byType(WorkersPage), findsNothing);

    // Tab bar: Portfolio · Workers · Pool · Settings.
    for (final label in ['Portfolio', 'Workers', 'Pool', 'Settings']) {
      expect(find.bySemanticsLabel(RegExp('^$label')), findsWidgets);
    }
    await tester.tap(find.byIcon(CupertinoIcons.desktopcomputer));
    await tester.pumpAndSettle();
    expect(find.byType(WorkersPage), findsOneWidget);
  });

  testWidgets('tapping a device opens its coin on Workers, back returns',
      (tester) async {
    await pumpDeviceFarm(tester);
    await tester.tap(find.text('rig-07'));
    await tester.pumpAndSettle();

    expect(tester.widget<SegmentedTabs>(find.byType(SegmentedTabs)).index, 1);
    // Coin opened inside the tab: the tab bar stays, "back" returns to the list.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(WorkersPage), findsOneWidget);
    expect(find.byType(DeviceRow), findsWidgets);
  });

  testWidgets('wallet without devices: a calm empty state', (tester) async {
    await pumpApp(tester, location: '/workers', size: const Size(393, 852));
    expect(find.text('No workers yet'), findsOneWidget);
    expect(find.byType(DeviceRow), findsNothing);
    expect(find.descendant(of: find.byType(Badge), matching: find.text('0')),
        findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.5, 2.0]) {
    testWidgets('large text x$scale at 320pt does not overflow',
        (tester) async {
      await pumpDeviceFarm(tester, size: const Size(320, 640), textScale: scale);
      expect(find.text('3 of 5 online'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('b-rig-02'), 200,
          scrollable: find.byType(Scrollable).first);
      expect(tester.takeException(), isNull);
    });
  }
}
