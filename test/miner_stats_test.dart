import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/portfolio.dart';

Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  test('parses miner with workers: [] and no rewards', () {
    final stats = MinerStats.fromJson(fixture('miner_kaspa_no_workers.json'));

    expect(stats.workers, isEmpty);
    expect(stats.pool.symbol, 'KAS');
    expect(stats.pool.coinMul, 1e8);
    expect(stats.rewards[RewardPeriod.day], 0);
    expect(stats.recentRewards, isEmpty);
  });

  test('converts raw rewards with coinMul', () {
    final json = fixture('miner_etc_rewards.json');
    final miner = json['miner'] as Map<String, dynamic>;
    final raw24h = (miner['sumrewards'] as List)
        .firstWhere((e) => e['name'] == 'reward.last_24_hours')['reward'] as num;

    final stats = MinerStats.fromJson(json);

    expect(stats.pool.coinMul, 1e9);
    expect(stats.rewards[RewardPeriod.day], closeTo(raw24h / 1e9, 1e-12));
    expect(stats.dailyRewards, hasLength((miner['rewardsChart'] as Map).length));
    expect(stats.dailyRewards.first.day.isBefore(stats.dailyRewards.last.day),
        isTrue);
    expect(stats.recentRewards.first.amount,
        closeTo((miner['rewards'] as List).first['reward'] / 1e9, 1e-12));
  });

  test('parses workers map, offline first', () {
    final json = fixture('miner_kaspa_no_workers.json');
    (json['miner'] as Map<String, dynamic>)['workers'] = {
      'rig-b': {'hr': 10, 'hr24': 9, 'offline': true, 'lastBeat': 1790581802},
      'rig-a': {'hr': 1e12, 'hr24': 9e11, 'offline': false, 'lastBeat': 0},
    };

    final workers = MinerStats.fromJson(json).workers;

    expect(workers.map((w) => w.name), ['rig-b', 'rig-a']);
    expect(workers.last.lastBeat, isNull);
    expect(workers.first.lastBeat,
        DateTime.fromMillisecondsSinceEpoch(1790581802 * 1000));
  });

  test('isActive detects balances and workers', () {
    expect(MinerStats.isActive({'pendingBalance': 0, 'workersTotal': 0}),
        isFalse);
    expect(MinerStats.isActive({'paidBalance': '0.5'}), isTrue);
    expect(MinerStats.isActive({'workersTotal': 2}), isTrue);
  });

  test('portfolio sums coins in USD', () {
    final etc = MinerStats.fromJson(fixture('miner_etc_rewards.json'));
    final kas = MinerStats.fromJson(fixture('miner_kaspa_no_workers.json'));
    final portfolio = Portfolio(
      walletId: 'id',
      coins: [
        CoinStats(poolId: 'etc', name: 'Ethereum Classic', stats: etc),
        CoinStats(poolId: 'kaspa', name: 'Kaspa', stats: kas),
      ],
      rates: const {'usd': 1},
      loadedAt: DateTime(2026),
    );

    expect(portfolio.balanceUsd,
        closeTo(etc.balance * etc.pool.priceUsd + kas.balance * kas.pool.priceUsd, 1e-9));
    expect(portfolio.dailyRewardsUsd, hasLength(etc.dailyRewards.length));
    expect(portfolio.coin('kaspa')?.symbol, 'KAS');
    expect(portfolio.workersTotal, etc.workersTotal + kas.workersTotal);
    expect(portfolio.workersOnline, etc.workersOnline + kas.workersOnline);
  });

  // Formulas from the original app (f943a6d) that must not change:
  // balance = pendingBalance, "coins per day" = miner.coinsPerDay.
  test('legacy formulas: balance is pending, per-day is coinsPerDay', () {
    final json = fixture('miner_etc_rewards.json');
    (json['miner'] as Map<String, dynamic>)
      ..['pendingBalance'] = 1.16694
      ..['immatureBalance'] = 0.07815
      ..['coinsPerDay'] = 4.01799;
    (json['pool'] as Map<String, dynamic>)['coinPriceUsd'] = '10';

    final stats = MinerStats.fromJson(json);
    final coin = CoinStats(poolId: 'etc', name: 'ETC', stats: stats);

    expect(stats.balance, 1.16694);
    expect(stats.immature, 0.07815);
    expect(stats.coinsPerDay, 4.01799);
    expect(coin.balanceUsd, closeTo(11.6694, 1e-9));
    expect(coin.estimatedDailyUsd, closeTo(40.1799, 1e-9));
  });

  group('payout threshold', () {
    MinerStats withMiner(Map<String, dynamic> overrides) {
      final json = fixture('miner_etc_rewards.json');
      (json['miner'] as Map<String, dynamic>).addAll(overrides);
      return MinerStats.fromJson(json);
    }

    test('parsed in coins; progress is pending / threshold', () {
      final stats = MinerStats.fromJson(fixture('miner_etc_rewards.json'));

      expect(stats.payoutThreshold, 0.1);
      expect(stats.payoutProgress, closeTo(0.02702 / 0.1, 1e-9));
    });

    test('time to payout uses the pool estimate per day', () {
      final stats = withMiner(
          {'pendingBalance': 0.4, 'payoutThreshold': 1, 'coinsPerDay': 0.2});

      expect(stats.timeToPayout, const Duration(days: 3));
    });

    test('falls back to actual 24 h rewards when the estimate is 0', () {
      // The fixture has coinsPerDay = 0, but there is 24 h income.
      final stats = MinerStats.fromJson(fixture('miner_etc_rewards.json'));
      final perDay = stats.rewards[RewardPeriod.day]!;

      expect(stats.coinsPerDay, 0);
      expect(perDay, greaterThan(0));
      expect(stats.timeToPayout!.inMinutes,
          ((0.1 - 0.02702) / perDay * 1440).ceil());
    });

    test('near-zero earnings cap the wait instead of overflowing', () {
      // Threshold 500, daily income is one minimal unit: Duration used to
      // overflow, the ETA went negative and the label
      // showed «≈ 1 ч» (≈ 1 h).
      for (final perDay in [1e-18, 1e-12, 5e-324]) {
        final stats = withMiner({
          'pendingBalance': 0,
          'payoutThreshold': 500,
          'coinsPerDay': perDay,
        });
        expect(stats.timeToPayout, MinerStats.maxPayoutWait,
            reason: 'perDay = $perDay');
      }
      // Just below the limit: exact ETA, no clamping.
      expect(
          withMiner({
            'pendingBalance': 0,
            'payoutThreshold': 3649,
            'coinsPerDay': 1,
          }).timeToPayout,
          const Duration(days: 3649));
    });

    test('reached threshold, no threshold, no earnings', () {
      expect(withMiner({'pendingBalance': 0.2}).timeToPayout, Duration.zero);
      expect(withMiner({'pendingBalance': 0.2}).payoutProgress, 1);
      expect(withMiner({'payoutThreshold': null}).payoutProgress, isNull);
      expect(withMiner({'payoutThreshold': null}).timeToPayout, isNull);
      expect(
          MinerStats.fromJson(fixture('miner_kaspa_no_workers.json'))
              .timeToPayout,
          isNull);
    });
  });
}
