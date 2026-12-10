import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/model/portfolio.dart';

abstract class MiningRepository {
  /// Loads wallet statistics. [onlyPools]: poll only these
  /// pools (where the wallet already has coins); `null`: all pools in `/pools`.
  /// Throws if the pool list is unavailable.
  Future<Portfolio> loadPortfolio(String walletId, {Set<String>? onlyPools});

  /// Pool and network stats for the «Пул» tab.
  Future<PoolStats> loadPool(String poolId);
}
