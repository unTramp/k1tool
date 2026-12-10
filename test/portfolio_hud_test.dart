// Portfolio HUD: farm status, offline-device alert, data freshness,
// small-wallet mode, accessibility and auto-refresh.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/config/app_router.dart';
import 'package:wallet/data/mining_repository.dart';
import 'package:wallet/l10n/gen/app_localizations.dart';
import 'package:wallet/main.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/pool/cubit/pool_cubit.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/portfolio/portfolio_hud.dart';
import 'package:wallet/portfolio/portfolio_page.dart';
import 'package:wallet/remote_config/promo_banner.dart';
import 'package:wallet/settings/cubit/settings_cubit.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/widgets.dart';
import 'package:wallet/workers/workers_page.dart';

import 'support/fake_app.dart';

PoolInfo _pool(String symbol) => PoolInfo(
      symbol: symbol,
      priceUsd: 1,
      change24h: 0,
      coinMul: 1,
      fee: 1,
      poolHashrateStr: '-',
      minersTotal: 0,
      rewardType: 'PPLNS',
      explorerTx: '',
      explorerAddr: '',
    );

WorkerStat _worker(String name, double hashrate,
        {bool offline = false, DateTime? lastBeat}) =>
    WorkerStat(
      name: name,
      hashrate: offline ? 0 : hashrate,
      hashrate24h: hashrate,
      offline: offline,
      lastBeat: lastBeat,
    );

/// A coin priced at $1: coin amounts equal dollar amounts.
CoinStats _coin(
  String symbol, {
  List<WorkerStat> workers = const [],
  double pending = 100,
  double day = 10,
  double yesterday = 8,
  double week = 70,
  double threshold = 0,
  double coinsPerDay = 0,
}) {
  final today = DateTime.now();
  return CoinStats(
    poolId: symbol.toLowerCase(),
    name: symbol,
    stats: MinerStats(
      pending: pending,
      immature: 0,
      coinsPerDay: coinsPerDay,
      paid: 0,
      workersOnline: workers.where((w) => !w.offline).length,
      workersTotal: workers.length,
      workers: workers,
      curHashrateStr: '-',
      avgHashrateStr: '-',
      dayHashrateStr: '-',
      rewards: {
        RewardPeriod.day: day,
        RewardPeriod.yesterday: yesterday,
        RewardPeriod.week: week,
        RewardPeriod.month: week * 4,
      },
      dailyRewards: [
        for (var i = 10; i > 0; i--)
          DailyReward(
              DateTime.utc(today.year, today.month, today.day - i), day),
      ],
      recentRewards: const [],
      hashrateChart: const [],
      pool: _pool(symbol),
      payoutThreshold: threshold,
    ),
  );
}

Portfolio _portfolio(List<CoinStats> coins, {Duration age = Duration.zero}) =>
    Portfolio(
      walletId: 'KrTest',
      coins: coins,
      rates: const {'usd': 1},
      loadedAt: DateTime.now().subtract(age),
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

Future<void> _pump(WidgetTester tester, Portfolio portfolio,
    {Size size = const Size(390, 844),
    double textScale = 1,
    bool shell = true}) async {
  CoinAvatar.loadNetworkImages = false;
  PromoBanner.loadNetworkImages = false;
  SharedPreferences.setMockInitialValues({'id': 'KrTest'});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final repository = _Repository(portfolio);
  await tester.pumpWidget(MultiBlocProvider(
    providers: [
      BlocProvider(
          create: (_) =>
              PortfolioBloc(repository: repository, preferences: prefs)
                ..add(const PortfolioRefreshRequested())),
      BlocProvider(create: (_) => SettingsCubit(prefs)),
      BlocProvider(create: (_) => PoolCubit(repository)),
      BlocProvider(create: (_) => remoteConfigCubit(prefs)..check()),
    ],
    // No shell, just the Portfolio screen: the tab bar is tested separately.
    child: shell
        ? MyApp(router: createRouter('/'))
        : MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('en', 'US'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en', 'US'), Locale('ru', 'RU')],
            home: const PortfolioPage(),
          ),
  ));
  await tester.pumpAndSettle();
}

final _healthy = [
  _coin('ETC', pending: 1000, workers: [
    _worker('rig-01', 214e6),
    _worker('rig-02', 198e6),
  ]),
  _coin('KAS', pending: 248.6, workers: [_worker('rig-04', 1.21e12)]),
];

void main() {
  testWidgets('all online: one quiet status line, no alert', (tester) async {
    await _pump(tester, _portfolio(_healthy, age: const Duration(seconds: 42)));

    expect(find.text('3 of 3 online · updated 40 s ago'), findsOneWidget);
    // Per-coin hashrate is on the «Аппараты» (Devices) tab, not on Portfolio.
    expect(find.textContaining('MH/s'), findsNothing);
    expect(find.byType(WorkersBadge), findsNothing);
    expect(find.textContaining('offline'), findsNothing);
    // Status as a single phrase for VoiceOver.
    expect(
        find.bySemanticsLabel('3 of 3 devices online. Updated 40 s ago'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('balance reads as one phrase; cents are not dimmed below 1 000',
      (tester) async {
    final coins = [
      _coin('ETC', pending: 1.14, week: 0, workers: [_worker('rig-01', 1e8)]),
    ];
    await _pump(tester, _portfolio(coins));

    expect(find.bySemanticsLabel(r'Total balance $1.14'), findsOneWidget);
    final context = tester.element(find.byType(Scaffold).first);
    final palette = AppPalette.of(context);
    final money = tester.widget<MoneyText>(find.byType(MoneyText).first);
    expect(money.fractionColor, palette.textPrimary);
  });

  testWidgets('earnings show the change vs yesterday', (tester) async {
    await _pump(tester, _portfolio(_healthy));
    // 24 h: 20, yesterday: 16 → +25%.
    expect(find.text('▲ 25.0% vs yesterday'), findsOneWidget);
    expect(find.text('Income · 30 d'), findsOneWidget);
  });

  testWidgets('some offline: alert row opens the Workers tab',
      (tester) async {
    final coins = [
      _coin('ETC', workers: [
        _worker('rig-01', 214e6),
        _worker('rig-07', 198e6,
            offline: true,
            lastBeat: DateTime.now().subtract(const Duration(minutes: 23))),
      ]),
    ];
    await _pump(tester, _portfolio(coins));

    expect(find.text('1 of 2 online · updated just now'), findsOneWidget);
    expect(find.text('rig-07 offline for 23 min'), findsOneWidget);

    await tester.tap(find.text('rig-07 offline for 23 min'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkersPage), findsOneWidget);
  });

  testWidgets('all offline: red state and a count in the alert',
      (tester) async {
    final coins = [
      _coin('ETC', workers: [
        _worker('rig-01', 1e8, offline: true),
        _worker('rig-02', 1e8, offline: true),
      ]),
    ];
    await _pump(tester, _portfolio(coins));
    expect(find.text('0 of 2 online · updated just now'), findsOneWidget);
    expect(find.text('2 devices offline'), findsOneWidget);
  });

  testWidgets('no devices: a distinct empty state, no alert', (tester) async {
    await _pump(tester, _portfolio([_coin('ETC')]));

    expect(find.text('No devices · updated just now'), findsOneWidget);
    expect(find.text('Workers 0'), findsNothing);
    expect(find.textContaining('offline'), findsNothing);
  });

  testWidgets('stale data is flagged', (tester) async {
    await _pump(tester, _portfolio(_healthy, age: const Duration(hours: 3)));
    expect(find.text('3 of 3 online · data out of date · 3 h ago'), findsOneWidget);
  });

  testWidgets('small wallet: daily income headline and upcoming payouts',
      (tester) async {
    final coins = [
      _coin('OCTA',
          pending: 0.97,
          day: 0.004,
          week: 1.89,
          threshold: 1,
          coinsPerDay: 0.01,
          workers: [_worker('rig-01', 1e8)]),
      _coin('KAS',
          pending: 0.17,
          day: 0.001,
          week: 0,
          threshold: 20,
          coinsPerDay: 0.2,
          workers: [_worker('rig-02', 1e12)]),
    ];
    await _pump(tester, _portfolio(coins));

    expect(find.text('Daily income · 7-day average'), findsOneWidget);
    expect(find.text(r'≈ $0.27'), findsOneWidget);
    expect(find.text(r'≈ $8.10 a month'), findsOneWidget);
    expect(find.text(r'Balance $1.14'), findsOneWidget);
    expect(find.text('Upcoming payouts'), findsOneWidget);
    // OCTA is closer to payout, so it comes first.
    expect(find.text('OCTA  0.97 of 1'), findsOneWidget);
    expect(find.text('in ≈ 3 d'), findsOneWidget);
    final octa = tester.getTopLeft(find.text('OCTA  0.97 of 1'));
    final kas = tester.getTopLeft(find.text('KAS  0.17 of 20'));
    expect(octa.dy < kas.dy, isTrue);
  });

  for (final width in [320.0, 390.0, 430.0]) {
    testWidgets('small wallet at ${width}pt: "30 days" sits at the right edge',
        (tester) async {
      final coins = [
        _coin('OCTA',
            pending: 0.97,
            day: 0.004,
            week: 1.89,
            threshold: 1,
            coinsPerDay: 0.01,
            workers: [_worker('rig-01', 1e8)]),
      ];
      await _pump(tester, _portfolio(coins), size: Size(width, 844));
      expect(tester.takeException(), isNull);

      final label = find.text('30 days');
      expect(label, findsOneWidget);
      final card = find
          .ancestor(of: label, matching: find.byType(AppSurface))
          .first;
      final cardRight = tester.getTopRight(card).dx;
      // Only the card's inner padding on the right; estimate at the left edge.
      expect(cardRight - tester.getTopRight(label).dx,
          moreOrLessEquals(AppSpacing.xl, epsilon: 1));
      final estimate = find.text(r'≈ $8.10 a month');
      expect(tester.getTopLeft(estimate).dx - tester.getTopLeft(card).dx,
          moreOrLessEquals(AppSpacing.xl, epsilon: 1));
    });
  }

  for (final scale in [1.5, 2.0]) {
    testWidgets('large text ×$scale at 320pt does not overflow',
        (tester) async {
      final coins = [
        _coin('ETC',
            pending: 1.14,
            day: 0.004,
            week: 1.89,
            threshold: 1,
            coinsPerDay: 0.01,
            workers: [
              _worker('rig-01', 214e6),
              _worker('rig-07', 198e6,
                  offline: true,
                  lastBeat:
                      DateTime.now().subtract(const Duration(minutes: 23))),
            ]),
        _coin('KAS', pending: 0.5, workers: [_worker('rig-04', 1.21e12)]),
      ];
      await _pump(tester, _portfolio(coins, age: const Duration(hours: 2)),
          size: const Size(320, 640), textScale: scale, shell: false);
      expect(tester.takeException(), isNull);
      // Below the first screen: payouts and the coin list aren't clipped either.
      await tester.scrollUntilVisible(find.text('Upcoming payouts'), 200);
      await tester.scrollUntilVisible(find.text('Coins'), 200);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await _pump(tester, _portfolio(_healthy),
          size: const Size(320, 640), textScale: scale, shell: false);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('auto-refresh runs only in the foreground', (tester) async {
    SharedPreferences.setMockInitialValues({'id': 'KrTest'});
    var calls = 0;
    var now = DateTime(2026, 11, 9, 12);
    final bloc = PortfolioBloc(
      repository: _CountingRepository(() {
        calls++;
        return _portfolio(_healthy);
      }),
      preferences: await SharedPreferences.getInstance(),
      clock: () => now,
    );
    addTearDown(bloc.close);

    await bloc.refresh();
    expect(calls, 1);

    bloc.setForeground(true);
    now = now.add(PortfolioBloc.autoRefreshInterval);
    await tester.pump(PortfolioBloc.autoRefreshInterval);
    await tester.pump();
    expect(calls, 2);

    // In the background the timer is stopped.
    bloc.setForeground(false);
    now = now.add(const Duration(minutes: 5));
    await tester.pump(const Duration(minutes: 5));
    expect(calls, 2);
  });

  testWidgets('pool auto-refresh: only over shown data, stops in background',
      (tester) async {
    var calls = 0;
    final cubit = PoolCubit(_CountingRepository(() => _portfolio(_healthy),
        onPool: () => calls++));
    addTearDown(cubit.close);
    await cubit.select('kaspa');
    expect(calls, 1);

    cubit.setForeground(true);
    await tester.pump(PoolCubit.autoRefreshInterval);
    await tester.pump();
    expect(calls, 2);

    cubit.setForeground(false);
    await tester.pump(const Duration(minutes: 5));
    expect(calls, 2);
  });

  test('upcoming payouts: near-zero earnings sort last, not first', () {
    final coins = [
      // Near-zero income with a large threshold: the ETA used to overflow,
      // go negative, and the coin would jump to the top.
      _coin('DUST', pending: 0, threshold: 500, coinsPerDay: 1e-18),
      _coin('KAS', pending: 10, threshold: 50, coinsPerDay: 20),
      _coin('ETC', pending: 0.05, threshold: 0.1, coinsPerDay: 0.01),
    ];

    expect(
        UpcomingPayouts.coinsWithThreshold(_portfolio(coins))
            .map((c) => c.name),
        ['KAS', 'ETC', 'DUST']);
  });

  testWidgets('upcoming payouts: near-zero earnings read "over a year"',
      (tester) async {
    await _pump(
        tester,
        _portfolio([
          _coin('DUST', pending: 0, threshold: 500, coinsPerDay: 1e-18),
        ]));

    expect(find.textContaining('over a year'), findsOneWidget);
    expect(find.textContaining('≈ 1 h'), findsNothing);
  });
}

class _CountingRepository implements MiningRepository {
  _CountingRepository(this.portfolio, {this.onPool});

  final Portfolio Function() portfolio;
  final void Function()? onPool;

  @override
  Future<Portfolio> loadPortfolio(String walletId,
          {Set<String>? onlyPools}) async =>
      portfolio();

  @override
  Future<PoolStats> loadPool(String poolId) async {
    onPool?.call();
    return poolFixture(poolId);
  }
}
