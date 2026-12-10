// Response models for `GET /api/miner/{pool}/{id}`.
//
// The API returns inconsistent types (numbers as strings, `workers` as either
// a list or an object), so parsing is manual and tolerant of missing fields.

double parseDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

int parseInt(dynamic value) => parseDouble(value).round();

/// Periods from `miner.sumrewards[].name`.
enum RewardPeriod {
  hour('reward.last_60_minutes'),
  halfDay('reward.last_12_hours'),
  day('reward.last_24_hours'),
  today('reward.today'),
  yesterday('reward.yesterday'),
  week('reward.last_7_days'),
  month('reward.last_30_days');

  const RewardPeriod(this.apiName);

  final String apiName;
}

class PoolInfo {
  const PoolInfo({
    required this.symbol,
    required this.priceUsd,
    required this.change24h,
    required this.coinMul,
    required this.fee,
    required this.poolHashrateStr,
    required this.minersTotal,
    required this.rewardType,
    required this.explorerTx,
    required this.explorerAddr,
    this.explorerBlock = '',
  });

  final String symbol;
  final double priceUsd;
  final double change24h;

  /// Divisor converting raw rewards to coins.
  final double coinMul;
  final double fee;
  final String poolHashrateStr;
  final int minersTotal;
  final String rewardType;

  /// Explorer link templates with `%tx%` / `%wallet%` placeholders.
  final String explorerTx;
  final String explorerAddr;

  /// Block link template with a `%block%` placeholder; empty means no link.
  final String explorerBlock;

  /// Block link by height, or `null` if the pool provided no template.
  String? blockUrl(int height) => explorerBlock.startsWith('http')
      ? explorerBlock.replaceAll('%block%', '$height')
      : null;

  factory PoolInfo.fromJson(Map<String, dynamic> json) {
    final coinMul = parseDouble(json['coinMul']);
    return PoolInfo(
      symbol: json['coinSymbol'] as String? ?? '',
      priceUsd: parseDouble(json['coinPriceUsd']),
      change24h: parseDouble(json['coinPercentChange']),
      coinMul: coinMul > 0 ? coinMul : 1,
      fee: parseDouble(json['coinPoolFee']),
      poolHashrateStr: json['poolHashrateStr'] as String? ?? '-',
      minersTotal: parseInt(json['minersTotal']),
      rewardType: json['reward_type'] as String? ?? '',
      explorerTx: json['coinExplorerTx'] as String? ?? '',
      explorerAddr: json['coinExplorerAddr'] as String? ?? '',
      explorerBlock: json['coinExplorerBlock'] as String? ?? '',
    );
  }
}

class WorkerStat {
  const WorkerStat({
    required this.name,
    required this.hashrate,
    required this.hashrate24h,
    required this.offline,
    required this.lastBeat,
  });

  final String name;
  final double hashrate;
  final double hashrate24h;
  final bool offline;
  final DateTime? lastBeat;
}

class RewardEntry {
  const RewardEntry({
    required this.time,
    required this.blockHeight,
    required this.amount,
    required this.luck,
  });

  final DateTime time;
  final int blockHeight;

  /// In coins.
  final double amount;
  final int luck;
}

class DailyReward {
  const DailyReward(this.day, this.amount);

  final DateTime day;

  /// In coins.
  final double amount;
}

class HashratePoint {
  const HashratePoint(this.time, this.hashrate);

  final DateTime time;
  final double hashrate;
}

class MinerStats {
  const MinerStats({
    required this.pending,
    required this.immature,
    required this.coinsPerDay,
    required this.paid,
    required this.workersOnline,
    required this.workersTotal,
    required this.workers,
    required this.curHashrateStr,
    required this.avgHashrateStr,
    required this.dayHashrateStr,
    required this.rewards,
    required this.dailyRewards,
    required this.recentRewards,
    required this.hashrateChart,
    required this.pool,
    this.payoutThreshold = 0,
  });

  final double pending;

  /// Minimum payout amount (`miner.payoutThreshold`), already in coins.
  /// 0 — the pool didn't report a threshold.
  final double payoutThreshold;
  final double immature;

  /// The pool's "coins per day" estimate (`miner.coinsPerDay`), already in coins,
  /// as in the original app. This is a forecast, not actual income.
  final double coinsPerDay;
  final double paid;
  final int workersOnline;
  final int workersTotal;
  final List<WorkerStat> workers;
  final String curHashrateStr;
  final String avgHashrateStr;
  final String dayHashrateStr;

  /// Income by period, in coins.
  final Map<RewardPeriod, double> rewards;
  final List<DailyReward> dailyRewards;
  final List<RewardEntry> recentRewards;
  final List<HashratePoint> hashrateChart;
  final PoolInfo pool;

  /// Miner hashrate in H/s — the last chart point; 0 if there's no chart.
  double get currentHashrate =>
      hashrateChart.isEmpty ? 0 : hashrateChart.last.hashrate;

  /// Payout balance, as in the original app: only `pendingBalance`.
  /// The immature balance is shown separately and isn't included.
  double get balance => pending;

  /// Share of the payout threshold reached by [pending]: 0…1; `null` if none.
  double? get payoutProgress =>
      payoutThreshold > 0 ? (pending / payoutThreshold).clamp(0.0, 1.0) : null;

  /// How long until the payout threshold at the current income. [Duration.zero]
  /// — threshold reached, coins go out with the pool's next payout. `null` — no
  /// threshold or no income: the forecast would be infinite.
  /// The rate is the pool's [coinsPerDay] estimate, or actual 24h income if absent.
  /// Anything over [maxPayoutWait] is capped to it: with near-zero income the
  /// minute count doesn't fit in [Duration] and would turn negative.
  Duration? get timeToPayout {
    if (payoutThreshold <= 0) return null;
    final left = payoutThreshold - pending;
    if (left <= 0) return Duration.zero;
    final perDay =
        coinsPerDay > 0 ? coinsPerDay : (rewards[RewardPeriod.day] ?? 0);
    if (perDay <= 0) return null;
    final days = left / perDay;
    if (!days.isFinite || days >= maxPayoutWait.inDays) return maxPayoutWait;
    return Duration(minutes: (days * Duration.minutesPerDay).ceil());
  }

  /// Upper bound of [timeToPayout]: anything longer is "more than a year".
  static const maxPayoutWait = Duration(days: 3650);

  factory MinerStats.fromJson(Map<String, dynamic> json) {
    final miner = json['miner'] as Map<String, dynamic>;
    final pool = PoolInfo.fromJson(json['pool'] as Map<String, dynamic>);
    double coins(dynamic raw) => parseDouble(raw) / pool.coinMul;

    final sums = <String, double>{
      for (final item in (miner['sumrewards'] as List? ?? const []))
        if (item is Map) item['name'] as String: coins(item['reward']),
    };

    final chart = miner['rewardsChart'];
    final daily = <DailyReward>[
      if (chart is Map)
        for (final entry in chart.entries)
          DailyReward(
            DateTime.fromMillisecondsSinceEpoch(parseInt(entry.key)),
            coins(entry.value),
          ),
    ]..sort((a, b) => a.day.compareTo(b.day));

    return MinerStats(
      pending: parseDouble(miner['pendingBalance']),
      immature: parseDouble(miner['immatureBalance']),
      coinsPerDay: parseDouble(miner['coinsPerDay']),
      paid: parseDouble(miner['paidBalance']),
      payoutThreshold: parseDouble(miner['payoutThreshold']),
      workersOnline: parseInt(miner['workersOnline']),
      workersTotal: parseInt(miner['workersTotal']),
      workers: _workersFromJson(miner['workers']),
      curHashrateStr: miner['curHashrateStr'] as String? ?? '-',
      avgHashrateStr: miner['avgHashrateStr'] as String? ?? '-',
      dayHashrateStr: miner['dayHashrateStr'] as String? ?? '-',
      rewards: {
        for (final period in RewardPeriod.values)
          period: sums[period.apiName] ?? 0,
      },
      dailyRewards: daily,
      recentRewards: [
        for (final item in (miner['rewards'] as List? ?? const []))
          if (item is Map)
            RewardEntry(
              time: DateTime.fromMillisecondsSinceEpoch(
                  parseInt(item['timestamp']) * 1000),
              blockHeight: parseInt(item['blockheight']),
              amount: coins(item['reward']),
              luck: parseInt(item['currentLuck']),
            ),
      ],
      hashrateChart: [
        for (final item in (miner['minerCharts'] as List? ?? const []))
          if (item is Map)
            HashratePoint(
              DateTime.fromMillisecondsSinceEpoch(parseInt(item['x']) * 1000),
              parseDouble(item['minerHash']),
            ),
      ],
      pool: pool,
    );
  }

  /// Whether the coin has any activity at all: workers, balances or payouts.
  static bool isActive(Map<String, dynamic> miner) {
    const keys = [
      'workersTotal',
      'pendingBalance',
      'immatureBalance',
      'paidBalance',
      'paymentsTotal'
    ];
    return keys.any((key) => parseDouble(miner[key]) > 0);
  }
}

/// The API returns `workers: []` when there are none, and an object otherwise.
List<WorkerStat> _workersFromJson(dynamic json) {
  if (json is! Map) return const [];
  final workers = [
    for (final entry in json.entries)
      if (entry.value is Map)
        WorkerStat(
          name: entry.key as String,
          hashrate: parseDouble(entry.value['hr']),
          hashrate24h: parseDouble(entry.value['hr24']),
          offline: entry.value['offline'] == true,
          lastBeat: parseInt(entry.value['lastBeat']) > 0
              ? DateTime.fromMillisecondsSinceEpoch(
                  parseInt(entry.value['lastBeat']) * 1000)
              : null,
        ),
  ];
  workers.sort((a, b) {
    // Offline workers on top: a problem should be visible right away.
    if (a.offline != b.offline) return a.offline ? -1 : 1;
    return a.name.compareTo(b.name);
  });
  return workers;
}
