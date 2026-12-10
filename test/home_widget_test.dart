import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/core/format.dart';
import 'package:wallet/home_widget/home_widget_snapshot.dart';
import 'package:wallet/home_widget/home_widget_sync.dart';
import 'package:wallet/l10n/gen/app_localizations.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/settings/cubit/settings_cubit.dart';
import 'package:wallet/widgets/charts.dart';

import 'support/extreme_values.dart';
import 'support/fake_app.dart';

/// Records snapshots instead of writing to App Group / SharedPreferences.
class _RecordingWriter implements HomeWidgetWriter {
  final snapshots = <Map<String, dynamic>>[];

  @override
  Future<void> write(String json) async =>
      snapshots.add(jsonDecode(json) as Map<String, dynamic>);
}

void main() {
  final ru = lookupAppLocalizations(const Locale('ru'));
  final en = lookupAppLocalizations(const Locale('en'));

  group('HomeWidgetSnapshot', () {
    test('values and labels match the balance card', () async {
      final portfolio = await FakeRepository().loadPortfolio('KrTest');
      final snapshot = HomeWidgetSnapshot.fromPortfolio(portfolio,
          currency: 'usd', loc: ru, demo: false);

      expect(snapshot['v'], HomeWidgetSnapshot.version);
      expect(snapshot['state'], 'portfolio');
      expect(snapshot.containsKey('theme'), isFalse);
      expect(snapshot['demo'], false);
      expect(snapshot['balanceLabel'], 'Общий баланс');
      expect(snapshot['balance'],
          Money.format(portfolio.balanceUsd, 'usd', portfolio.rates));
      expect(
          snapshot['day'],
          formatEarning(
              portfolio.rewardUsd(RewardPeriod.day), 'usd', portfolio.rates));
      expect(snapshot['dayLabel'], 'За 24 часа');
      expect(
          snapshot['month'],
          Money.format(
              portfolio.rewardUsd(RewardPeriod.month), 'usd', portfolio.rates));
      expect(snapshot['workersOnline'], portfolio.workersOnline);
      expect(snapshot['workersTotal'], portfolio.workersTotal);
      expect(snapshot['updated'], 'Обновлено в 12:00');
      expect(snapshot['updatedTime'], '12:00');
      expect(snapshot['updatedAt'], portfolio.loadedAt.millisecondsSinceEpoch);
    });

    // Huge amounts, negative immature balance, 10,000 devices,
    // a coin at "< $0.01": strings are filled, no "NaN" or "Infinity", chart
    // points are finite. Widget layouts themselves are checked manually.
    for (final currency in ['usd', 'rub']) {
      for (final balanceHeadline in [false, true]) {
        test('extreme values in $currency, balanceHeadline: $balanceHeadline',
            () {
          final portfolio = extremePortfolio(balanceHeadline: balanceHeadline);
          for (final loc in [ru, en]) {
            final snapshot = HomeWidgetSnapshot.fromPortfolio(portfolio,
                currency: currency, loc: loc, demo: false);
            final strings = <String>[
              for (final key in [
                'balance',
                'balanceLabel',
                'day',
                'dayLabel',
                'month',
                'monthLabel',
                'workersLabel',
                'updated',
                'updatedTime',
              ])
                snapshot[key] as String,
              for (final coin in snapshot['coins'] as List) ...[
                (coin as Map)['symbol'] as String,
                coin['value'] as String,
              ],
            ];
            for (final text in strings) {
              expect(text.trim(), isNotEmpty);
              expect(text, isNot(matches(RegExp('NaN|Infinity|∞|e\\+'))),
                  reason: text);
            }
            expect(snapshot['balance'],
                Money.format(portfolio.balanceUsd, currency, portfolio.rates));
            expect(snapshot['workersOnline'], Extreme.workersOnline);
            expect(snapshot['workersTotal'], Extreme.workersTotal);
            expect(snapshot['workersTone'], 'warning');
            expect(snapshot['dayTone'], 'positive');
            final coins = snapshot['coins'] as List;
            expect(coins, hasLength(3));
            expect((coins.last as Map)['value'], startsWith('<'));
            final trend = (snapshot['trend'] as List).cast<double>();
            expect(trend, isNotEmpty);
            expect(trend.every((v) => v.isFinite), isTrue);
            // The snapshot is serialized to JSON, as HomeWidgetSync writes it.
            expect(() => jsonEncode(snapshot), returnsNormally);
          }
        });
      }
    }

    test('coins: at most three, in portfolio order', () async {
      final portfolio = await FakeRepository().loadPortfolio('KrTest');
      final snapshot = HomeWidgetSnapshot.fromPortfolio(portfolio,
          currency: 'rub', loc: en, demo: true);
      final coins = snapshot['coins'] as List;

      expect(coins.length,
          portfolio.coins.length.clamp(0, HomeWidgetSnapshot.maxCoins));
      expect(coins.first, {
        'symbol': portfolio.coins.first.symbol,
        'value': Money.format(
            portfolio.coins.first.balanceUsd, 'rub', portfolio.rates),
      });
      expect(snapshot['demo'], true);
      expect(snapshot['demoLabel'], 'DEMO');
      expect((snapshot['balance'] as String).startsWith('₽'), isTrue);
    });

    test('trend: completed days of the balance card sparkline', () async {
      final portfolio = await FakeRepository().loadPortfolio('KrTest');
      final now = DateTime.now();
      final days = completedDays([
        for (final day in portfolio.dailyRewardsUsd)
          (time: day.day, value: day.amount),
      ], now: now);
      final trend = HomeWidgetSnapshot.trend(portfolio, now: now);

      expect(trend.length, days.length);
      expect(trend, isNotEmpty);
    });

    test('workers tone', () {
      expect(HomeWidgetSnapshot.workersTone(0, 0), 'neutral');
      expect(HomeWidgetSnapshot.workersTone(3, 3), 'positive');
      expect(HomeWidgetSnapshot.workersTone(2, 3), 'warning');
      expect(HomeWidgetSnapshot.workersTone(0, 3), 'negative');
    });

    test('signed out asks to sign in', () {
      expect(HomeWidgetSnapshot.signedOut(loc: en), {
        'v': HomeWidgetSnapshot.version,
        'state': 'signedOut',
        'message': 'Sign in to K1TOOL to see your balance',
      });
    });
  });

  group('HomeWidgetSync', () {
    late _RecordingWriter writer;
    late HomeWidgetWriter original;

    setUp(() {
      original = HomeWidgetSync.writer;
      writer = _RecordingWriter();
      HomeWidgetSync.writer = writer;
    });
    tearDown(() => HomeWidgetSync.writer = original);

    testWidgets('writes the portfolio, then follows currency and sign out',
        (tester) async {
      await pumpApp(tester, location: '/');
      expect(writer.snapshots, isNotEmpty);
      expect(writer.snapshots.last['state'], 'portfolio');
      expect((writer.snapshots.last['balance'] as String).startsWith(r'$'),
          isTrue);

      final context = tester.element(find.byType(HomeWidgetSync));
      context.read<SettingsCubit>().setCurrency('rub');
      await tester.pumpAndSettle();
      expect(
          (writer.snapshots.last['balance'] as String).startsWith('₽'), isTrue);

      final count = writer.snapshots.length;
      context.read<SettingsCubit>().setCurrency('rub');
      await tester.pumpAndSettle();
      expect(writer.snapshots.length, count, reason: 'same snapshot again');

      context.read<PortfolioBloc>().add(const PortfolioLogoutRequested());
      await tester.pumpAndSettle();
      expect(writer.snapshots.last['state'], 'signedOut');
    });
  });
}
