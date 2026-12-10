import 'package:flutter_test/flutter_test.dart';

import 'package:wallet/model/pool_stats.dart';

import 'support/fake_app.dart' show poolFixture;

void main() {
  test('parses pool, network, luck and blocks', () {
    final stats = poolFixture();

    expect(stats.symbol, 'KAS');
    expect(stats.rewardType, 'PPLNS');
    expect(stats.luck.map((l) => l.blocks), [50, 100, 500, 1000, 2000]);
    expect(stats.hashrateChart, hasLength(50));
    expect(stats.lastBlockFound, isNotNull);

    final blocks = stats.recentBlocks;
    expect(blocks, isNotEmpty);
    for (var i = 1; i < blocks.length; i++) {
      expect(blocks[i - 1].time.isBefore(blocks[i].time), isFalse);
    }
    // KAS rewards in coins (raw / 1e8), a few KAS per block.
    final rewarded = blocks.where((b) => b.reward > 0);
    expect(rewarded, isNotEmpty);
    expect(rewarded.every((b) => b.reward < 100), isTrue);
    expect(stats.blockUrl(blocks.first),
        'https://explorer.kaspa.org/blocks/${blocks.first.hash}');
  });

  test('block rewards use coinMulR (ETC rewards are in wei)', () {
    final stats = PoolStats.fromJson(
      poolId: 'etc',
      stats: {
        'coinSymbol': 'ETC',
        'coinMul': 1000000000,
        'coinMulR': 1000000000000000000,
      },
      blocks: {
        'immature': [
          {'height': 25430920, 'timestamp': 1790581000, 'reward': '1640407984000000000'},
        ],
      },
      dashboard: const {},
    );

    expect(stats.recentBlocks.single.reward, closeTo(1.640407984, 1e-12));
  });

  test('headline luck, pool hashrate and user share', () {
    final stats = poolFixture();

    // 1000-block window; 1.05 → 105%, that's bad luck.
    expect(stats.headlineLuck?.blocks, 1000);
    expect(stats.headlineLuck?.isLucky, isFalse);
    expect(stats.luck.firstWhere((l) => l.blocks == 100).isLucky, isTrue);

    expect(stats.currentHashrate, closeTo(14398744925879734, 1));
    expect(
        stats.sharePercent(stats.currentHashrate / 1000), closeTo(0.1, 1e-9));
    expect(stats.sharePercent(0), isNull);
  });

  test('headline luck falls back to the nearest window', () {
    PoolStats withLuck(Map<String, dynamic> luck) => PoolStats.fromJson(
        poolId: 'etc',
        stats: const {},
        blocks: {'luck': luck},
        dashboard: const {});

    expect(
        withLuck({
          '50': {'luck': 1},
          '500': {'luck': 1}
        }).headlineLuck?.blocks,
        500);
    expect(
        withLuck({
          '2000': {'luck': 1},
          '5000': {'luck': 1}
        }).headlineLuck?.blocks,
        2000);
    expect(withLuck(const {}).headlineLuck, isNull);
    // No pool chart, no share.
    expect(withLuck(const {}).sharePercent(1e9), isNull);
  });
}
