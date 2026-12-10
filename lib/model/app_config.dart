import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/promo.dart';
import 'package:wallet/model/review_config.dart';

// Remote app config: config.json in the public repository
// unTramp/k1tool-config. Controls updates and maintenance mode.

enum UpdateStatus {
  /// All good.
  ok,

  /// A new version is available; the banner can be dismissed.
  softUpdate,

  /// Build is below the minimum: the app can't be used, only updated.
  forceUpdate,

  /// Maintenance mode for everyone, e.g. the pool API is down.
  maintenance,
}

class AppConfig {
  const AppConfig({
    required this.minBuild,
    required this.latestBuild,
    required this.storeUrl,
    required this.maintenance,
    required this.maintenanceMessage,
    required this.updateMessage,
    this.promo,
    this.review,
  });

  /// A config that blocks nothing: no network and no cache.
  static const empty = AppConfig(
    minBuild: 0,
    latestBuild: 0,
    storeUrl: '',
    maintenance: false,
    maintenanceMessage: {},
    updateMessage: {},
  );

  final int minBuild;
  final int latestBuild;
  final String storeUrl;
  final bool maintenance;
  final Map<String, String> maintenanceMessage;
  final Map<String, String> updateMessage;

  /// Promo banner on Portfolio; `null` if not set.
  final Promo? promo;

  /// Rating request; `null` means no block, the request is disabled.
  final ReviewConfig? review;

  /// [platform] is `ios` or `android`.
  factory AppConfig.fromJson(Map<String, dynamic> json, String platform) {
    Map<String, String> texts(dynamic raw) => {
          if (raw is Map)
            for (final entry in raw.entries)
              if (entry.value is String && (entry.value as String).isNotEmpty)
                entry.key as String: entry.value as String,
        };

    final target = json[platform];
    final maintenance = json['maintenance'];
    return AppConfig(
      minBuild: target is Map ? parseInt(target['min_build']) : 0,
      latestBuild: target is Map ? parseInt(target['latest_build']) : 0,
      storeUrl: target is Map ? target['store_url'] as String? ?? '' : '',
      maintenance: maintenance is Map && maintenance['enabled'] == true,
      maintenanceMessage:
          maintenance is Map ? texts(maintenance['message']) : const {},
      updateMessage: texts(json['update_message']),
      promo: Promo.fromJson(json['promo']),
      review: ReviewConfig.fromJson(json['review']),
    );
  }

  /// What to show to build [currentBuild].
  /// Priority: maintenance > forced update > soft update > nothing.
  UpdateStatus decide(int currentBuild) {
    if (maintenance) return UpdateStatus.maintenance;
    if (currentBuild < minBuild) return UpdateStatus.forceUpdate;
    if (currentBuild < latestBuild) return UpdateStatus.softUpdate;
    return UpdateStatus.ok;
  }

  /// Config text in [lang] (or English); `null` means use the built-in text.
  static String? localized(Map<String, String> texts, String lang) =>
      texts[lang] ?? texts['en'];
}
