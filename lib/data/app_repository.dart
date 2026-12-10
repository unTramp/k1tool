import 'package:wallet/data/mining_repository.dart';
import 'package:wallet/demo/demo_portfolio.dart';
import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/model/portfolio.dart';

/// App repository: picks the source based on the wallet,
/// the demo wallet or real k1pool. Screens and the Bloc don't know about demo.
class AppRepository implements MiningRepository {
  const AppRepository({required this.live, required this.demo});

  final MiningRepository live;
  final MiningRepository demo;

  @override
  Future<Portfolio> loadPortfolio(String walletId,
          {Set<String>? onlyPools}) =>
      (isDemoWallet(walletId) ? demo : live)
          .loadPortfolio(walletId, onlyPools: onlyPools);

  @override
  Future<PoolStats> loadPool(String poolId) => live.loadPool(poolId);
}
