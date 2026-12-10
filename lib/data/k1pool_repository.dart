import 'package:dio/dio.dart';
import 'package:wallet/core/api.dart';
import 'package:wallet/core/async.dart';
import 'package:wallet/core/error_reporter.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/data/mining_repository.dart';

/// Real data from the public k1pool API.
class K1PoolRepository implements MiningRepository {
  K1PoolRepository._();

  static final instance = K1PoolRepository._();

  /// Concurrent `/miner` requests during a full scan (~35 pools): the pool
  /// doesn't get a burst at once, and a slow response doesn't block the rest.
  static const maxParallel = 8;

  final Dio _dio = Dio(BaseOptions(
    baseUrl: basePoolUrl,
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 30),
  ));

  @override
  Future<Portfolio> loadPortfolio(String walletId,
      {Set<String>? onlyPools}) async {
    // `/pools` is always needed: prices and rates. Pools: all or the wallet's.
    final market = await loadMarket();
    final pools = market.poolNames.entries
        .where((pool) => onlyPools == null || onlyPools.contains(pool.key));
    final results = await mapLimited(pools.toList(), maxParallel,
        (pool) => _loadCoin(pool.key, pool.value, walletId));
    final active = [
      for (final r in results)
        if (r.coin != null) r.coin!,
    ]..sort((a, b) => b.balanceUsd.compareTo(a.balanceUsd));

    return Portfolio(
      walletId: walletId,
      coins: active,
      rates: market.rates,
      loadedAt: DateTime.now(),
      failedPools: {
        for (final r in results)
          if (r.outcome == _Outcome.failed) r.poolId,
      },
      redirectedPools: {
        for (final r in results)
          if (r.outcome == _Outcome.redirected) r.poolId,
      },
      checkedPools: results.length,
    );
  }

  /// Pool list, prices and exchange rates. Throws without a network.
  Future<MarketData> loadMarket() async {
    final response = await _dio.get<Map<String, dynamic>>('/pools');
    return MarketData.fromJson(response.data ?? const {});
  }

  @override
  Future<PoolStats> loadPool(String poolId) async {
    final responses = await Future.wait([
      _dio.get<Map<String, dynamic>>('/stats/$poolId'),
      _dio.get<Map<String, dynamic>>('/blocks/$poolId'),
      _dio.get<Map<String, dynamic>>('/dashboard/$poolId'),
    ]);
    return PoolStats.fromJson(
      poolId: poolId,
      stats: responses[0].data ?? const {},
      blocks: responses[1].data?['blocks'] as Map<String, dynamic>? ?? const {},
      dashboard:
          responses[2].data?['dashboard'] as Map<String, dynamic>? ?? const {},
    );
  }

  /// Coin for a pool: active (`coin`), inactive, request failed, or the pool
  /// redirected to its own page instead of data (see [Portfolio.redirectedPools]).
  Future<({String poolId, CoinStats? coin, _Outcome outcome})> _loadCoin(
      String poolId, String name, String walletId) async {
    try {
      // Don't follow the redirect: it's the pool's HTML page (~70 KB), not data.
      final response = await _withRetry(() => _dio.get<dynamic>(
          '/miner/$poolId/$walletId',
          options: Options(
            followRedirects: false,
            validateStatus: (status) =>
                status != null && status >= 200 && status < 400,
          )));
      if (isRedirectToPoolPage(response, poolId)) {
        return (poolId: poolId, coin: null, outcome: _Outcome.redirected);
      }
      final json = response.data;
      if (json is Map<String, dynamic> &&
          json['miner'] is Map<String, dynamic> &&
          json['pool'] is Map<String, dynamic>) {
        final active =
            MinerStats.isActive(json['miner'] as Map<String, dynamic>);
        return (
          poolId: poolId,
          coin: active
              ? CoinStats(
                  poolId: poolId,
                  name: name,
                  stats: MinerStats.fromJson(json),
                  raw: json)
              : null,
          outcome: _Outcome.answered,
        );
      }
      // The pool returns `[]` when there's no data for the wallet; not an error.
      if (json is List) {
        return (poolId: poolId, coin: null, outcome: _Outcome.answered);
      }
      throw FormatException(
          'Unexpected /miner response', json.runtimeType.toString());
    } catch (e, stack) {
      ErrorReporter.report(e, stack, area: 'miner', tags: {'pool': poolId});
      return (poolId: poolId, coin: null, outcome: _Outcome.failed);
    }
  }

  /// The response is a redirect to the same pool's page (`/pool/<pool>`). Since
  /// December 2026, `/miner/btc/<wallet>` answers this way for any address
  /// the pool doesn't know (checked with public addresses and a junk string);
  /// the wallet page on the website fetches data with the same request. Other
  /// redirects are still an error.
  static bool isRedirectToPoolPage(Response<dynamic> response, String poolId) {
    final status = response.statusCode ?? 0;
    if (status < 300 || status >= 400) return false;
    final location = response.headers.value('location');
    if (location == null) return false;
    final path = Uri.tryParse(location)?.path ?? '';
    return path == '/pool/$poolId' || path == '/pool/$poolId/';
  }

  /// One retry on a dropped connection or 5xx: a one-off failure shouldn't
  /// mark a coin as stale. 4xx and format errors aren't retried.
  Future<T> _withRetry<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      final status = e.response?.statusCode ?? 0;
      // No retry on timeouts: they're long already, a retry would drag the scan.
      final transient = e.type == DioExceptionType.connectionError ||
          (e.type == DioExceptionType.badResponse && status >= 500);
      if (!transient) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return request();
    }
  }
}

enum _Outcome { answered, failed, redirected }
