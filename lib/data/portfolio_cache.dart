import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/portfolio.dart';

/// The last loaded portfolio on the device: shown immediately at launch,
/// with fresh data loaded right after.
abstract class PortfolioCache {
  /// Portfolio for wallet [walletId], or `null` if missing or unreadable.
  Future<Portfolio?> read(String walletId);

  Future<void> write(Portfolio portfolio);

  Future<void> clear();
}

/// Stores the raw `/miner` response for each coin; models are rebuilt with
/// the same `fromJson` as from the network, so formulas aren't duplicated.
class PortfolioCodec {
  PortfolioCodec._();

  static const version = 1;

  /// `null` if some coin has no source response (demo, tests).
  static Map<String, dynamic>? encode(Portfolio portfolio) {
    if (portfolio.coins.any((c) => c.raw == null)) return null;
    return {
      'v': version,
      'walletId': portfolio.walletId,
      'loadedAt': portfolio.loadedAt.millisecondsSinceEpoch,
      'rates': portfolio.rates,
      'checkedPools': portfolio.checkedPools,
      'coins': [
        for (final coin in portfolio.coins)
          {'poolId': coin.poolId, 'name': coin.name, 'miner': coin.raw},
      ],
    };
  }

  static Portfolio? decode(Map<String, dynamic> json) {
    try {
      if (json['v'] != version) return null;
      return Portfolio(
        walletId: json['walletId'] as String,
        loadedAt:
            DateTime.fromMillisecondsSinceEpoch(json['loadedAt'] as int),
        rates: {
          for (final e in (json['rates'] as Map<String, dynamic>).entries)
            e.key: (e.value as num).toDouble(),
        },
        checkedPools: json['checkedPools'] as int? ?? 0,
        coins: [
          for (final coin in json['coins'] as List)
            CoinStats(
              poolId: coin['poolId'] as String,
              name: coin['name'] as String,
              stats: MinerStats.fromJson(coin['miner'] as Map<String, dynamic>),
              raw: coin['miner'] as Map<String, dynamic>,
            ),
        ],
      );
    } catch (_) {
      return null; // old or corrupted file: just load from the network
    }
  }
}

class FilePortfolioCache implements PortfolioCache {
  Future<File> _file() async =>
      File('${(await getApplicationSupportDirectory()).path}/portfolio.json');

  @override
  Future<Portfolio?> read(String walletId) async {
    try {
      final file = await _file();
      if (!await file.exists()) return null;
      final json = jsonDecode(await file.readAsString());
      if (json is! Map<String, dynamic>) return null;
      final portfolio = PortfolioCodec.decode(json);
      return portfolio?.walletId == walletId ? portfolio : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(Portfolio portfolio) async {
    final json = PortfolioCodec.encode(portfolio);
    if (json == null) return;
    try {
      final file = await _file();
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode(json), flush: true);
    } catch (_) {
      // The cache is optional: without it, there's just no instant start.
    }
  }

  @override
  Future<void> clear() async {
    try {
      final file = await _file();
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
