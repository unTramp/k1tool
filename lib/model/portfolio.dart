import 'package:wallet/model/miner_stats.dart';

/// A single coin (pool) in the miner's portfolio.
class CoinStats {
  const CoinStats({
    required this.poolId,
    required this.name,
    required this.stats,
    this.raw,
  });

  /// Pool identifier in the API: `kaspa`, `etcsolo`, …
  final String poolId;
  final String name;
  final MinerStats stats;

  /// Raw `/miner` response, for the on-device cache (see PortfolioCache).
  final Map<String, dynamic>? raw;

  String get symbol => stats.pool.symbol;
  double get priceUsd => stats.pool.priceUsd;
  bool get isSolo => poolId.endsWith('solo');

  /// Coin amount in USD at the current price.
  double toUsd(double coins) => coins * priceUsd;

  /// Payable balance (= pending) in USD: sorting and portfolio totals.
  double get balanceUsd => toUsd(stats.balance);
  double get pendingUsd => toUsd(stats.pending);
  double get immatureUsd => toUsd(stats.immature);
  double get paidUsd => toUsd(stats.paid);
  double get estimatedDailyUsd => toUsd(stats.coinsPerDay);
  double rewardUsd(RewardPeriod period) => toUsd(stats.rewards[period] ?? 0);
}

class Portfolio {
  const Portfolio({
    required this.walletId,
    required this.coins,
    required this.rates,
    required this.loadedAt,
    this.failedPools = const {},
    this.redirectedPools = const {},
    this.staleCoins = const {},
    this.failuresChecked = false,
    this.checkedPools = 0,
  });

  final String walletId;

  /// Sorted by balance value, descending.
  final List<CoinStats> coins;

  /// Exchange rates relative to USD (`usd` = 1).
  final Map<String, double> rates;
  final DateTime loadedAt;

  /// Pools whose request failed this time (network, server error,
  /// unrecognized response). Such coins can't be treated as "inactive".
  final Set<String> failedPools;

  /// Pools that redirected to their own page instead of returning data:
  /// that's how `btc` answers for wallets it doesn't know. On its own it
  /// means "nothing for this wallet"; but if the coin was there last time,
  /// [withStaleFrom] treats the pool as down and keeps the coin's old data.
  final Set<String> redirectedPools;

  /// Coins shown with data from the previous load: their request failed.
  final Set<String> staleCoins;

  /// [failedPools] were checked against the previous load ([withStaleFrom]):
  /// we know which of them hold coins for the wallet (those are in [staleCoins]).
  final bool failuresChecked;

  /// How many pools were queried.
  final int checkedPools;

  /// Some of the user's coins are shown with stale data. Failures of pools
  /// where the wallet has nothing don't count: e.g. `btc` returns 500 for
  /// any `Kr…` address, and the banner would be shown to everyone, always.
  bool get isPartial => staleCoins.isNotEmpty;

  /// Most pools couldn't be queried: a network or pool outage, not
  /// "the wallet has no activity".
  bool get mostlyFailed =>
      checkedPools > 0 && failedPools.length * 2 > checkedPools;

  /// The failure affected the wallet's coins: a pool where it has a coin is
  /// down, or it's unknown whether it has one (nothing to compare with on the
  /// first load). Pools where the wallet surely has nothing don't count.
  bool get failuresAffectWallet =>
      failedPools.isNotEmpty && (!failuresChecked || staleCoins.isNotEmpty);

  /// Coins whose request just failed are taken from [previous], so a coin
  /// doesn't silently disappear and the total doesn't drop due to the network.
  /// A pool in [redirectedPools] that had a coin in [previous] also counts as down.
  Portfolio withStaleFrom(Portfolio? previous) {
    if (previous == null) return this;
    final failed = {
      ...failedPools,
      for (final poolId in redirectedPools)
        if (previous.coin(poolId) != null && coin(poolId) == null) poolId,
    };
    final carried = [
      for (final coin in previous.coins)
        if (failed.contains(coin.poolId) && this.coin(coin.poolId) == null)
          coin,
    ];
    return Portfolio(
      walletId: walletId,
      coins: [...coins, ...carried]
        ..sort((a, b) => b.balanceUsd.compareTo(a.balanceUsd)),
      rates: rates,
      loadedAt: loadedAt,
      failedPools: failed,
      redirectedPools: redirectedPools.difference(failed),
      staleCoins: {for (final coin in carried) coin.poolId},
      failuresChecked: true,
      checkedPools: checkedPools,
    );
  }

  double get balanceUsd => coins.fold(0, (sum, c) => sum + c.balanceUsd);

  double rewardUsd(RewardPeriod period) =>
      coins.fold(0, (sum, c) => sum + c.rewardUsd(period));

  int get workersOnline =>
      coins.fold(0, (sum, c) => sum + c.stats.workersOnline);

  int get workersTotal =>
      coins.fold(0, (sum, c) => sum + c.stats.workersTotal);

  /// Daily income in USD, summed across all coins.
  List<DailyReward> get dailyRewardsUsd {
    final byDay = <DateTime, double>{};
    for (final coin in coins) {
      for (final day in coin.stats.dailyRewards) {
        byDay[day.day] = (byDay[day.day] ?? 0) + day.amount * coin.priceUsd;
      }
    }
    final days = byDay.keys.toList()..sort();
    return [for (final day in days) DailyReward(day, byDay[day]!)];
  }

  CoinStats? coin(String poolId) {
    for (final coin in coins) {
      if (coin.poolId == poolId) return coin;
    }
    return null;
  }
}

/// Pool directory and exchange rates from `GET /api/pools`.
class MarketData {
  const MarketData({
    required this.poolNames,
    required this.prices,
    required this.rates,
  });

  /// `pool` → coin name: `kaspa` → `Kaspa`.
  final Map<String, String> poolNames;

  /// `pool` → USD price (`priceUSD`); positive values only.
  final Map<String, double> prices;

  /// Exchange rates relative to USD (`usd` = 1).
  final Map<String, double> rates;

  factory MarketData.fromJson(Map<String, dynamic> json) {
    final pools = [
      for (final pool in (json['pools'] as List? ?? const []))
        if (pool is Map && pool['pool'] is String) pool,
    ];
    final rawRates = json['rates'];
    return MarketData(
      poolNames: {
        for (final pool in pools)
          pool['pool'] as String: pool['name'] as String? ?? pool['pool'] as String,
      },
      prices: {
        for (final pool in pools)
          if (parseDouble(pool['priceUSD']) > 0)
            pool['pool'] as String: parseDouble(pool['priceUSD']),
      },
      rates: {
        if (rawRates is Map)
          for (final entry in rawRates.entries)
            entry.key as String: parseDouble(entry.value),
      }..putIfAbsent('usd', () => 1),
    );
  }
}
