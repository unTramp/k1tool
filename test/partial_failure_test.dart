import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/config/app_router.dart';
import 'package:wallet/data/k1pool_repository.dart';
import 'package:wallet/data/mining_repository.dart';
import 'package:wallet/main.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/pool/cubit/pool_cubit.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/settings/cubit/settings_cubit.dart';
import 'package:wallet/widgets/widgets.dart';

import 'support/fake_app.dart' show poolFixture, remoteConfigCubit;

CoinStats _coin(String poolId, String fixture) => CoinStats(
      poolId: poolId,
      name: poolId,
      stats: MinerStats.fromJson(
          jsonDecode(File('test/fixtures/$fixture').readAsStringSync())
              as Map<String, dynamic>),
    );

Portfolio _portfolio(List<CoinStats> coins,
        {Set<String> failed = const {},
        Set<String> redirected = const {},
        int checked = 10}) =>
    Portfolio(
      redirectedPools: redirected,
      walletId: 'KrTest',
      coins: coins,
      rates: const {'usd': 1},
      loadedAt: DateTime(2026, 9, 28),
      failedPools: failed,
      checkedPools: checked,
    );

/// Repository that returns predefined portfolios one after another.
class _SequenceRepository implements MiningRepository {
  _SequenceRepository(this.results);

  final List<Portfolio> results;
  var _i = 0;

  @override
  Future<Portfolio> loadPortfolio(String walletId,
          {Set<String>? onlyPools}) async =>
      results[math.min(_i++, results.length - 1)];

  @override
  Future<PoolStats> loadPool(String poolId) async => poolFixture(poolId);
}

void main() {
  final etc = _coin('etc', 'miner_etc_rewards.json');
  final kas = _coin('kaspa', 'miner_kaspa_no_workers.json');

  group('Portfolio.withStaleFrom', () {
    test('a failed coin keeps its previous data', () {
      final previous = _portfolio([etc, kas]);
      final now = _portfolio([kas], failed: {'etc'});

      final merged = now.withStaleFrom(previous);

      expect(merged.coins.map((c) => c.poolId), containsAll(['etc', 'kaspa']));
      expect(merged.staleCoins, {'etc'});
      expect(merged.isPartial, isTrue);
      expect(merged.balanceUsd, previous.balanceUsd);
    });

    test('a pool failing for everyone (like btc) is not "partial"', () {
      final previous = _portfolio([etc, kas]);
      final now = _portfolio([etc, kas], failed: {'btc'});

      final merged = now.withStaleFrom(previous);

      expect(merged.isPartial, isFalse);
      expect(merged.coins, hasLength(2));
    });

    test('failures matter for the wallet only where it has coins', () {
      final previous = _portfolio([etc, kas]);
      // Without a previous load it's unknown whether the coin was there.
      expect(_portfolio([etc, kas], failed: {'btc'}).failuresAffectWallet,
          isTrue);
      expect(
          _portfolio([etc, kas], failed: {'btc'})
              .withStaleFrom(previous)
              .failuresAffectWallet,
          isFalse);
      expect(
          _portfolio([kas], failed: {'etc'})
              .withStaleFrom(previous)
              .failuresAffectWallet,
          isTrue);
      expect(_portfolio([etc, kas]).failuresAffectWallet, isFalse);
    });

    test('a redirect is "no data" unless the wallet had a coin there', () {
      // btc redirects to the pool page for any unknown wallet.
      final now = _portfolio([etc, kas], redirected: {'btc'});
      expect(now.failedPools, isEmpty);
      final merged = now.withStaleFrom(_portfolio([etc, kas]));
      expect(merged.failedPools, isEmpty);
      expect(merged.failuresAffectWallet, isFalse);

      // The coin was there: don't drop it silently, keep the stale data.
      final lost = _portfolio([kas], redirected: {'etc'})
          .withStaleFrom(_portfolio([etc, kas]));
      expect(lost.failedPools, {'etc'});
      expect(lost.staleCoins, {'etc'});
      expect(lost.coin('etc'), isNotNull);
      expect(lost.failuresAffectWallet, isTrue);
    });

    test('only a redirect to the pool own page counts', () {
      Response<dynamic> redirect(String? location, {int status = 302}) =>
          Response(
            requestOptions: RequestOptions(path: '/miner/btc/x'),
            statusCode: status,
            headers: Headers.fromMap({
              if (location != null) 'location': [location],
            }),
          );
      bool check(Response<dynamic> r) =>
          K1PoolRepository.isRedirectToPoolPage(r, 'btc');

      expect(check(redirect('https://ru.k1pool.com/pool/btc')), isTrue);
      expect(check(redirect('/pool/btc')), isTrue);
      expect(check(redirect('/pool/btc', status: 301)), isTrue);
      expect(check(redirect('/pool/kaspa')), isFalse);
      expect(check(redirect('/login')), isFalse);
      expect(check(redirect(null)), isFalse);
      expect(check(redirect('/pool/btc', status: 200)), isFalse);
    });

    test('mostlyFailed only when more than half of pools failed', () {
      expect(
          _portfolio([], failed: {'btc'}, checked: 36).mostlyFailed, isFalse);
      expect(
          _portfolio([],
                  failed: {for (var i = 0; i < 20; i++) 'p$i'}, checked: 36)
              .mostlyFailed,
          isTrue);
    });
  });

  group('PortfolioBloc', () {
    Future<PortfolioBloc> bloc(List<Portfolio> results) async {
      SharedPreferences.setMockInitialValues({'id': 'KrTest'});
      return PortfolioBloc(
        repository: _SequenceRepository(results),
        preferences: await SharedPreferences.getInstance(),
      );
    }

    test('refresh with a failed coin keeps it (stale) instead of dropping',
        () async {
      final b = await bloc([
        _portfolio([etc, kas]),
        _portfolio([kas], failed: {'etc'}),
      ]);
      b.add(const PortfolioRefreshRequested());
      await b.stream.firstWhere((s) => s.status == PortfolioStatus.loaded);
      b.add(const PortfolioRefreshRequested());
      final state =
          await b.stream.firstWhere((s) => s.portfolio?.isPartial ?? false);

      expect(state.status, PortfolioStatus.loaded);
      expect(state.portfolio!.coin('etc'), isNotNull);
    });

    test('nothing loaded because pools failed → error, not "no activity"',
        () async {
      final b = await bloc([
        _portfolio([],
            failed: {for (var i = 0; i < 30; i++) 'p$i'}, checked: 36),
      ]);
      b.add(const PortfolioRefreshRequested());
      final state =
          await b.stream.firstWhere((s) => s.status != PortfolioStatus.loading);
      expect(state.status, PortfolioStatus.error);
    });

    test('really no activity → empty', () async {
      final b = await bloc([
        _portfolio([], failed: {'btc'}, checked: 36)
      ]);
      b.add(const PortfolioRefreshRequested());
      final state =
          await b.stream.firstWhere((s) => s.status != PortfolioStatus.loading);
      expect(state.status, PortfolioStatus.empty);
    });
  });

  testWidgets('Portfolio shows the partial-refresh banner with the coin',
      (tester) async {
    CoinAvatar.loadNetworkImages = false;
    SharedPreferences.setMockInitialValues({'id': 'KrTest'});
    final prefs = await SharedPreferences.getInstance();
    final repository = _SequenceRepository([
      _portfolio([etc, kas]),
      _portfolio([kas], failed: {'etc'}),
    ]);
    final portfolio = PortfolioBloc(repository: repository, preferences: prefs)
      ..add(const PortfolioRefreshRequested());

    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider.value(value: portfolio),
        BlocProvider(create: (_) => SettingsCubit(prefs)),
        BlocProvider(create: (_) => PoolCubit(repository)),
        BlocProvider(create: (_) => remoteConfigCubit(prefs)),
      ],
      child: MyApp(router: createRouter('/')),
    ));
    await tester.pumpAndSettle();
    portfolio.add(const PortfolioRefreshRequested());
    await tester.pumpAndSettle();

    expect(find.text("Some coins didn't refresh"), findsOneWidget);
    expect(find.text('ETC'), findsWidgets); // the coin is still there
    expect(tester.takeException(), isNull);
  });
}
