import 'package:wallet/core/error_reporter.dart';
import 'package:wallet/data/k1pool_repository.dart';
import 'package:wallet/data/mining_repository.dart';
import 'package:wallet/demo/demo_portfolio.dart';
import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/model/portfolio.dart';

/// Demo mode: a wallet with sample data, but live prices and rates
/// when the API is reachable. The «Пул» (Pool) tab shows real pool data.
class DemoRepository implements MiningRepository {
  DemoRepository(this._live);

  final K1PoolRepository _live;

  @override
  // Demo data is built in: no pool selection needed.
  Future<Portfolio> loadPortfolio(String walletId,
      {Set<String>? onlyPools}) async {
    var market = const MarketData(poolNames: {}, prices: {}, rates: {});
    try {
      market = await _live.loadMarket();
    } catch (e, stack) {
      // Without a network the demo runs on built-in prices and rates.
      ErrorReporter.report(e, stack, area: 'demo');
    }
    return buildDemoPortfolio(
        now: DateTime.now(), prices: market.prices, rates: market.rates);
  }

  @override
  Future<PoolStats> loadPool(String poolId) => _live.loadPool(poolId);
}
