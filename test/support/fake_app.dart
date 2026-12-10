import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/config/app_router.dart';
import 'package:wallet/data/app_config_repository.dart';
import 'package:wallet/main.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/pool/cubit/pool_cubit.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/settings/cubit/settings_cubit.dart';
import 'package:wallet/remote_config/promo_banner.dart';
import 'package:wallet/remote_config/remote_config_cubit.dart';
import 'package:wallet/review/review_service.dart';
import 'package:wallet/data/mining_repository.dart';
import 'package:wallet/data/portfolio_cache.dart';
import 'package:wallet/widgets/widgets.dart';

Map<String, dynamic> _json(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync())
        as Map<String, dynamic>;

MinerStats _stats(String name, {bool longValues = false}) {
  final json = _json(name);
  if (longValues) {
    // Layout check with very long values.
    (json['miner'] as Map<String, dynamic>)
      ..['pendingBalance'] = 1234567.89
      ..['paidBalance'] = 98765432.1;
  }
  return MinerStats.fromJson(json);
}

/// Load time in tests is today 12:00: «Updated at 12:00» doesn't depend on
/// the run date (yesterday's date lengthens the label and changes layout).
DateTime todayNoon() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, 12);
}

/// Repository on saved API responses from `test/fixtures`.
class FakeRepository implements MiningRepository {
  FakeRepository({this.longValues = false});

  final bool longValues;

  @override
  Future<Portfolio> loadPortfolio(String walletId,
          {Set<String>? onlyPools}) async =>
      Portfolio(
        walletId: walletId,
        coins: [
          CoinStats(
              poolId: 'etc',
              name: 'Ethereum Classic',
              stats: _stats('miner_etc_rewards.json')),
          CoinStats(
              poolId: 'kaspa',
              name: 'Kaspa',
              stats: _stats('miner_kaspa_no_workers.json',
                  longValues: longValues)),
        ],
        rates: const {'usd': 1, 'rub': 84.5},
        loadedAt: todayNoon(),
      );

  @override
  Future<PoolStats> loadPool(String poolId) async => poolFixture(poolId);
}

PoolStats poolFixture([String poolId = 'kaspa']) => PoolStats.fromJson(
      poolId: poolId,
      stats: _json('stats_kaspa.json'),
      blocks: _json('blocks_kaspa.json')['blocks'] as Map<String, dynamic>,
      dashboard:
          _json('dashboard_kaspa.json')['dashboard'] as Map<String, dynamic>,
    );

/// Config source for tests: returns [json] or fails, as with no network.
class FakeConfigSource implements AppConfigSource {
  FakeConfigSource([this.json]);

  Map<String, dynamic>? json;

  @override
  Future<Map<String, dynamic>> load() async =>
      json ?? (throw Exception('offline'));
}

/// Update cubit over [source]; no config by default, so nothing is blocked.
RemoteConfigCubit remoteConfigCubit(SharedPreferences prefs,
        {AppConfigSource? source, int build = 200}) =>
    RemoteConfigCubit(
      repository: AppConfigRepository(
          source: source ?? FakeConfigSource(),
          preferences: prefs,
          platform: 'ios'),
      preferences: prefs,
      currentBuild: build,
    );

/// Brings up the whole app on fake data; [repository] replaces the
/// fixtures (e.g. `ExtremeRepository`), [cache] is the portfolio "from the
/// previous launch".
Future<void> pumpApp(
  WidgetTester tester, {
  required String location,
  Size size = const Size(375, 667),
  Map<String, Object> preferences = const {},
  bool longValues = false,
  Map<String, dynamic>? remoteConfig,
  ReviewService Function(SharedPreferences prefs)? review,
  MiningRepository? repository,
  PortfolioCache? cache,
}) async {
  CoinAvatar.loadNetworkImages = false;
  PromoBanner.loadNetworkImages = false;
  SharedPreferences.setMockInitialValues({'id': 'KrTest', ...preferences});
  final prefs = await SharedPreferences.getInstance();
  final repo = repository ?? FakeRepository(longValues: longValues);
  final bloc = PortfolioBloc(repository: repo, preferences: prefs, cache: cache)
    ..add(const PortfolioRefreshRequested());

  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MultiBlocProvider(
    providers: [
      BlocProvider.value(value: bloc),
      BlocProvider(create: (_) => SettingsCubit(prefs)),
      BlocProvider(create: (_) => PoolCubit(repository ?? FakeRepository())),
      BlocProvider(
          create: (_) =>
              remoteConfigCubit(prefs, source: FakeConfigSource(remoteConfig))
                ..check()),
    ],
    child: MyApp(
        router: createRouter(location), reviewService: review?.call(prefs)),
  ));
  await tester.pumpAndSettle();
}
