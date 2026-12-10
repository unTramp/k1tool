import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/portfolio.dart';

/// Device status on the «Аппараты» (Devices) tab. Value order is the list
/// order: problematic ones on top.
enum DeviceHealth { offline, degraded, healthy }

/// A device in the combined list: a worker and the coin it mines.
class Device {
  const Device({required this.coin, required this.worker});

  /// Hashrate below this fraction of the 24 h average counts as "dropped".
  static const degradedRatio = 0.7;

  final CoinStats coin;
  final WorkerStat worker;

  DeviceHealth get health {
    if (worker.offline) return DeviceHealth.offline;
    final average = worker.hashrate24h;
    if (average > 0 && worker.hashrate < average * degradedRatio) {
      return DeviceHealth.degraded;
    }
    return DeviceHealth.healthy;
  }

  /// Deviation of the current hashrate from the 24 h average, in percent;
  /// negative on a drop: −35.
  int get changePercent {
    final average = worker.hashrate24h;
    if (average <= 0) return 0;
    return ((worker.hashrate / average - 1) * 100).round();
  }

  /// Coin label: "ETC", "ETC SOLO".
  String get coinLabel => coin.isSolo ? '${coin.symbol} SOLO' : coin.symbol;
}

/// Hashrate of a single coin. Different algorithms don't add up, so totals
/// are per coin rather than a single number.
typedef CoinHashrate = ({String label, double hashrate});

/// Summary across all devices of the wallet.
class DeviceSummary {
  DeviceSummary._(this.devices, this.hashrates);

  factory DeviceSummary.of(Portfolio portfolio) {
    final devices = [
      for (final coin in portfolio.coins)
        for (final worker in coin.stats.workers)
          Device(coin: coin, worker: worker),
    ]..sort(_compare);
    final hashrates = <CoinHashrate>[
      for (final coin in portfolio.coins)
        if (coin.stats.workers.isNotEmpty)
          (
            label: coin.isSolo ? '${coin.symbol} SOLO' : coin.symbol,
            hashrate: coin.stats.workers
                .where((w) => !w.offline)
                .fold(0.0, (sum, w) => sum + w.hashrate),
          ),
    ];
    return DeviceSummary._(devices, hashrates);
  }

  /// Problematic on top: offline, then dropped, then healthy.
  /// Within offline, the longest silent come first; the rest are by name.
  static int _compare(Device a, Device b) {
    final byHealth = a.health.index.compareTo(b.health.index);
    if (byHealth != 0) return byHealth;
    if (a.health == DeviceHealth.offline) {
      final aBeat = a.worker.lastBeat, bBeat = b.worker.lastBeat;
      if (aBeat != null && bBeat != null && aBeat != bBeat) {
        return aBeat.compareTo(bBeat);
      }
    }
    final byName = a.worker.name.compareTo(b.worker.name);
    return byName != 0 ? byName : a.coinLabel.compareTo(b.coinLabel);
  }

  final List<Device> devices;
  final List<CoinHashrate> hashrates;

  int get total => devices.length;
  int get offline =>
      devices.where((d) => d.health == DeviceHealth.offline).length;
  int get online => total - offline;
  int get degraded =>
      devices.where((d) => d.health == DeviceHealth.degraded).length;
}
