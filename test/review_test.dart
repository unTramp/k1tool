import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/data/portfolio_cache.dart';
import 'package:wallet/model/app_config.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/model/review_config.dart';
import 'package:wallet/review/review_prompt.dart';
import 'package:wallet/review/review_service.dart';

import 'support/fake_app.dart';

class FakeRequester implements ReviewRequester {
  bool available = true;
  int requests = 0;
  int storeOpens = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<void> requestReview() async => requests++;

  @override
  Future<void> openStoreListing() async => storeOpens++;
}

/// Fixtures, but the request for pools [failed] fails (no coins from them).
class _FailingRepository extends FakeRepository {
  _FailingRepository(this.failed);

  final Set<String> failed;

  @override
  Future<Portfolio> loadPortfolio(String walletId,
      {Set<String>? onlyPools}) async {
    final all = await super.loadPortfolio(walletId);
    return Portfolio(
      walletId: walletId,
      coins: [
        for (final coin in all.coins)
          if (!failed.contains(coin.poolId)) coin,
      ],
      rates: all.rates,
      loadedAt: all.loadedAt,
      failedPools: failed,
      checkedPools: 36,
    );
  }
}

/// Portfolio from the previous launch: etc and kaspa coins from fixtures.
class _MemoryCache implements PortfolioCache {
  Portfolio? saved;

  @override
  Future<Portfolio?> read(String walletId) async =>
      saved ??= await FakeRepository().loadPortfolio(walletId);

  @override
  Future<void> write(Portfolio portfolio) async {}

  @override
  Future<void> clear() async => saved = null;
}

ReviewConfig _config({
  bool enabled = true,
  int minBuild = 0,
  int rollout = 100,
  int loads = 3,
  int days = 7,
  int cooldown = 120,
}) =>
    ReviewConfig(
      enabled: enabled,
      minBuild: minBuild,
      rollout: rollout,
      minSuccessfulLoads: loads,
      minDays: days,
      cooldownDays: cooldown,
    );

void main() {
  group('review block in config.json', () {
    AppConfig parse(Map<String, dynamic> json) =>
        AppConfig.fromJson(json, 'ios');

    test('no block — off (fail closed)', () {
      expect(parse({}).review, isNull);
      expect(AppConfig.empty.review, isNull);
      expect(parse({'review': 'yes'}).review, isNull);
    });

    test('full block', () {
      final review = parse({
        'review': {
          'enabled': true,
          'min_build': 202,
          'rollout': 25,
          'min_successful_loads': 4,
          'min_days': 3,
          'cooldown_days': 90,
        }
      }).review!;
      expect(review.enabled, isTrue);
      expect(review.minBuild, 202);
      expect(review.rollout, 25);
      expect(review.minSuccessfulLoads, 4);
      expect(review.minDays, 3);
      expect(review.cooldownDays, 90);
      expect(review.appliesTo(build: 201, bucket: 0), isFalse);
      expect(review.appliesTo(build: 202, bucket: 24), isTrue);
      expect(review.appliesTo(build: 202, bucket: 25), isFalse);
    });

    test('disabled block and enabled without true', () {
      expect(
          parse({
            'review': {'enabled': false}
          }).review!.appliesTo(build: 999, bucket: 0),
          isFalse);
      expect(
          parse({
            'review': {'enabled': 'true'}
          }).review!.enabled,
          isFalse);
    });

    test('defaults and bounds', () {
      final review = parse({
        'review': {'enabled': true, 'rollout': 250, 'min_days': -3}
      }).review!;
      expect(review.rollout, 100);
      expect(review.minDays, 0);
      expect(review.minSuccessfulLoads,
          ReviewConfig.defaultMinSuccessfulLoads);
      expect(review.cooldownDays, ReviewConfig.defaultCooldownDays);
      expect(
          parse({
            'review': {'enabled': true, 'rollout': 0}
          }).review!.appliesTo(build: 1, bucket: 0),
          isFalse);
    });

    test('rollout bucket is stable and spread out', () {
      expect(ReviewConfig.rolloutBucket('abc'),
          ReviewConfig.rolloutBucket('abc'));
      final buckets = {
        for (var i = 0; i < 1000; i++) ReviewConfig.rolloutBucket('device$i')
      };
      expect(buckets.every((b) => b >= 0 && b < 100), isTrue);
      // Buckets cover almost the whole range.
      expect(buckets.length, greaterThan(90));
      final inTen = [
        for (var i = 0; i < 1000; i++) ReviewConfig.rolloutBucket('device$i')
      ].where((b) => b < 10).length;
      expect(inTen, inInclusiveRange(60, 140));
    });
  });

  group('review rules', () {
    late SharedPreferences prefs;
    late FakeRequester requester;
    late DateTime now;
    var version = '2.1.0';

    ReviewService service() => ReviewService(
          preferences: prefs,
          appVersion: version,
          build: 210,
          requester: requester,
          clock: () => now,
        );

    /// Successful loads spaced more than [ReviewService.loadSpacing] apart.
    Future<List<bool>> loads(ReviewService s, ReviewConfig? config, int n) async {
      final results = <bool>[];
      for (var i = 0; i < n; i++) {
        results.add(await s.onSuccessfulLoad(config));
        now = now.add(const Duration(hours: 2));
      }
      return results;
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      requester = FakeRequester();
      now = DateTime(2026, 11, 1, 10);
      version = '2.1.0';
    });

    test('not on the first launch', () async {
      final s = service();
      await s.recordLaunch(walletSaved: false);
      final config = _config(loads: 0, days: 0);
      expect(s.verdict(config), ReviewVerdict.firstLaunch);
      expect(await s.onSuccessfulLoad(config), isFalse);
      expect(requester.requests, 0);
    });

    test('new user waits for days and loads, then asks once', () async {
      final config = _config(loads: 3, days: 7);
      await service().recordLaunch(walletSaved: false);
      now = now.add(const Duration(days: 1));
      final s = service();
      await s.recordLaunch(walletSaved: false);

      await loads(s, config, 3);
      expect(s.verdict(config), ReviewVerdict.tooEarly);
      expect(requester.requests, 0);

      now = DateTime(2026, 11, 8, 12);
      expect(await s.onSuccessfulLoad(config), isTrue);
      expect(requester.requests, 1);
      // A second time in the same version: no, even after the pause.
      now = now.add(const Duration(days: 400));
      expect(s.verdict(config), ReviewVerdict.askedThisVersion);
    });

    test('loads within an hour count once', () async {
      final s = service();
      await s.recordLaunch(walletSaved: false);
      for (var i = 0; i < 10; i++) {
        await s.onSuccessfulLoad(null);
        now = now.add(const Duration(minutes: 1));
      }
      expect(s.successfulLoads, 1);
      now = now.add(const Duration(hours: 1));
      await s.onSuccessfulLoad(null);
      expect(s.successfulLoads, 2);
    });

    test('too few loads', () async {
      final config = _config(loads: 5, days: 0);
      await service().recordLaunch(walletSaved: false);
      final s = service();
      await s.recordLaunch(walletSaved: false);
      expect(await loads(s, config, 4), everyElement(isFalse));
      expect(s.verdict(config), ReviewVerdict.tooFewLoads);
      expect(await s.onSuccessfulLoad(config), isTrue);
    });

    test('existing user is asked on the second launch after one load',
        () async {
      final config = _config(loads: 5, days: 7);
      await service().recordLaunch(walletSaved: true);
      final s = service();
      await s.recordLaunch(walletSaved: true);
      expect(await s.onSuccessfulLoad(config), isTrue);
      expect(requester.requests, 1);
    });

    test('wallet saved later does not make a new user existing', () async {
      final config = _config(loads: 1, days: 7);
      await service().recordLaunch(walletSaved: false);
      final s = service();
      await s.recordLaunch(walletSaved: true);
      await s.onSuccessfulLoad(config);
      expect(s.verdict(config), ReviewVerdict.tooEarly);
    });

    test('cooldown between versions', () async {
      final config = _config(loads: 0, days: 0, cooldown: 60);
      await service().recordLaunch(walletSaved: true);
      var s = service();
      await s.recordLaunch(walletSaved: true);
      expect(await s.onSuccessfulLoad(config), isTrue);

      version = '2.2.0';
      now = now.add(const Duration(days: 30));
      s = service();
      await s.recordLaunch(walletSaved: true);
      expect(s.verdict(config), ReviewVerdict.cooldown);

      now = now.add(const Duration(days: 31));
      expect(s.verdict(config), ReviewVerdict.ask);
      expect(await s.onSuccessfulLoad(config), isTrue);
      expect(requester.requests, 2);
    });

    test('off without the block, when disabled, below min_build, outside rollout',
        () async {
      await service().recordLaunch(walletSaved: true);
      final s = service();
      await s.recordLaunch(walletSaved: true);
      expect(s.verdict(null), ReviewVerdict.disabled);
      expect(s.verdict(_config(enabled: false, loads: 0, days: 0)),
          ReviewVerdict.disabled);
      expect(s.verdict(_config(minBuild: 211, loads: 0, days: 0)),
          ReviewVerdict.disabled);
      expect(s.verdict(_config(rollout: s.bucket, loads: 0, days: 0)),
          ReviewVerdict.disabled);
      expect(s.verdict(_config(rollout: s.bucket + 1, loads: 0, days: 0)),
          ReviewVerdict.ask);
      expect(await s.onSuccessfulLoad(null), isFalse);
      expect(requester.requests, 0);
    });

    test('install id and bucket survive restarts', () async {
      final first = service();
      await first.recordLaunch(walletSaved: false);
      final id = prefs.getString(ReviewService.installIdKey);
      final second = service();
      await second.recordLaunch(walletSaved: false);
      expect(prefs.getString(ReviewService.installIdKey), id);
      expect(second.bucket, first.bucket);
    });

    test('unavailable review API does not count as asked', () async {
      requester.available = false;
      final config = _config(loads: 0, days: 0);
      await service().recordLaunch(walletSaved: true);
      final s = service();
      await s.recordLaunch(walletSaved: true);
      expect(await s.onSuccessfulLoad(config), isFalse);
      expect(prefs.getString(ReviewService.lastVersionKey), isNull);
    });

    test('at most one request per app session', () async {
      final config = _config(loads: 0, days: 0, cooldown: 0);
      await service().recordLaunch(walletSaved: true);
      final s = service();
      await s.recordLaunch(walletSaved: true);
      expect(await s.onSuccessfulLoad(config), isTrue);
      version = '9.9.9';
      expect(await s.onSuccessfulLoad(config), isFalse);
      expect(requester.requests, 1);
    });
  });

  group('prompt after a clean wallet load', () {
    final remote = {
      'review': {
        'enabled': true,
        'min_successful_loads': 1,
        'min_days': 0,
      }
    };

    Future<FakeRequester> pump(WidgetTester tester,
        {Map<String, Object> preferences = const {},
        Set<String>? failedPools,
        PortfolioCache? cache}) async {
      final requester = FakeRequester();
      await pumpApp(tester,
          location: '/',
          repository:
              failedPools == null ? null : _FailingRepository(failedPools),
          cache: cache,
          remoteConfig: remote,
          // Second launch: the first one already happened.
          preferences: {ReviewService.launchesKey: 1, ...preferences},
          review: (prefs) {
        final service = ReviewService(
            preferences: prefs,
            appVersion: '2.1.0',
            build: 210,
            requester: requester);
        service.recordLaunch(walletSaved: true);
        return service;
      });
      await tester.pump(ReviewPrompt.delay + const Duration(seconds: 1));
      return requester;
    }

    testWidgets('asks after the wallet loaded', (tester) async {
      final requester = await pump(tester);
      expect(requester.requests, 1);
      expect(find.byType(Dialog), findsNothing);
    });

    testWidgets('never in demo mode', (tester) async {
      final requester = await pump(tester, preferences: {'id': 'demo'});
      expect(requester.requests, 0);
    });

    // btc returned an error for any wallet, so the prompt almost never showed.
    testWidgets('a failed pool where the wallet has no coins does not block',
        (tester) async {
      final requester = await pump(tester,
          failedPools: {'btc'}, cache: _MemoryCache());
      expect(requester.requests, 1);
    });

    testWidgets('a failed pool with a coin of the wallet blocks',
        (tester) async {
      final requester = await pump(tester,
          failedPools: {'etc'}, cache: _MemoryCache());
      expect(requester.requests, 0);
    });

    testWidgets('a failed pool blocks when the wallet coins are unknown',
        (tester) async {
      // No previous load: nothing to compare with; the coin might have been there.
      final requester = await pump(tester, failedPools: {'btc'});
      expect(requester.requests, 0);
    });
  });
}
