import 'package:wallet/model/miner_stats.dart';

// Rate-the-app prompt (`review` in config.json): the native rating
// dialog, rollout to a share of users, and display thresholds. No block
// means the feature is off.

class ReviewConfig {
  const ReviewConfig({
    required this.enabled,
    required this.minBuild,
    required this.rollout,
    required this.minSuccessfulLoads,
    required this.minDays,
    required this.cooldownDays,
  });

  final bool enabled;

  /// Builds below this one don't ask for a rating.
  final int minBuild;

  /// Share of users in percent, 0…100.
  final int rollout;

  /// Successful wallet loads required before the first prompt.
  final int minSuccessfulLoads;

  /// Days since first launch (of a version with this feature) to wait.
  final int minDays;

  /// Pause between prompts, in days.
  final int cooldownDays;

  /// Default thresholds when the block doesn't specify them.
  static const defaultMinSuccessfulLoads = 5;
  static const defaultMinDays = 7;
  static const defaultCooldownDays = 120;

  /// `null` if the block is missing or not an object: the feature is off.
  static ReviewConfig? fromJson(dynamic json) {
    if (json is! Map) return null;
    int count(String key, int fallback) {
      final raw = json[key];
      return raw == null ? fallback : parseInt(raw).clamp(0, 100000);
    }

    return ReviewConfig(
      enabled: json['enabled'] == true,
      minBuild: count('min_build', 0),
      // No `rollout`: all users.
      rollout: count('rollout', 100).clamp(0, 100),
      minSuccessfulLoads:
          count('min_successful_loads', defaultMinSuccessfulLoads),
      minDays: count('min_days', defaultMinDays),
      cooldownDays: count('cooldown_days', defaultCooldownDays),
    );
  }

  /// Whether the prompt is enabled for build [build] and a device in bucket
  /// [bucket] (0…99, see [rolloutBucket]).
  bool appliesTo({required int build, required int bucket}) =>
      enabled && build >= minBuild && bucket < rollout;

  /// Stable rollout bucket 0…99: FNV-1a of the installation id.
  /// A device always lands in the same bucket, so increasing `rollout`
  /// only adds users.
  static int rolloutBucket(String installId) {
    var hash = 0x811c9dc5;
    for (final unit in 'review:$installId'.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash % 100;
  }
}
