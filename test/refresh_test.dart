import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/data/mining_repository.dart';
import 'package:wallet/data/portfolio_cache.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/pool/cubit/pool_cubit.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';

import 'support/fake_app.dart' show poolFixture;

Map<String, dynamic> _json(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync())
        as Map<String, dynamic>;

CoinStats _coin(String poolId, String fixture) {
  final json = _json(fixture);
  return CoinStats(
      poolId: poolId,
      name: poolId,
      stats: MinerStats.fromJson(json),
      raw: json);
}

Portfolio _portfolio({DateTime? loadedAt}) => Portfolio(
      walletId: 'KrTest',
      coins: [
        _coin('etc', 'miner_etc_rewards.json'),
        _coin('kaspa', 'miner_kaspa_no_workers.json'),
      ],
      rates: const {'usd': 1, 'rub': 84.5},
      loadedAt: loadedAt ?? DateTime(2026, 9, 28, 12),
      checkedPools: 36,
    );

/// A repository that responds when the test says so: each call is
/// a separate [Completer].
class _ManualRepository implements MiningRepository {
  final calls = <Completer<Portfolio>>[];
  final poolCalls = <Completer<PoolStats>>[];

  /// `onlyPools` of each call: `null` — a full check of all pools.
  final scopes = <Set<String>?>[];

  @override
  Future<Portfolio> loadPortfolio(String walletId, {Set<String>? onlyPools}) {
    final c = Completer<Portfolio>();
    calls.add(c);
    scopes.add(onlyPools);
    return c.future;
  }

  @override
  Future<PoolStats> loadPool(String poolId) {
    final c = Completer<PoolStats>();
    poolCalls.add(c);
    return c.future;
  }
}

class _MemoryCache implements PortfolioCache {
  Map<String, dynamic>? stored;

  @override
  Future<Portfolio?> read(String walletId) async {
    final json = stored;
    if (json == null) return null;
    final portfolio = PortfolioCodec.decode(json);
    return portfolio?.walletId == walletId ? portfolio : null;
  }

  @override
  Future<void> write(Portfolio portfolio) async =>
      stored = PortfolioCodec.encode(portfolio);

  @override
  Future<void> clear() async => stored = null;
}

Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  late _ManualRepository repository;

  Future<PortfolioBloc> bloc(
      {PortfolioCache? cache, DateTime? lastFullScan}) async {
    SharedPreferences.setMockInitialValues({
      'id': 'KrTest',
      if (lastFullScan != null)
        'lastFullScan': lastFullScan.millisecondsSinceEpoch,
    });
    repository = _ManualRepository();
    return PortfolioBloc(
      repository: repository,
      preferences: await SharedPreferences.getInstance(),
      cache: cache,
    );
  }

  test('refresh completes when a failure repeats (spinner no longer hangs)',
      () async {
    final b = await bloc();
    // Data is present, then the refresh fails.
    var done = b.refresh();
    await _tick();
    repository.calls.last.complete(_portfolio());
    await done;
    done = b.refresh();
    await _tick();
    repository.calls.last.completeError(Exception('offline'));
    await done;
    expect(b.state.status, PortfolioStatus.error);

    // Repeated failure in the same state — previously the future never completed.
    done = b.refresh();
    await _tick();
    expect(b.state.refreshing, isTrue);
    repository.calls.last.completeError(Exception('offline'));
    await done.timeout(const Duration(seconds: 1));
    expect(b.state.refreshing, isFalse);
    expect(b.state.status, PortfolioStatus.error);
    expect(b.state.portfolio, isNotNull);
  });

  test('a second refresh while one is running does not start another',
      () async {
    final b = await bloc();
    final first = b.refresh();
    final second = b.refresh();
    b.add(const PortfolioRefreshRequested());
    await _tick();
    expect(repository.calls, hasLength(1));
    repository.calls.single.complete(_portfolio());
    await Future.wait([first, second]);
    expect(b.state.status, PortfolioStatus.loaded);
  });

  test('logout during a refresh stays signed out', () async {
    final b = await bloc();
    b.add(const PortfolioRefreshRequested());
    await _tick();
    b.add(const PortfolioLogoutRequested());
    await _tick();
    repository.calls.single.complete(_portfolio());
    await _tick();
    await _tick();
    expect(b.state.status, PortfolioStatus.signedOut);
    expect(b.state.portfolio, isNull);
  });

  test('resume right after a refresh does not reload', () async {
    final b = await bloc();
    final done = b.refresh();
    await _tick();
    repository.calls.single.complete(_portfolio());
    await done;
    b.add(const PortfolioResumed());
    await _tick();
    expect(repository.calls, hasLength(1));
  });

  group('cache', () {
    test('keeps the same numbers after a round trip', () {
      final original = _portfolio();
      final restored = PortfolioCodec.decode(
          jsonDecode(jsonEncode(PortfolioCodec.encode(original)))
              as Map<String, dynamic>)!;

      expect(restored.walletId, original.walletId);
      expect(restored.loadedAt, original.loadedAt);
      expect(restored.balanceUsd, original.balanceUsd);
      for (final coin in original.coins) {
        final other = restored.coin(coin.poolId)!;
        expect(other.stats.balance, coin.stats.balance);
        expect(other.stats.coinsPerDay, coin.stats.coinsPerDay);
        expect(other.balanceUsd, coin.balanceUsd);
        expect(other.stats.workers.length, coin.stats.workers.length);
      }
    });

    test('coins without the raw response (demo) are not cached', () {
      final demo = Portfolio(
        walletId: 'demo',
        coins: [
          CoinStats(
              poolId: 'etc',
              name: 'etc',
              stats: _coin('etc', 'miner_etc_rewards.json').stats),
        ],
        rates: const {'usd': 1},
        loadedAt: DateTime(2026),
      );
      expect(PortfolioCodec.encode(demo), isNull);
    });

    test('unknown format version is ignored', () {
      final json = PortfolioCodec.encode(_portfolio())!..['v'] = 99;
      expect(PortfolioCodec.decode(json), isNull);
    });

    test('cold start shows cached data at once, then fresh data', () async {
      final cache = _MemoryCache();
      await cache.write(_portfolio(loadedAt: DateTime(2026, 9, 27, 9)));
      final b = await bloc(cache: cache);

      final done = b.refresh();
      await _tick();
      await _tick();
      expect(b.state.status, PortfolioStatus.loaded);
      expect(b.state.refreshing, isTrue);
      expect(b.state.portfolio!.loadedAt, DateTime(2026, 9, 27, 9));

      repository.calls.single.complete(_portfolio());
      await done;
      expect(b.state.refreshing, isFalse);
      expect(b.state.portfolio!.loadedAt, DateTime(2026, 9, 28, 12));
      await _tick();
      expect(PortfolioCodec.decode(cache.stored!)!.loadedAt,
          DateTime(2026, 9, 28, 12));
    });

    test('logout clears the cache', () async {
      final cache = _MemoryCache();
      await cache.write(_portfolio());
      final b = await bloc(cache: cache);
      b.add(const PortfolioLogoutRequested());
      await _tick();
      await _tick();
      expect(cache.stored, isNull);
    });
  });

  test('pool: a repeated failure still shows progress and completes', () async {
    repository = _ManualRepository();
    final cubit = PoolCubit(repository);
    final states = <PoolState>[];
    final sub = cubit.stream.listen(states.add);

    final first = cubit.select('kaspa');
    await _tick();
    repository.poolCalls.last.completeError(Exception('offline'));
    await first;
    expect(cubit.state.status, PoolStatus.error);

    await _tick(); // stream delivers states asynchronously
    states.clear();
    final retry = cubit.refresh();
    final again = cubit.refresh(); // a repeated tap awaits the same request
    await _tick();
    expect(repository.poolCalls, hasLength(2));
    repository.poolCalls.last.completeError(Exception('offline'));
    await Future.wait([retry, again]);
    await _tick();
    expect(states.map((s) => s.refreshing), [true, false]);

    final ok = cubit.refresh();
    await _tick();
    repository.poolCalls.last.complete(poolFixture());
    await ok;
    expect(cubit.state.status, PoolStatus.loaded);
    await sub.cancel();
  });

  group('which pools are asked', () {
    Future<void> answer(PortfolioBloc b, Future<void> done) async {
      await _tick();
      await _tick();
      repository.calls.last.complete(_portfolio());
      await done;
    }

    test('cold start with cache and a recent full scan: only own pools',
        () async {
      final cache = _MemoryCache();
      await cache.write(_portfolio());
      final b = await bloc(
          cache: cache,
          lastFullScan: DateTime.now().subtract(const Duration(minutes: 5)));
      await answer(b, b.refresh());
      expect(repository.scopes.single, {'etc', 'kaspa'});
    });

    test('full scan older than an hour: all pools', () async {
      final cache = _MemoryCache();
      await cache.write(_portfolio());
      final b = await bloc(
          cache: cache,
          lastFullScan: DateTime.now().subtract(const Duration(hours: 2)));
      await answer(b, b.refresh());
      expect(repository.scopes.single, isNull);
    });

    test('pull-to-refresh asks all pools even right after a full scan',
        () async {
      final cache = _MemoryCache();
      await cache.write(_portfolio());
      final b = await bloc(cache: cache, lastFullScan: DateTime.now());
      await answer(b, b.refresh(full: true));
      expect(repository.scopes.single, isNull);
    });

    test('no data yet: all pools; then own pools; logout forgets the scan',
        () async {
      final b = await bloc();
      await answer(b, b.refresh());
      expect(repository.scopes.last, isNull);

      await answer(b, b.refresh());
      expect(repository.scopes.last, {'etc', 'kaspa'});

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('lastFullScan'), isNotNull);
      b.add(const PortfolioLogoutRequested());
      await _tick();
      await _tick();
      expect(prefs.getInt('lastFullScan'), isNull);
    });

    test('login always asks all pools', () async {
      final b = await bloc(lastFullScan: DateTime.now());
      b.add(const PortfolioLoginRequested('KrOther'));
      await _tick();
      expect(repository.scopes.single, isNull);
    });
  });
}
