// Extreme values for layout checks: huge amounts, prices and
// hashrates, thousands of workers, long names, negative and zero amounts.
// One set for all tests: screens, formatting, widget snapshot.
import 'package:wallet/data/mining_repository.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/model/portfolio.dart';

import 'fake_app.dart' show todayNoon;

/// All edge cases in one place.
class Extreme {
  Extreme._();

  /// Rates: ruble as in the fixtures; the ruble total comes out at 12 digits.
  static const rates = {'usd': 1.0, 'rub': 84.5, 'vnd': 26000.0};

  // A coin with a huge price and balance.
  static const bigPoolId = 'etc';
  static const bigName =
      'Wrapped Ethereum Classic Proof-of-Work Mainnet Edition';

  /// The widest possible ticker: eight «W».
  static const bigSymbol = 'WWWWWWWW';
  static const bigPrice = 987654.32;
  static const bigChange = 12345.67;
  static const bigPending = 9876.5432; // ≈ $9.75B, ≈ ₽824B
  static const bigImmature = -1234.5678; // negative immature balance
  static const bigPaid = 987654.321; // ≈ $975B
  static const bigCoinsPerDay = 1234.5678;
  static const bigThreshold = 100000.0;
  static const bigBlockReward = 3.9876543;
  static const bigBlockHeight = 9876543210;
  static const bigLuck = 12345;

  /// 1000 workers, 998 online.
  static const bigWorkersTotal = 1000;
  static const bigWorkersOffline = 2;

  // A coin with a huge coin count and 9 000 workers: 10 000 in total.
  static const farmPoolId = 'kaspa';
  static const farmName = 'Kaspa';
  static const farmSymbol = 'KAS';
  static const farmPrice = 0.0474538;
  static const farmPending = 98765432.1;
  static const farmWorkers = 9000;

  // A coin with zeros and sub-cent amounts.
  static const tinyPoolId = 'tiny';
  static const tinyName = 'T';
  static const tinySymbol = 'T';
  static const tinyPrice = 0.0001;
  static const tinyPending = 0.00000012;

  static const workersTotal = bigWorkersTotal + farmWorkers;
  static const workersOnline = workersTotal - bigWorkersOffline;

  /// Long worker names: with hyphens and with no place to wrap at all.
  static const longWorkerName =
      'rig-moscow-datacenter-3-rack-17-unit-42-antminer-ks5-pro-backup';
  static const unbrokenWorkerName = 'WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW';

  /// Hashrates in H/s: worker — hundreds of PH/s, miner — hundreds of EH/s.
  static const workerHashrate = 987.65e15;
  static const minerHashrate = 987.654e18;
  static const poolHashrate = 987.654e18;
  static const networkHashrate = 98765.432e18;
  static const networkDifficulty = 1.2345e24;
  static const minersTotal = 1234567;
  static const blocksFound = 9876543210;
  static const poolBlockReward = 1234567.891;
}

DateTime _utcDay(int daysAgo) {
  final now = DateTime.now();
  return DateTime.utc(now.year, now.month, now.day - daysAgo);
}

PoolInfo _poolInfo(String symbol, double price) => PoolInfo(
      symbol: symbol,
      priceUsd: price,
      change24h: Extreme.bigChange,
      coinMul: 1,
      fee: 0.5,
      poolHashrateStr: '987.654 EH/s',
      minersTotal: Extreme.minersTotal,
      rewardType: 'PPLNS',
      explorerTx: 'https://example.com/tx/%tx%',
      explorerAddr: 'https://example.com/address/%wallet%',
      explorerBlock: 'https://example.com/block/%block%',
    );

List<WorkerStat> _bigWorkers() {
  final lastBeat = DateTime.now().subtract(const Duration(minutes: 1));
  return [
    // Offline first, as the parser sorts them.
    WorkerStat(
        name: Extreme.longWorkerName,
        hashrate: 0,
        hashrate24h: Extreme.workerHashrate,
        offline: true,
        lastBeat: DateTime.now().subtract(const Duration(days: 400))),
    WorkerStat(
        name: Extreme.unbrokenWorkerName,
        hashrate: 0,
        hashrate24h: Extreme.workerHashrate,
        offline: true,
        lastBeat: DateTime.now().subtract(const Duration(hours: 5))),
    for (var i = 1; i <= Extreme.bigWorkersTotal - 2; i++)
      WorkerStat(
          name: 'rig-${'$i'.padLeft(4, '0')}',
          hashrate: Extreme.workerHashrate * (1 + i % 7 / 10),
          hashrate24h: Extreme.workerHashrate,
          offline: false,
          lastBeat: lastBeat),
  ];
}

List<WorkerStat> _farmWorkers() {
  final lastBeat = DateTime.now().subtract(const Duration(minutes: 1));
  return [
    for (var i = 1; i <= Extreme.farmWorkers; i++)
      WorkerStat(
          name: 'farm-${'$i'.padLeft(5, '0')}',
          hashrate: Extreme.workerHashrate,
          hashrate24h: Extreme.workerHashrate * 1.2,
          offline: false,
          lastBeat: lastBeat),
  ];
}

List<HashratePoint> _hashrateChart(double base) {
  final now = DateTime.now();
  return [
    for (var i = 48; i >= 0; i--)
      HashratePoint(
          now.subtract(Duration(minutes: 30 * i)), base * (1 + (i % 5) / 10)),
  ];
}

CoinStats _bigCoin(double scale) => CoinStats(
      poolId: Extreme.bigPoolId,
      name: Extreme.bigName,
      stats: MinerStats(
        pending: Extreme.bigPending,
        immature: Extreme.bigImmature,
        coinsPerDay: Extreme.bigCoinsPerDay,
        paid: Extreme.bigPaid,
        payoutThreshold: Extreme.bigThreshold,
        workersOnline: Extreme.bigWorkersTotal - Extreme.bigWorkersOffline,
        workersTotal: Extreme.bigWorkersTotal,
        workers: _bigWorkers(),
        curHashrateStr: '987.654 EH/s',
        avgHashrateStr: '987.654 EH/s',
        dayHashrateStr: '987.654 EH/s',
        rewards: _scaled(const {
          RewardPeriod.hour: 51.4403,
          RewardPeriod.halfDay: 617.2839,
          RewardPeriod.day: 1234.5678,
          RewardPeriod.today: 617.2839,
          RewardPeriod.yesterday: 1111.1111,
          RewardPeriod.week: 8641.9746,
          RewardPeriod.month: 37037.034,
        }, scale),
        dailyRewards: [
          for (var i = 30; i >= 0; i--)
            DailyReward(_utcDay(i), 1234.5678 * scale * (1 + (i % 4) / 10)),
        ],
        recentRewards: [
          for (var i = 0; i < 25; i++)
            RewardEntry(
              time: DateTime.now().subtract(Duration(minutes: 7 * i)),
              blockHeight: Extreme.bigBlockHeight - i,
              amount: Extreme.bigBlockReward,
              luck: Extreme.bigLuck,
            ),
        ],
        hashrateChart: _hashrateChart(Extreme.minerHashrate),
        pool: _poolInfo(Extreme.bigSymbol, Extreme.bigPrice),
      ),
    );

CoinStats _farmCoin(double scale) => CoinStats(
      poolId: Extreme.farmPoolId,
      name: Extreme.farmName,
      stats: MinerStats(
        pending: Extreme.farmPending,
        immature: 0,
        coinsPerDay: 987654.321,
        paid: 9876543210.12,
        payoutThreshold: 50,
        workersOnline: Extreme.farmWorkers,
        workersTotal: Extreme.farmWorkers,
        workers: _farmWorkers(),
        curHashrateStr: '8.889 EH/s',
        avgHashrateStr: '8.889 EH/s',
        dayHashrateStr: '8.889 EH/s',
        rewards: _scaled(const {
          RewardPeriod.hour: 41152.68,
          RewardPeriod.halfDay: 493827.16,
          RewardPeriod.day: 987654.32,
          RewardPeriod.today: 493827.16,
          RewardPeriod.yesterday: 987654.32,
          RewardPeriod.week: 6913580.24,
          RewardPeriod.month: 29629629.6,
        }, scale),
        dailyRewards: [
          for (var i = 30; i >= 0; i--)
            DailyReward(_utcDay(i), 987654.32 * scale),
        ],
        recentRewards: [
          for (var i = 0; i < 5; i++)
            RewardEntry(
              time: DateTime.now().subtract(Duration(minutes: 3 * i)),
              blockHeight: Extreme.bigBlockHeight - i,
              amount: 98765.4321,
              luck: 1,
            ),
        ],
        hashrateChart: _hashrateChart(8.889e18),
        pool: _poolInfo(Extreme.farmSymbol, Extreme.farmPrice),
      ),
    );

/// Zeros and sub-cent amounts: «< $0.01», «0».
CoinStats _tinyCoin() => CoinStats(
      poolId: Extreme.tinyPoolId,
      name: Extreme.tinyName,
      stats: MinerStats(
        pending: Extreme.tinyPending,
        immature: 0,
        coinsPerDay: 0,
        paid: 0,
        workersOnline: 0,
        workersTotal: 0,
        workers: const [],
        curHashrateStr: '0 H/s',
        avgHashrateStr: '0 H/s',
        dayHashrateStr: '0 H/s',
        rewards: const {},
        dailyRewards: const [],
        recentRewards: const [],
        hashrateChart: const [],
        pool: _poolInfo(Extreme.tinySymbol, Extreme.tinyPrice),
      ),
    );

Map<RewardPeriod, double> _scaled(
        Map<RewardPeriod, double> rewards, double scale) =>
    {for (final e in rewards.entries) e.key: e.value * scale};

/// A three-coin portfolio with extreme values. By default, monthly income
/// exceeds the balance — the card shows average daily income;
/// [balanceHeadline] cuts income tenfold, and the headline figure becomes
/// the balance.
Portfolio extremePortfolio({bool balanceHeadline = false}) => Portfolio(
      walletId: 'KrTest',
      coins: [
        _bigCoin(balanceHeadline ? 0.1 : 1),
        _farmCoin(balanceHeadline ? 0.1 : 1),
        _tinyCoin(),
      ],
      rates: Extreme.rates,
      loadedAt: todayNoon(),
    );

/// A pool with huge hashrate, difficulty, miner and block counts.
PoolStats extremePool(String poolId) {
  final now = DateTime.now();
  return PoolStats(
    poolId: poolId,
    symbol: switch (poolId) {
      Extreme.bigPoolId => Extreme.bigSymbol,
      Extreme.farmPoolId => Extreme.farmSymbol,
      _ => Extreme.tinySymbol,
    },
    networkHashrateStr: '98765.432 EH/s',
    networkDifficulty: Extreme.networkDifficulty,
    networkBlock: Extreme.bigBlockHeight,
    blockTime: 12345.6,
    poolHashrateStr: '987.654 EH/s',
    minersTotal: Extreme.minersTotal,
    fee: 0.5,
    rewardType: 'PPLNS',
    blocksFound: Extreme.blocksFound,
    lastBlockFound: now.subtract(const Duration(days: 400)),
    luck: const [
      PoolLuck(blocks: 50, effort: 123.45, lucky: false),
      PoolLuck(blocks: 1000, effort: 99.99, lucky: false),
      PoolLuck(blocks: 100000, effort: 0.01, lucky: true),
    ],
    recentBlocks: [
      for (var i = 0; i < 20; i++)
        PoolBlock(
          height: Extreme.bigBlockHeight - i,
          hash: 'f' * 64,
          time: now.subtract(Duration(minutes: 11 * i)),
          reward: i.isEven ? Extreme.poolBlockReward : 0,
          confirmed: i > 3,
          orphan: i == 7,
        ),
    ],
    hashrateChart: _hashrateChart(Extreme.poolHashrate),
    explorerBlock: 'https://example.com/block/%block%',
  );
}

/// Repository with extreme data for all screens.
class ExtremeRepository implements MiningRepository {
  ExtremeRepository({this.balanceHeadline = false});

  final bool balanceHeadline;

  @override
  Future<Portfolio> loadPortfolio(String walletId,
          {Set<String>? onlyPools}) async =>
      extremePortfolio(balanceHeadline: balanceHeadline);

  @override
  Future<PoolStats> loadPool(String poolId) async => extremePool(poolId);
}
