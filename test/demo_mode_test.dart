import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/config/app_router.dart';
import 'package:wallet/data/app_repository.dart';
import 'package:wallet/data/k1pool_repository.dart';
import 'package:wallet/demo/demo_portfolio.dart';
import 'package:wallet/demo/demo_repository.dart';
import 'package:wallet/main.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/pool/cubit/pool_cubit.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/settings/cubit/settings_cubit.dart';
import 'package:wallet/widgets/widgets.dart';

import 'support/fake_app.dart' show FakeConfigSource, remoteConfigCubit;

void main() {
  group('buildDemoPortfolio', () {
    final now = DateTime(2026, 9, 28, 14, 30);

    test('has several active coins with plausible values', () {
      final portfolio = buildDemoPortfolio(now: now);

      expect(portfolio.walletId, demoWalletId);
      expect(portfolio.coins.map((c) => c.symbol),
          containsAll(['KAS', 'ETC', 'ETHW', 'ERG', 'OCTA']));
      expect(portfolio.balanceUsd, greaterThan(0));
      expect(portfolio.rewardUsd(RewardPeriod.day), greaterThan(0));
      expect(portfolio.workersOnline, greaterThan(0));
      expect(portfolio.rates['rub'], greaterThan(0));

      // Balance per the original formula: pendingBalance.
      final kas = portfolio.coin('kaspa')!;
      expect(kas.stats.balance, 1284.53812);
      expect(kas.stats.coinsPerDay, 96.42);
      expect(kas.stats.dailyRewards, hasLength(30));

      // One offline worker, to showcase that state.
      final etc = portfolio.coin('etc')!;
      expect(etc.stats.workers.where((w) => w.offline), hasLength(1));
    });

    test('uses live prices and rates when given', () {
      final portfolio = buildDemoPortfolio(
        now: now,
        prices: {'kaspa': 0.1},
        rates: {'usd': 1, 'rub': 100},
      );
      expect(portfolio.coin('kaspa')!.priceUsd, 0.1);
      expect(portfolio.rates['rub'], 100);
    });

    test('numbers are stable within a day', () {
      final a = buildDemoPortfolio(now: now);
      final b = buildDemoPortfolio(now: now.add(const Duration(minutes: 5)));
      expect(b.coin('kaspa')!.stats.dailyRewards.first.amount,
          a.coin('kaspa')!.stats.dailyRewards.first.amount);
    });
  });

  testWidgets('try demo mode from login, then exit', (tester) async {
    CoinAvatar.loadNetworkImages = false;
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    // The real repository wiring: there's no network in tests, so demo uses
    // built-in prices and rates.
    final live = K1PoolRepository.instance;
    final repository = AppRepository(live: live, demo: DemoRepository(live));
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider(
            create: (_) =>
                PortfolioBloc(repository: repository, preferences: prefs)),
        BlocProvider(create: (_) => SettingsCubit(prefs)),
        BlocProvider(create: (_) => PoolCubit(repository)),
        BlocProvider(create: (_) => remoteConfigCubit(prefs)),
      ],
      child: MyApp(router: createRouter('/login')),
    ));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Try demo mode'));
    await tester.tap(find.text('Try demo mode'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pumpAndSettle();

    expect(find.text('Portfolio'), findsWidgets); // title and tab
    expect(find.text('DEMO'), findsOneWidget);
    // KAS appears in the status row (hashrate) and in upcoming payouts.
    expect(find.textContaining('KAS'), findsWidgets);
    expect(prefs.getString('id'), demoWalletId);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Demo wallet'), findsOneWidget);

    // Sign out is at the bottom of the lazy list, below «О разработчике»
    // (About the developer). Scrolling stops as soon as the row is visible
    // (it may be under the tab bar), so scroll further to make the tap land on it.
    await tester.scrollUntilVisible(find.text('Exit demo mode'), 200,
        scrollable: find
            .descendant(
                of: find.byType(SettingsPage),
                matching: find.byType(Scrollable))
            .first);
    await tester.ensureVisible(find.text('Exit demo mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exit demo mode'));
    await tester.pumpAndSettle();
    expect(find.text('Try demo mode'), findsOneWidget);
    expect(prefs.getString('id'), isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('soft update banner shows in demo mode', (tester) async {
    CoinAvatar.loadNetworkImages = false;
    SharedPreferences.setMockInitialValues({'id': demoWalletId});
    final prefs = await SharedPreferences.getInstance();
    final live = K1PoolRepository.instance;
    final repository = AppRepository(live: live, demo: DemoRepository(live));
    final portfolio = PortfolioBloc(repository: repository, preferences: prefs)
      ..add(const PortfolioRefreshRequested());
    final updates = remoteConfigCubit(prefs,
        source: FakeConfigSource({
          'ios': {'min_build': 200, 'latest_build': 201, 'store_url': ''},
        }));
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider.value(value: portfolio),
        BlocProvider(create: (_) => SettingsCubit(prefs)),
        BlocProvider(create: (_) => PoolCubit(repository)),
        BlocProvider.value(value: updates),
      ],
      child: MyApp(router: createRouter('/')),
    ));
    await tester.runAsync(() async {
      await updates.check();
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pumpAndSettle();

    expect(find.text('DEMO'), findsOneWidget);
    expect(find.text('A new version is available'), findsOneWidget);
  });
}
