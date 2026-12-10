import 'dart:math';

import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/core/error_reporter.dart';
import 'package:wallet/model/review_config.dart';

/// App Store app ID, for the store page on iOS.
/// On Android, the Google Play page is found by package (`com.k1tool`).
const appStoreId = '6448659231';

/// System rating prompts (replaced in tests).
abstract class ReviewRequester {
  Future<bool> isAvailable();

  /// System rating prompt. Whether to show it is up to the OS: Apple shows
  /// it at most three times a year, Google per its own quota.
  Future<void> requestReview();

  /// App page in the App Store / Google Play.
  Future<void> openStoreListing();
}

class PlatformReviewRequester implements ReviewRequester {
  const PlatformReviewRequester();

  @override
  Future<bool> isAvailable() => InAppReview.instance.isAvailable();

  @override
  Future<void> requestReview() => InAppReview.instance.requestReview();

  @override
  Future<void> openStoreListing() =>
      InAppReview.instance.openStoreListing(appStoreId: appStoreId);
}

/// Why the request was or wasn't shown.
enum ReviewVerdict {
  /// OK to ask.
  ask,

  /// No `review` block, it's disabled, the build is below `min_build`,
  /// or the device is outside the rollout.
  disabled,

  /// First launch: let the user explore the app first.
  firstLaunch,

  /// Already asked in this version.
  askedThisVersion,

  /// The `cooldown_days` pause since the last request hasn't passed.
  cooldown,

  /// `min_days` haven't passed since the first launch.
  tooEarly,

  /// Too few successful wallet loads.
  tooFewLoads,
}

/// Rules for the system rating prompt. System prompt only: custom prompts
/// like «Enjoying the app?» are banned (App Store 5.6.1, Google Play policy).
class ReviewService {
  ReviewService({
    required SharedPreferences preferences,
    required this.appVersion,
    required this.build,
    ReviewRequester requester = const PlatformReviewRequester(),
    DateTime Function()? clock,
    Random? random,
  })  : _preferences = preferences,
        _requester = requester,
        _now = clock ?? DateTime.now,
        _random = random ?? Random.secure();

  static const installIdKey = 'reviewInstallId';
  static const firstLaunchKey = 'reviewFirstLaunchAt';
  static const existingUserKey = 'reviewExistingUser';
  static const launchesKey = 'reviewLaunches';
  static const loadsKey = 'reviewSuccessfulLoads';
  static const lastLoadKey = 'reviewLastCountedLoadAt';
  static const lastRequestKey = 'reviewLastRequestAt';
  static const lastVersionKey = 'reviewLastRequestVersion';

  /// Loads more frequent than this count as one: the once-a-minute
  /// auto-refresh must not inflate the counter.
  static const loadSpacing = Duration(hours: 1);

  final SharedPreferences _preferences;
  final ReviewRequester _requester;
  final DateTime Function() _now;
  final Random _random;

  /// App version (`2.0.0`): at most one request per version.
  final String appVersion;

  /// Build number, for `min_build`.
  final int build;

  bool _askedThisSession = false;

  ReviewRequester get requester => _requester;

  /// App launch. [walletSaved]: a wallet is already saved (not demo):
  /// if this is the first launch of a version that asks for a rating, the
  /// user has been around for a while, so `min_days` doesn't apply to them.
  Future<void> recordLaunch({required bool walletSaved}) async {
    if (!_preferences.containsKey(firstLaunchKey)) {
      await _preferences.setInt(
          firstLaunchKey, _now().millisecondsSinceEpoch);
      await _preferences.setBool(existingUserKey, walletSaved);
    }
    if (!_preferences.containsKey(installIdKey)) {
      final id = List.generate(
          16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'));
      await _preferences.setString(installIdKey, id.join());
    }
    await _preferences.setInt(
        launchesKey, (_preferences.getInt(launchesKey) ?? 0) + 1);
  }

  /// This device's rollout bucket, 0…99.
  int get bucket =>
      ReviewConfig.rolloutBucket(_preferences.getString(installIdKey) ?? '');

  int get successfulLoads => _preferences.getInt(loadsKey) ?? 0;

  DateTime? _date(String key) {
    final ms = _preferences.getInt(key);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Whether a rating can be requested now.
  ReviewVerdict verdict(ReviewConfig? config) {
    if (config == null || !config.appliesTo(build: build, bucket: bucket)) {
      return ReviewVerdict.disabled;
    }
    if ((_preferences.getInt(launchesKey) ?? 0) < 2) {
      return ReviewVerdict.firstLaunch;
    }
    if (_preferences.getString(lastVersionKey) == appVersion) {
      return ReviewVerdict.askedThisVersion;
    }
    final now = _now();
    final lastRequest = _date(lastRequestKey);
    if (lastRequest != null &&
        now.difference(lastRequest) < Duration(days: config.cooldownDays)) {
      return ReviewVerdict.cooldown;
    }
    final existing = _preferences.getBool(existingUserKey) ?? false;
    final firstLaunch = _date(firstLaunchKey) ?? now;
    if (!existing &&
        now.difference(firstLaunch) < Duration(days: config.minDays)) {
      return ReviewVerdict.tooEarly;
    }
    // For a long-time user, one successful load in the new version is enough.
    final neededLoads = existing
        ? min(config.minSuccessfulLoads, 1)
        : config.minSuccessfulLoads;
    if (successfulLoads < neededLoads) return ReviewVerdict.tooFewLoads;
    return ReviewVerdict.ask;
  }

  /// The wallet loaded without errors: count the load and, if the rules
  /// allow, ask for a rating. `true` means the system prompt was requested.
  Future<bool> onSuccessfulLoad(ReviewConfig? config) async {
    final now = _now();
    final lastLoad = _date(lastLoadKey);
    if (lastLoad == null || now.difference(lastLoad) >= loadSpacing) {
      await _preferences.setInt(loadsKey, successfulLoads + 1);
      await _preferences.setInt(lastLoadKey, now.millisecondsSinceEpoch);
    }
    if (_askedThisSession || verdict(config) != ReviewVerdict.ask) {
      return false;
    }
    _askedThisSession = true;
    try {
      if (!await _requester.isAvailable()) return false;
      // Record it before showing: if the prompt crashes, we won't ask in a loop.
      await _preferences.setInt(lastRequestKey, now.millisecondsSinceEpoch);
      await _preferences.setString(lastVersionKey, appVersion);
      await _requester.requestReview();
      return true;
    } catch (e, stack) {
      ErrorReporter.report(e, stack, area: 'review');
      return false;
    }
  }
}
