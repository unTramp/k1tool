// Demo mode: a plausible average miner for getting to know the app
// (and for store screenshots). Data is built in the API response format and
// goes through the same models (MinerStats.fromJson) as real data,
// so formulas and formatting are exactly the same.
import 'dart:math';

import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/portfolio.dart';

/// Placeholder demo wallet "address". Real k1pool addresses start with «Kr».
const demoWalletId = 'demo';

bool isDemoWallet(String? walletId) => walletId == demoWalletId;

class _DemoCoin {
  const _DemoCoin({
    required this.pool,
    required this.name,
    required this.symbol,
    required this.price,
    required this.change,
    required this.coinMul,
    required this.perDay,
    required this.pending,
    required this.immature,
    required this.paid,
    required this.rigs,
    required this.rigHashrate,
    required this.fee,
    required this.scheme,
    required this.threshold,
    this.offlineRigs = 0,
  });

  final String pool;
  final String name;
  final String symbol;

  /// Default price, if /api/pools is unavailable.
  final double price;
  final double change;
  final double coinMul;

  /// "Coins per day", proportional to hashrate, like the pool's real miners.
  final double perDay;
  final double pending;
  final double immature;
  final double paid;
  final int rigs;
  final double rigHashrate;
  final double fee;
  final String scheme;

  /// Payout threshold, in coins: the demo shows how much is left until payout.
  final double threshold;
  final int offlineRigs;
}

const _coins = [
  _DemoCoin(
    pool: 'kaspa', name: 'Kaspa', symbol: 'KAS', price: 0.0471,
    change: 2.14, coinMul: 1e8, perDay: 96.42, pending: 1284.53812,
    immature: 12.40551, paid: 48210.73, rigs: 4, rigHashrate: 4.6e12,
    fee: 0.5, scheme: 'PPLNS', threshold: 2000,
  ),
  _DemoCoin(
    pool: 'etc', name: 'Ethereum Classic', symbol: 'ETC', price: 9.13,
    change: -1.21, coinMul: 1e9, perDay: 1.6284, pending: 0.84213,
    immature: 0.02116, paid: 184.3057, rigs: 3, rigHashrate: 7.4e9,
    fee: 1.0, scheme: 'RBPPS', threshold: 1, offlineRigs: 1,
  ),
  _DemoCoin(
    pool: 'ethw', name: 'EthereumPoW', symbol: 'ETHW', price: 0.2828,
    change: 3.87, coinMul: 1e9, perDay: 11.7952, pending: 9.27104,
    immature: 0.4412, paid: 1840.2261, rigs: 2, rigHashrate: 0.9e9,
    fee: 1.0, scheme: 'PPLNS', threshold: 20,
  ),
  _DemoCoin(
    pool: 'erg', name: 'Ergo', symbol: 'ERG', price: 0.321,
    change: -0.64, coinMul: 1, perDay: 2.4351, pending: 4.83062,
    immature: 0.1209, paid: 612.4417, rigs: 2, rigHashrate: 0.195e9,
    fee: 1.0, scheme: 'PPLNS', threshold: 5,
  ),
  _DemoCoin(
    pool: 'octa', name: 'OctaSpace', symbol: 'OCTA', price: 0.113,
    change: 5.32, coinMul: 1e9, perDay: 11.2163, pending: 6.15277,
    immature: 0.2088, paid: 903.8821, rigs: 1, rigHashrate: 2.0e9,
    fee: 1.0, scheme: 'PPLNS', threshold: 10,
  ),
];

/// Default rates, if /api/pools is unavailable.
const _fallbackRates = {'usd': 1.0, 'rub': 84.45, 'eur': 0.878, 'cny': 6.71};

String _hashrateStr(double hs) {
  const units = ['H/s', 'KH/s', 'MH/s', 'GH/s', 'TH/s', 'PH/s'];
  var v = hs;
  var i = 0;
  while (v >= 1000 && i < units.length - 1) {
    v /= 1000;
    i++;
  }
  return '${v.toStringAsFixed(2)} ${units[i]}';
}

/// 5 days of hashrate at 30-minute steps: a smooth random walk around the
/// mean, like real rigs, not independent noise at every point.
List<Map<String, dynamic>> _hashrateHistory(double total, int nowS, Random rnd) {
  var level = 1.0;
  return [
    for (var i = 240; i >= 0; i--)
      () {
        level += (rnd.nextDouble() - 0.5) * 0.012 + (1.0 - level) * 0.08;
        return {'x': nowS - i * 1800, 'minerHash': total * level};
      }(),
  ];
}

Map<String, dynamic> _minerJson(_DemoCoin c, double price, DateTime now, Random rnd) {
  final nowS = now.millisecondsSinceEpoch ~/ 1000;
  final utc = now.toUtc();
  final todayS = DateTime.utc(utc.year, utc.month, utc.day).millisecondsSinceEpoch ~/ 1000;
  double raw(double coins) => (coins * c.coinMul).roundToDouble();

  // 30 days of income with small spread; today is the elapsed part of the day.
  final chart = <String, double>{};
  final daily = <double>[];
  for (var d = 29; d >= 1; d--) {
    final value = c.perDay * (0.88 + rnd.nextDouble() * 0.22);
    daily.add(value);
    chart['${(todayS - d * 86400) * 1000}'] = raw(value);
  }
  final today = c.perDay * ((nowS - todayS) / 86400) * (0.95 + rnd.nextDouble() * 0.1);
  chart['${todayS * 1000}'] = raw(today);
  final week = daily.sublist(daily.length - 7).fold(0.0, (a, b) => a + b);
  final month = daily.fold(0.0, (a, b) => a + b);

  final online = c.rigs - c.offlineRigs;
  final workers = <String, dynamic>{
    for (var i = 0; i < c.rigs; i++)
      'rig-${(i + 1).toString().padLeft(2, '0')}': {
        'hr': i < online ? c.rigHashrate * (0.96 + rnd.nextDouble() * 0.08) : 0,
        'hr24': c.rigHashrate * (0.97 + rnd.nextDouble() * 0.05),
        'offline': i >= online,
        'lastBeat': i < online ? nowS - 20 - rnd.nextInt(70) : nowS - 47 * 60,
      },
  };
  final total = c.rigHashrate * online;

  // Recent rewards, every few minutes.
  final rewards = <Map<String, dynamic>>[];
  var t = nowS - 90;
  for (var i = 0; i < 40; i++) {
    rewards.add({
      'timestamp': t,
      'blockheight': 4000000 - i * 7,
      'reward': raw(c.perDay / 288 * (0.6 + rnd.nextDouble() * 0.8)),
      'currentLuck': 20 + rnd.nextInt(220),
    });
    t -= 180 + rnd.nextInt(360);
  }

  Map<String, dynamic> sum(String name, double coins, int from) =>
      {'name': name, 'reward': raw(coins), 'invervalfrom': from, 'invervalto': nowS};

  return {
    'miner': {
      'workersTotal': c.rigs,
      'workersOnline': online,
      'workersOffline': c.offlineRigs,
      'workers': workers,
      'curHashrate': total,
      'curHashrateStr': _hashrateStr(total),
      'avgHashrateStr': _hashrateStr(total * 0.985),
      'dayHashrateStr': _hashrateStr(c.rigHashrate * c.rigs * 0.97),
      'coinsPerDay': c.perDay,
      'pendingBalance': c.pending,
      'immatureBalance': c.immature,
      'paidBalance': c.paid,
      'payoutThreshold': c.threshold,
      'sumrewards': [
        sum('reward.last_60_minutes', c.perDay / 24 * 1.04, nowS - 3600),
        sum('reward.last_12_hours', c.perDay / 2 * 0.98, nowS - 43200),
        sum('reward.last_24_hours', c.perDay * 0.97, nowS - 86400),
        sum('reward.today', today, todayS),
        sum('reward.yesterday', daily.last, todayS - 86400),
        sum('reward.last_7_days', week, nowS - 7 * 86400),
        sum('reward.last_30_days', month, nowS - 30 * 86400),
      ],
      'rewardsChart': chart,
      'rewards': rewards,
      'minerCharts': _hashrateHistory(total, nowS, rnd),
    },
    'pool': {
      'coinSymbol': c.symbol,
      'coinPriceUsd': '$price',
      'coinPercentChange': '${c.change}',
      'coinMul': c.coinMul,
      'coinPoolFee': c.fee,
      'reward_type': c.scheme,
      // The demo wallet has no explorer, so no link is shown.
      'coinExplorerAddr': '',
    },
  };
}

/// Builds the demo portfolio. [prices] and [rates] are live from /api/pools
/// if they loaded; otherwise the built-in values.
Portfolio buildDemoPortfolio({
  required DateTime now,
  Map<String, double> prices = const {},
  Map<String, double> rates = const {},
}) {
  // The same "random" spread throughout the day, so numbers don't jump
  // on every refresh.
  final rnd = Random(now.year * 1000 + now.month * 50 + now.day);
  final coins = [
    for (final c in _coins)
      CoinStats(
        poolId: c.pool,
        name: c.name,
        stats: MinerStats.fromJson(
            _minerJson(c, prices[c.pool] ?? c.price, now, rnd)),
      ),
  ]..sort((a, b) => b.balanceUsd.compareTo(a.balanceUsd));

  return Portfolio(
    walletId: demoWalletId,
    coins: coins,
    rates: rates.length > 1 ? rates : _fallbackRates,
    loadedAt: now,
  );
}
