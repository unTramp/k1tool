import 'package:wallet/model/miner_stats.dart';

// Models for the «Пул» (Pool) tab: `/stats/{pool}`, `/blocks/{pool}`, `/dashboard/{pool}`.

class PoolLuck {
  const PoolLuck({required this.blocks, required this.effort, required this.lucky});

  /// Number of recent blocks it's computed over.
  final int blocks;

  /// Effort: 0.83 — blocks were found faster than expected.
  final double effort;
  final bool lucky;

  /// Effort in percent: 0.83 → 83.
  int get effortPercent => (effort * 100).round();

  /// The pool is lucky: effort is at most 100 % — blocks took no longer
  /// than expected. Computed from the number, not the API's `lucky` flag, so
  /// the color matches what's shown on screen.
  bool get isLucky => effortPercent <= 100;
}

class PoolBlock {
  const PoolBlock({
    required this.height,
    required this.hash,
    required this.time,
    required this.reward,
    required this.confirmed,
    required this.orphan,
  });

  final int height;
  final String hash;
  final DateTime time;

  /// In coins; 0 while the reward is unknown (candidate).
  final double reward;
  final bool confirmed;
  final bool orphan;
}

class PoolStats {
  const PoolStats({
    required this.poolId,
    required this.symbol,
    required this.networkHashrateStr,
    required this.networkDifficulty,
    required this.networkBlock,
    required this.blockTime,
    required this.poolHashrateStr,
    required this.minersTotal,
    required this.fee,
    required this.rewardType,
    required this.blocksFound,
    required this.lastBlockFound,
    required this.luck,
    required this.recentBlocks,
    required this.hashrateChart,
    required this.explorerBlock,
  });

  final String poolId;
  final String symbol;
  final String networkHashrateStr;
  final double networkDifficulty;
  final int networkBlock;

  /// Seconds.
  final double blockTime;
  final String poolHashrateStr;
  final int minersTotal;
  final double fee;
  final String rewardType;
  final int blocksFound;
  final DateTime? lastBlockFound;
  final List<PoolLuck> luck;
  final List<PoolBlock> recentBlocks;
  final List<HashratePoint> hashrateChart;

  /// Block link template with a `%block%` placeholder.
  final String explorerBlock;

  /// Pool hashrate in H/s — the last chart point; 0 if there's no chart.
  double get currentHashrate =>
      hashrateChart.isEmpty ? 0 : hashrateChart.last.hashrate;

  /// Luck for the «Вы в пуле» card: a 1000-block window, as in the audit mockup;
  /// if absent — the longest of the smaller ones, otherwise the shortest.
  PoolLuck? get headlineLuck {
    if (luck.isEmpty) return null;
    final upTo1000 = luck.where((l) => l.blocks <= 1000).toList();
    if (upTo1000.isEmpty) {
      return luck.reduce((a, b) => a.blocks <= b.blocks ? a : b);
    }
    return upTo1000.reduce((a, b) => a.blocks >= b.blocks ? a : b);
  }

  /// Share of [userHashrate] (H/s) in the pool hashrate, in percent; `null` if
  /// either number is missing.
  double? sharePercent(double userHashrate) {
    final pool = currentHashrate;
    if (userHashrate <= 0 || pool <= 0) return null;
    return userHashrate / pool * 100;
  }

  String? blockUrl(PoolBlock block) {
    if (!explorerBlock.startsWith('http')) return null;
    final id = block.hash.isNotEmpty && block.hash != '0x0'
        ? block.hash
        : '${block.height}';
    return explorerBlock.replaceAll('%block%', id);
  }

  factory PoolStats.fromJson({
    required String poolId,
    required Map<String, dynamic> stats,
    required Map<String, dynamic> blocks,
    required Map<String, dynamic> dashboard,
  }) {
    // The API returns block rewards in the coin's smallest units (wei for ETC),
    // with divisor `coinMulR`. `coinMul` applies to miner rewards and for
    // ETC is 9 orders of magnitude smaller: 1640407984000000000 / 1e18 = 1.640407984 ETC.
    final coinMulR = parseDouble(stats['coinMulR']);
    final coinMul = parseDouble(stats['coinMul']);
    final divider = coinMulR > 0 ? coinMulR : (coinMul > 0 ? coinMul : 1);

    List<PoolBlock> parseBlocks(String key, {required bool confirmed}) => [
          for (final item in (blocks[key] as List? ?? const []))
            if (item is Map)
              PoolBlock(
                height: parseInt(item['height']),
                hash: item['hash'] as String? ?? '',
                time: DateTime.fromMillisecondsSinceEpoch(
                    parseInt(item['timestamp']) * 1000),
                reward: parseDouble(item['reward']) / divider,
                confirmed: confirmed,
                orphan: item['orphan'] == true,
              ),
        ];

    final recent = [
      ...parseBlocks('immature', confirmed: false),
      ...parseBlocks('matured', confirmed: true),
    ]..sort((a, b) => b.time.compareTo(a.time));

    final rawLuck = blocks['luck'];
    final luck = <PoolLuck>[
      if (rawLuck is Map)
        for (final entry in rawLuck.entries)
          if (entry.value is Map)
            PoolLuck(
              blocks: parseInt(entry.key),
              effort: parseDouble(entry.value['luck']),
              lucky: entry.value['lucky'] == true,
            ),
    ]..sort((a, b) => a.blocks.compareTo(b.blocks));

    final lastFound = parseInt(blocks['lastBlockFound']);

    return PoolStats(
      poolId: poolId,
      symbol: stats['coinSymbol'] as String? ?? poolId.toUpperCase(),
      networkHashrateStr: stats['networkSpeedStr'] as String? ?? '-',
      networkDifficulty: parseDouble(stats['networkDiff']),
      networkBlock: parseInt(stats['networkBlock']),
      blockTime: parseDouble(stats['coinBlocktime']),
      poolHashrateStr: stats['poolHashrateStr'] as String? ?? '-',
      minersTotal: parseInt(stats['minersTotal']),
      fee: parseDouble(stats['coinPoolFee']),
      rewardType: stats['reward_type'] as String? ?? '',
      blocksFound: parseInt(stats['blocksMaturedTotal']),
      lastBlockFound: lastFound > 0
          ? DateTime.fromMillisecondsSinceEpoch(lastFound * 1000)
          : null,
      luck: luck,
      recentBlocks: recent.take(20).toList(),
      hashrateChart: [
        for (final item in (dashboard['poolCharts'] as List? ?? const []))
          if (item is Map)
            HashratePoint(
              DateTime.fromMillisecondsSinceEpoch(parseInt(item['x']) * 1000),
              parseDouble(item['y']),
            ),
      ],
      explorerBlock: stats['coinExplorerBlock'] as String? ?? '',
    );
  }
}
