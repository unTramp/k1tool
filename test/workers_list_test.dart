import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/config/app_router.dart';
import 'package:wallet/data/mining_repository.dart';
import 'package:wallet/main.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/pool/cubit/pool_cubit.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/settings/cubit/settings_cubit.dart';
import 'package:wallet/widgets/widgets.dart';

import 'support/fake_app.dart' show poolFixture, remoteConfigCubit, todayNoon;

const _workerCount = 150;

/// ETC with a farm of [_workerCount] workers.
class _FarmRepository implements MiningRepository {
  @override
  Future<Portfolio> loadPortfolio(String walletId,
      {Set<String>? onlyPools}) async {
    final json = jsonDecode(
            File('test/fixtures/miner_etc_rewards.json').readAsStringSync())
        as Map<String, dynamic>;
    final miner = json['miner'] as Map<String, dynamic>;
    miner['workers'] = {
      for (var i = 0; i < _workerCount; i++)
        'rig${i.toString().padLeft(3, '0')}': {
          'hr': 100e6 + i,
          'hr24': 99e6,
          'offline': false,
          'lastBeat': 1790000000,
        },
    };
    miner['workersTotal'] = _workerCount;
    miner['workersOnline'] = _workerCount;
    return Portfolio(
      walletId: walletId,
      coins: [
        CoinStats(
            poolId: 'etc',
            name: 'Ethereum Classic',
            stats: MinerStats.fromJson(json)),
      ],
      rates: const {'usd': 1},
      loadedAt: todayNoon(),
    );
  }

  @override
  Future<PoolStats> loadPool(String poolId) async => poolFixture(poolId);
}

void main() {
  testWidgets('a large farm: worker rows are built lazily and scroll',
      (tester) async {
    CoinAvatar.loadNetworkImages = false;
    SharedPreferences.setMockInitialValues({'id': 'KrTest'});
    final prefs = await SharedPreferences.getInstance();
    final repository = _FarmRepository();
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider(
            create: (_) =>
                PortfolioBloc(repository: repository, preferences: prefs)
                  ..add(const PortfolioRefreshRequested())),
        BlocProvider(create: (_) => SettingsCubit(prefs)),
        BlocProvider(create: (_) => PoolCubit(repository)),
        BlocProvider(create: (_) => remoteConfigCubit(prefs)),
      ],
      child: MyApp(router: createRouter('/coin/etc')),
    ));
    await tester.pumpAndSettle();

    // "Workers" is also in the tab bar; tap the coin screen's segment.
    await tester.tap(find.descendant(
        of: find.byType(SegmentedTabs),
        matching: find.textContaining('Workers')));
    await tester.pumpAndSettle();

    // The tree holds only visible rows plus a small buffer, not all 150.
    final built = find.textContaining('rig', skipOffstage: false).evaluate();
    expect(built.length, greaterThan(0));
    expect(built.length, lessThan(40));

    await tester.scrollUntilVisible(find.text('rig149'), 600);
    expect(find.text('rig149'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
